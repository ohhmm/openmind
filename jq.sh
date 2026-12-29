#!/bin/sh
# Run jq, installing it through the available package manager when missing.
JQ=${JQ:-jq}

if ! command -v "$JQ" >/dev/null 2>&1; then
    case "$(uname -s 2>/dev/null || echo Unknown)" in
        Darwin)
            if command -v brew >/dev/null 2>&1; then
                brew install jq
            elif command -v port >/dev/null 2>&1; then
                sudo port install jq
            else
                echo "Install Homebrew or MacPorts to install jq." >&2
                false
            fi
            ;;
        Linux)
            if command -v apt-get >/dev/null 2>&1; then
                sudo apt-get install -y jq
            elif command -v dnf >/dev/null 2>&1; then
                sudo dnf install -y jq
            elif command -v pacman >/dev/null 2>&1; then
                sudo pacman -S --needed --noconfirm jq
            else
                echo "Install jq with this Linux distribution's package manager." >&2
                false
            fi
            ;;
        MINGW*|MSYS*|CYGWIN*)
            if command -v winget >/dev/null 2>&1; then
                winget install --id jqlang.jq --exact --accept-source-agreements --accept-package-agreements
            else
                echo "Install jq with WinGet." >&2
                false
            fi
            ;;
        *)
            echo "Install jq with this system's package manager." >&2
            false
            ;;
    esac
fi

if command -v "$JQ" >/dev/null 2>&1; then
    exec "$JQ" "$@"
else
    echo "jq installation did not provide an executable." >&2
    false
fi
