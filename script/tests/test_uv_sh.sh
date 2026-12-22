#!/bin/bash
set -eu

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

bash -n "$ROOT/uv.sh"

# Fake uv: logs its arguments, keeping the launch observable.
cat > "$TMP_DIR/uv" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" > "$UV_TEST_LOG"
EOF
chmod +x "$TMP_DIR/uv"

run_launch() {
   (
      cd "$TMP_DIR"
      PATH="$TMP_DIR:$PATH" UV_TEST_LOG="$TMP_DIR/log" "$ROOT/uv.sh" "$@"
   )
}

# Commands and arguments pass through to uv untouched.
run_launch tool install reflection-mirror
printf '%s\n' tool install reflection-mirror > "$TMP_DIR/expected"
cmp "$TMP_DIR/expected" "$TMP_DIR/log"

# No command fails with usage guidance instead of launching.
status=0
run_launch || status=$?
[ "$status" -ne 0 ]

# UV env override selects the launcher binary.
(
   cd "$TMP_DIR"
   UV="$TMP_DIR/uv" UV_TEST_LOG="$TMP_DIR/log" "$ROOT/uv.sh" run python gateway.py
)
printf '%s\n' run python gateway.py > "$TMP_DIR/expected"
cmp "$TMP_DIR/expected" "$TMP_DIR/log"

echo "uv.sh smoke checks passed"