#!/bin/sh
if command -v gh >/dev/null 2>&1; then
    exec gh "$@"
fi

extract_gh() (
    url="$1"
    shift
    for downloader in curl wget; do
        # Keep downloader status separate from the extracted binary stream.
        download_status=$(
            exec 3>&1
            {
                case "$downloader" in
                    curl) curl -fsSL --connect-timeout 10 --max-time 120 "$url" ;;
                    wget) wget -qO- --timeout=30 --tries=2 "$url" ;;
                esac
                echo "$?" >&3
            } | "$@" >&4
        ) 4>&1 && [ "$download_status" -eq 0 ] && return 0
    done
    return 1
)

install_unix_gh() (
    url="$1" member="$2"
    # The directory lock is released when the installer and its children exit.
    if command -v flock >/dev/null 2>&1; then
        flock -x 9 || return 1
    else
        perl -MFcntl=LOCK_EX -e 'flock(STDIN, LOCK_EX) or die "flock: $!\n"' <&9 || return 1
    fi
    if [ -x "$binary" ]; then
        return 0
    fi

    case "$extension" in
        tar.gz) set -- tar -xOzf - ;;
        zip) set -- /usr/bin/tar -xOf - ;;
    esac
    extract_gh "$url" "$@" "$member" > "$binary" &&
        [ -s "$binary" ] && chmod +x "$binary"
) 9< "$bin_dir"

find_windows_gh() (
    if command -v gh; then
        return 0
    fi

    for directory in "${ProgramW6432:-${ProgramFiles:-C:\Program Files}}" \
        "$(printenv 'ProgramFiles(x86)')"; do
        if [ -n "$directory" ]; then
            candidate="$(cygpath -u "$directory")/GitHub CLI/gh.exe"
            if [ -x "$candidate" ]; then
                echo "$candidate"
                return 0
            fi
        fi
    done
    return 1
)

version=2.106.1
bin_dir="${XDG_DATA_HOME:-$HOME/.local/share}/openmind/bin"
binary="$bin_dir/gh"
case "$(uname -s)" in
    Linux)
        platform=linux
        extension=tar.gz
        ;;
    Darwin)
        platform=macOS
        extension=zip
        ;;
    MINGW*|MSYS*|CYGWIN*)
        platform=windows
        extension=msi
        if binary="$(find_windows_gh)"; then
            exec "$binary" "$@"
        fi
        ;;
esac

if [ -x "$binary" ]; then
    exec "$binary" "$@"
fi

case "$(uname -m)" in
    x86_64|amd64) arch=amd64 ;;
    aarch64|arm64) arch=arm64 ;;
    i[3-6]86) arch=386 ;;
    armv6l|armv7l) arch=armv6 ;;
esac

if [ -n "$platform" ] && [ -n "$arch" ]; then
    asset="gh_${version}_${platform}_${arch}"
    url="https://github.com/cli/cli/releases/download/v$version/$asset.$extension"
    if [ "$platform" = windows ]; then
        if command -v winget >/dev/null 2>&1; then
            winget install --id GitHub.cli --exact --source winget >&2
        fi
        if binary="$(find_windows_gh)"; then
            exec "$binary" "$@"
        fi
        MSYS2_ARG_CONV_EXCL='*' msiexec.exe /i "$url" /passive /norestart >&2
        if binary="$(find_windows_gh)"; then
            exec "$binary" "$@"
        fi
    elif mkdir -p "$bin_dir" && install_unix_gh "$url" "$asset/bin/gh"; then
        exec "$binary" "$@"
    fi
fi

echo "Could not install GitHub CLI." >&2
exit 1
