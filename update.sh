#!/bin/sh
cd "`dirname "$0"`"

# Additional upstream to pull from when its main differs from origin's; empty disables it.
UPSTREAM=${UPSTREAM:-git@github.com:ohhmm/openmind.git}

run_pull() {
    LC_ALL=C git pull --rebase --autostash "$1" main 2>&1
}

# Pull from origin, then from the upstream when its main differs from origin's main.
output="$(run_pull origin)"
status=$?

if [ "$status" -eq 0 ] && [ -n "$UPSTREAM" ] &&
        [ "$(LC_ALL=C git ls-remote "$UPSTREAM" refs/heads/main 2>/dev/null | awk '{print $1}')" != \
          "$(git rev-parse origin/main 2>/dev/null)" ]; then
    upstream_output="$(run_pull "$UPSTREAM")"
    upstream_status=$?
    if [ "$upstream_status" -eq 0 ]; then
        printf '%s\n%s\n' "$output" "$upstream_output"
        exit 0
    fi
    output="$upstream_output"
    status=$upstream_status
fi

if [ "$status" -eq 0 ]; then
    if [ -n "$output" ]; then
        printf '%s\n' "$output"
    fi
    exit 0
fi

files="$(printf '%s\n' "$output" | sed -n '/would be overwritten by checkout:/,/Please move or remove/s/^[[:blank:]]//p')"

if [ -z "$files" ]; then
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

output2="$(run_pull origin)"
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
