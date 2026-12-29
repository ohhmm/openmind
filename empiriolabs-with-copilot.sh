#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -z "${EMPIRIOLABS_API_KEY+x}" ] && [ -f "$SCRIPT_DIR/empiriolabs.local.env" ]; then . "$SCRIPT_DIR/empiriolabs.local.env"; fi
: "${EMPIRIOLABS_API_KEY:?Set EMPIRIOLABS_API_KEY in empiriolabs.local.env}"
MODEL="${EMPIRIOLABS_MODEL:-glm-4-7-flash}"
config_dir=$(mktemp -d) || exit 1
trap 'rm -rf "$config_dir"' EXIT
export COPILOT_PROVIDERS_CONFIG="$config_dir/providers.json"
export EMPIRIOLABS_API_KEY
./jq.sh -n --arg model "$MODEL" '{
 providers:[{name:"empiriolabs",type:"openai",baseUrl:"https://api.empiriolabs.ai/v1",apiKeyCommand:"printf %s \\"$EMPIRIOLABS_API_KEY\\""}],
 models:[{id:$model,name:$model,provider:"empiriolabs"}]
}' > "$COPILOT_PROVIDERS_CONFIG"
cd "$SCRIPT_DIR" && exec ./copilot.sh "$@" --model "empiriolabs/$MODEL"
