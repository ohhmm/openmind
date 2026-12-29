#!/bin/sh
# Run Codex via OpenRouter. Set OPENROUTER_API_KEY in the environment or in openrouter.local.env.
# OPENROUTER_MODEL=vendor/model ./openrouter-with-codex.sh --exec "Review the changes"
SCRIPT_DIR=`dirname "$0"`
. "$SCRIPT_DIR/openrouter.env"
if [ -z "${OPENROUTER_API_KEY+x}" ] && [ -f "$SCRIPT_DIR/openrouter.local.env" ]; then
    . "$SCRIPT_DIR/openrouter.local.env"
fi

: "${OPENROUTER_API_KEY:?Set OPENROUTER_API_KEY from https://openrouter.ai/keys}"
export OPENROUTER_API_KEY
cd "$SCRIPT_DIR" &&
    exec ./codex.sh "$@" \
        -c 'model_provider="openrouter"' \
        -c 'model_providers.openrouter={name="OpenRouter",base_url="'"$OPENROUTER_BASE_URL"'/v1",env_key="OPENROUTER_API_KEY",wire_api="responses"}' \
        -m "$OPENROUTER_MODEL"
