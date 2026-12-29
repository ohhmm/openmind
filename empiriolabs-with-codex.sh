#!/bin/sh
# Run Codex through EmpirioLabs. Set EMPIRIOLABS_API_KEY in the environment or empiriolabs.local.env.
# EMPIRIOLABS_MODEL=glm-4-7-flash ./empiriolabs-with-codex.sh --exec "Review the changes"
SCRIPT_DIR=`dirname "$0"`
if [ -z "${EMPIRIOLABS_API_KEY+x}" ] && [ -f "$SCRIPT_DIR/empiriolabs.local.env" ]; then
    . "$SCRIPT_DIR/empiriolabs.local.env"
fi

: "${EMPIRIOLABS_API_KEY:?Set EMPIRIOLABS_API_KEY from https://empiriolabs.ai}"
export EMPIRIOLABS_API_KEY
cd "$SCRIPT_DIR" &&
    exec ./codex.sh "$@" \
        -c 'model_provider="empiriolabs"' \
        -c 'model_providers.empiriolabs={name="EmpirioLabs",base_url="https://api.empiriolabs.ai/v1",env_key="EMPIRIOLABS_API_KEY",wire_api="responses"}' \
        -m "${EMPIRIOLABS_MODEL:-glm-4-7-flash}"
