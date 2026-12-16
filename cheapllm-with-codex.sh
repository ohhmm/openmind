#!/bin/bash
# Run the Codex harness on the free cheapllm.shop provider
# (https://cheapllm.shop/docs); shared provider environment lives in cheapllm.env.
SCRIPT_DIR=`dirname "$0"`
ENV_FILE="$SCRIPT_DIR/cheapllm.env"

if [ -f "$ENV_FILE" ]; then
    . "$ENV_FILE"
fi
if [ -z "${CHEAPLLM_API_KEY:-}" ]; then
    cat >&2 <<'MESSAGE'
CHEAPLLM_API_KEY is not set.
Create a free key at https://cheapllm.shop/dashboard,
then add this line to cheapllm.env:
export CHEAPLLM_API_KEY=<your-cheapllm-token>
MESSAGE
    false
else
    cd "$SCRIPT_DIR" &&
        exec ./codex.sh "$@" \
            -c 'model="${CHEAPLLM_FREE_MODEL:-qwen4-35b-a3b}"' \
            -c 'model_provider="cheapllm"' \
            -c 'model_providers.cheapllm={name="CheapLLM",base_url="https://cheapllm.shop/v1",env_key="CHEAPLLM_API_KEY",wire_api="responses"}' \
            -m "${CHEAPLLM_MODEL:-qwen4-35b-a3b}"
fi