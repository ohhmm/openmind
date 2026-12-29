#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/openrouter.env"
if [ -z "${OPENROUTER_API_KEY+x}" ] && [ -f "$SCRIPT_DIR/openrouter.local.env" ]; then
    . "$SCRIPT_DIR/openrouter.local.env"
fi

: "${OPENROUTER_API_KEY:?Set OPENROUTER_API_KEY}"
export OPENROUTER_API_KEY
config_dir=$(mktemp -d) || exit 1
trap 'rm -rf "$config_dir"' EXIT
export COPILOT_PROVIDERS_CONFIG="$config_dir/providers.json"
./jq.sh -n --arg model "$OPENROUTER_MODEL" --arg base_url "$OPENROUTER_BASE_URL/v1" '{
 providers:[{name:"openrouter",type:"openai",baseUrl:$base_url,apiKeyCommand:"printf %s \\"$OPENROUTER_API_KEY\\""}],
 models:[{id:$model,name:$model,provider:"openrouter"}]
}' > "$COPILOT_PROVIDERS_CONFIG"
cd "$SCRIPT_DIR" && exec ./copilot.sh "$@" --model "openrouter/$OPENROUTER_MODEL"
