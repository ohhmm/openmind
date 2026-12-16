#!/bin/bash
# Run the Claude harness on the free cheapllm.shop provider
# (https://cheapllm.shop/docs); per-harness environment lives in cheapllm.env.
SCRIPT_DIR=`dirname "$0"`
ENV_FILE="$SCRIPT_DIR/cheapllm.env"

if [ -f "$ENV_FILE" ]; then
    . "$ENV_FILE"
fi
if [ -n "${CHEAPLLM_API_KEY:-}" ]; then
    export ANTHROPIC_AUTH_TOKEN="$CHEAPLLM_API_KEY"
fi
if [ -z "${ANTHROPIC_AUTH_TOKEN:-}" ]; then
    cat >&2 <<'MESSAGE'
ANTHROPIC_AUTH_TOKEN is not set.
Create a free key at https://cheapllm.shop/dashboard,
then add this line to cheapllm.env:
export CHEAPLLM_API_KEY=<your-cheapllm-token>
MESSAGE
    false
else
    cd "$SCRIPT_DIR" &&
        exec ./claude.sh --fallback-model sonnet "$@"
fi
