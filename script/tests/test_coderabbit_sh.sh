#!/bin/bash
set -eu

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

bash -n "$ROOT/coderabbit.sh"

# Fake CLI: auth status --agent reports AUTH_STATUS; every other call logs args.
cat > "$TMP_DIR/coderabbit" <<'EOF'
#!/bin/sh
if [ "$1" = auth ] && [ "$2" = status ]; then
   echo '{"type":"status","authenticated":'"$AUTH_STATUS"'}'
else
   printf '%s\n' "$PWD" "$@" > "$CODERABBIT_TEST_LOG"
fi
EOF
chmod +x "$TMP_DIR/coderabbit"

# Fake caffeinate wrapper: forwards its args, keeping the launch observable.
cat > "$TMP_DIR/caffeinate" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" >> "$CODERABBIT_TEST_LOG"
EOF
chmod +x "$TMP_DIR/caffeinate"

run_launch() {
   (
      cd "$TMP_DIR"
      PATH="$TMP_DIR:$PATH" CODERABBIT_TEST_LOG="$TMP_DIR/log" "$ROOT/coderabbit.sh" "$@"
   )
}

# Authenticated launch passes arguments through caffeinate into the review.
AUTH_STATUS=true run_launch --deep
printf '%s\n' -i coderabbit review --deep > "$TMP_DIR/expected"
cmp "$TMP_DIR/expected" "$TMP_DIR/log"
rm "$TMP_DIR/log"

# Default launch reviews without extra arguments.
AUTH_STATUS=true run_launch
printf '%s\n' -i coderabbit review > "$TMP_DIR/expected"
cmp "$TMP_DIR/expected" "$TMP_DIR/log"
rm "$TMP_DIR/log"

# Unauthenticated CLI fails with guidance instead of launching a review.
status=0
AUTH_STATUS=false run_launch || status=$?
[ "$status" -eq 1 ]
[ ! -e "$TMP_DIR/log" ]

echo "coderabbit.sh smoke checks passed"