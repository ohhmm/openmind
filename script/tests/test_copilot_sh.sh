#!/bin/sh
set -e

ROOT=$(dirname "$0") || exit 1
ROOT=$(CDPATH='' cd "$ROOT/../.." && pwd) || exit 1
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' 0

sh -n "$ROOT/copilot.sh"
cat > "$TMP_DIR/copilot" <<'EOF'
#!/bin/sh
printf '%s\n' "$PWD" "$@" > "$COPILOT_TEST_LOG"
EOF
chmod +x "$TMP_DIR/copilot"

(
    cd "$TMP_DIR"
    PATH="$TMP_DIR:$PATH" COPILOT_TEST_LOG="$TMP_DIR/log" "$ROOT/copilot.sh" --version "value with spaces"
)
printf '%s\n' "$ROOT" "--version" "value with spaces" > "$TMP_DIR/expected"
cmp "$TMP_DIR/expected" "$TMP_DIR/log"

echo "copilot.sh smoke checks passed"
