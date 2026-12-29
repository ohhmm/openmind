#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/cheapllm.env" ]; then . "$SCRIPT_DIR/cheapllm.env"; fi
: "${CHEAPLLM_API_KEY:?Set CHEAPLLM_API_KEY in cheapllm.env}"
MODEL="${CHEAPLLM_MODEL:-qwen4-35b-a3b}"
config_dir=$(mktemp -d) || exit 1
trap 'rm -rf "$config_dir"' EXIT
export COPILOT_PROVIDERS_CONFIG="$config_dir/providers.json"
export CHEAPLLM_API_KEY
./jq.sh -n --arg model "$MODEL" '{
 providers:[{name:"cheapllm",type:"openai",baseUrl:"https://cheapllm.shop/v1",apiKeyCommand:"printf %s \\"$CHEAPLLM_API_KEY\\""}],
 models:[{id:$model,name:$model,provider:"cheapllm"}]
}' > "$COPILOT_PROVIDERS_CONFIG"
cd "$SCRIPT_DIR" && exec ./copilot.sh "$@" --model "cheapllm/$MODEL"
