#!/bin/sh
cd "`dirname "$0"`"

run_pull() {
    LC_ALL=C git pull --rebase --autostash origin main $@ 2>&1
}

output="$(run_pull)"
status=$?

if [ "$status" -eq 0 ]; then
    if [ -n "$output" ]; then
        printf '%s\n' "$output"
    fi
    exit 0
fi

files="$(printf '%s\n' "$output" | sed -n '/would be overwritten by checkout:/,/Please move or remove/s/^[[:blank:]]//p')"

if [ -z "$files" ]; then
    # The pull stopped on conflicts; let resolve.sh hand them to the AI resolver.
    if [ "$status" -ne 0 ] && git ls-files --unmerged | grep -q .; then
        ./resolve.sh
        status=$?
    fi
    printf '%s\n' "$output" >&2
    exit "$status"
fi

tmpdir="$(mktemp -d)" || exit 1

set --
while IFS= read -r f; do
    [ -z "$f" ] && continue
    if [ -e "$f" ]; then
        mkdir -p "$tmpdir/$(dirname "$f")"
        mv -- "$f" "$tmpdir/$f"
        set -- "$@" "$f"
    fi
done <<EOF
$files
EOF

output2="$(run_pull)"
status2=$?

for f do
    mkdir -p "$(dirname "$f")"
    mv -f -- "$tmpdir/$f" "$f"
done

rm -rf "$tmpdir"

if [ "$status2" -eq 0 ]; then
    if [ -n "$output2" ]; then
        printf '%s\n' "$output2"
    fi
    ./status.sh
    exit 0
fi

printf '%s\n' "$output2" >&2
./status.sh
exit "$status2"
