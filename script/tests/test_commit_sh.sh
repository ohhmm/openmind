#!/bin/bash
set -eu

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT
cp "$ROOT/commit.sh" "$TEMP_DIR/commit.sh"
cat > "$TEMP_DIR/do.sh" <<'EOF'
#!/bin/bash
exit "$DO_STATUS"
EOF
cat > "$TEMP_DIR/git" <<'EOF'
#!/bin/bash
printf '%s\n' "$@" > "$GIT_CALL"
exit "$GIT_STATUS"
EOF
chmod +x "$TEMP_DIR/do.sh" "$TEMP_DIR/git"
export PATH="$TEMP_DIR:$PATH" GIT_CALL="$TEMP_DIR/git-call"
cd "$TEMP_DIR"

export DO_STATUS=23 GIT_STATUS=0
status=0
bash ./commit.sh || status=$?
[ "$status" -eq 23 ]
[ ! -e "$GIT_CALL" ]

export DO_STATUS=0
bash ./commit.sh
printf '%s\n' -C "$TEMP_DIR" show > "$TEMP_DIR/expected"
cmp "$TEMP_DIR/expected" "$GIT_CALL"

export GIT_STATUS=17
status=0
bash ./commit.sh || status=$?
[ "$status" -eq 17 ]
echo "commit.sh checks passed"
