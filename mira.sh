#!/bin/sh
# Run Mira from its upstream repository, including the webhook server dependencies.
SCRIPT_DIR=`dirname "$0"`
if [ -f "$SCRIPT_DIR/openrouter.env" ]; then
    . "$SCRIPT_DIR/openrouter.env"
fi
export OPENROUTER_API_KEY
MIRA_SOURCE=${MIRA_SOURCE:-'mira-reviewer[serve] @ git+https://github.com/miracodeai/mira'}
exec "$SCRIPT_DIR/uvx.sh" --from "$MIRA_SOURCE" mira "$@"
