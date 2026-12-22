#!/bin/bash

# Set ANTHROPIC_BASE_URL and ANTHROPIC_AUTH_TOKEN to use an existing gateway.
# The local gateway defaults to GPT-6.1 Sol through the current Codex sign-in.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)" || exit 1

unset ANTHROPIC_API_KEY LMSTUDIO_MODEL
unset CLAUDE_CODE_USE_BEDROCK CLAUDE_CODE_USE_VERTEX CLAUDE_CODE_USE_FOUNDRY CLAUDE_CODE_USE_ANTHROPIC_AWS

model="${CODEX_CLAUDE_MODEL:-gpt-6.1-sol}"
export ANTHROPIC_DEFAULT_OPUS_MODEL="$model"
export ANTHROPIC_DEFAULT_SONNET_MODEL="$model"
export ANTHROPIC_DEFAULT_HAIKU_MODEL="$model"
export ANTHROPIC_DEFAULT_FABLE_MODEL="$model"

if [[ -n ${ANTHROPIC_BASE_URL:-} ]]; then
    export ANTHROPIC_AUTH_TOKEN="${ANTHROPIC_AUTH_TOKEN:?Set the Codex gateway key}"
    exec "$SCRIPT_DIR/claude.sh" --model "$model" "$@"
else
    exec ./uv.sh run --no-project --python 3.12 --with 'litellm[proxy]==1.108.0' \
        python "$SCRIPT_DIR/script/codex_claude_gateway.py" "$model" \
        bash "$SCRIPT_DIR/claude.sh" --model "$model" "$@"
fi
