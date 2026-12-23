#!/bin/sh
# test_copy_sh.sh - copy.sh copies *.env with tokens and secrets grepped out
SCRIPT_DIR=`dirname "$0"`
ROOT=`cd "$SCRIPT_DIR/../.." && pwd`

TEMP_DIR=$(mktemp -d)
trap 'rm -rf "$TEMP_DIR"' EXIT

mkdir -p "$TEMP_DIR/src" "$TEMP_DIR/dst"
cp "$ROOT/copy.sh" "$ROOT/status.sh" "$TEMP_DIR/src/"
cat > "$TEMP_DIR/src/cheapllm.env" <<'EOF'
# Per-harness environment for cheapllm.shop
# export ANTHROPIC_AUTH_TOKEN=sk-cheap-...
export CHEAPLLM_API_KEY=sk-cheap-realtoken123
export ANTHROPIC_AUTH_TOKEN=abc123secret
GITHUB_TOKEN=ghp_realtoken
MY_PASSWORD=hunter2
TOKEN=direct
NOT_A_SECRET=yes
MONKEY=business
export ANTHROPIC_BASE_URL=https://cheapllm.shop
EOF

cd "$TEMP_DIR/dst"
git init -q
sh "$TEMP_DIR/src/copy.sh" > /dev/null 2>&1

fail=0
check() {
    if grep -Fq "$2" "$TEMP_DIR/dst/cheapllm.env"; then
        echo "ok   - $1"
    else
        echo "FAIL - $1: expected '$2' in copied cheapllm.env"
        fail=$((fail + 1))
    fi
}

check "token grepped out" 'export CHEAPLLM_API_KEY=<redacted>'
check "auth token grepped out" 'export ANTHROPIC_AUTH_TOKEN=<redacted>'
check "github token grepped out" 'GITHUB_TOKEN=<redacted>'
check "password grepped out" 'MY_PASSWORD=<redacted>'
check "direct token grepped out" 'TOKEN=<redacted>'
check "secret-suffixed name grepped out" 'NOT_A_SECRET=<redacted>'
check "monkey kept" 'MONKEY=business'
check "base url kept" 'export ANTHROPIC_BASE_URL=https://cheapllm.shop'

if grep -Fq 'sk-cheap-realtoken123' "$TEMP_DIR/dst/cheapllm.env"; then
    echo "FAIL - raw token leaked into the copied cheapllm.env"
    fail=$((fail + 1))
else
    echo "ok   - raw token absent from the copied cheapllm.env"
fi

echo "copy.sh checks passed"
[ "$fail" -eq 0 ]