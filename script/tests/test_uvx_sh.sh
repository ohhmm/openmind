#!/bin/bash
set -eu

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

bash -n "$ROOT/uvx.sh"

# Fake uvx: logs its arguments, keeping the launch observable.
cat > "$TMP_DIR/uvx" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" > "$UVX_TEST_LOG"
EOF
chmod +x "$TMP_DIR/uvx"

run_launch() {
   (
      cd "$TMP_DIR"
      PATH="$TMP_DIR:$PATH" UVX_TEST_LOG="$TMP_DIR/log" "$ROOT/uvx.sh" "$@"
   )
}

# Tool spec and arguments pass through to uvx untouched.
run_launch ruff check .
printf '%s\n' ruff check . > "$TMP_DIR/expected"
cmp "$TMP_DIR/expected" "$TMP_DIR/log"

# No tool spec fails with usage guidance instead of launching.
status=0
run_launch || status=$?
[ "$status" -ne 0 ]

# UVX env override selects the launcher binary.
(
   cd "$TMP_DIR"
   UVX="$TMP_DIR/uvx" UVX_TEST_LOG="$TMP_DIR/log" "$ROOT/uvx.sh" black .
)
printf '%s\n' black . > "$TMP_DIR/expected"
cmp "$TMP_DIR/expected" "$TMP_DIR/log"

echo "uvx.sh smoke checks passed"