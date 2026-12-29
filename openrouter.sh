#!/bin/sh
# Run Claude Code via OpenRouter. Set OPENROUTER_API_KEY in the environment or in openrouter.local.env.
# OPENROUTER_MODEL=vendor/model ./openrouter.sh -p "Review the changes"
SCRIPT_DIR=`dirname "$0"`
. "$SCRIPT_DIR/openrouter.env"
if [ -z "${OPENROUTER_API_KEY+x}" ] && [ -f "$SCRIPT_DIR/openrouter.local.env" ]; then
    . "$SCRIPT_DIR/openrouter.local.env"
fi

: "${OPENROUTER_API_KEY:?Set OPENROUTER_API_KEY from https://openrouter.ai/keys}"
export ANTHROPIC_BASE_URL="$OPENROUTER_BASE_URL"
export ANTHROPIC_AUTH_TOKEN="$OPENROUTER_API_KEY"
export ANTHROPIC_API_KEY=""
export ANTHROPIC_MODEL="$OPENROUTER_MODEL"
export ANTHROPIC_DEFAULT_HAIKU_MODEL="$ANTHROPIC_MODEL"
export ANTHROPIC_DEFAULT_SONNET_MODEL="$ANTHROPIC_MODEL"
export ANTHROPIC_DEFAULT_OPUS_MODEL="$ANTHROPIC_MODEL"
unset LMSTUDIO_MODEL
cd "$SCRIPT_DIR" && exec ./claude.sh "$@"
