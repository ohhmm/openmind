#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -z "${GEMINI_API_KEY+x}" ] && [ -f "$SCRIPT_DIR/gemini.env" ]; then
    . "$SCRIPT_DIR/gemini.env"
fi

: "${GEMINI_API_KEY:?Set GEMINI_API_KEY in gemini.env}"
MODEL="${GEMINI_MODEL:-gemini-2.5-flash}"
config_dir=$(mktemp -d) || exit 1
trap 'rm -rf "$config_dir"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
export COPILOT_PROVIDERS_CONFIG="$config_dir/providers.json"
export GEMINI_API_KEY
./jq.sh -n --arg model "$MODEL" '{
 providers:[{
  name:"gemini",
  type:"openai",
  baseUrl:"https://generativelanguage.googleapis.com/v1beta/openai/",
  apiKeyCommand:"printf %s \\"$GEMINI_API_KEY\\""
 }],
 models:[{id:$model,name:$model,provider:"gemini"}]
}' > "$COPILOT_PROVIDERS_CONFIG"
COPILOT_ARGS=()
while [ "$#" -gt 0 ]; do
    case "$1" in
        --allow-dangerously-skip-permissions|--no-session-persistence)
            shift
            ;;
        --dangerously-bypass-approvals-and-sandbox|--dangerously-skip-permissions)
            COPILOT_ARGS+=(--yolo)
            shift
            ;;
        --effort)
            shift
            [ "$#" -gt 0 ] && shift
            ;;
        -p)
            COPILOT_ARGS+=(--prompt "$2")
            shift 2
            ;;
        *)
            COPILOT_ARGS+=("$1")
            shift
            ;;
    esac
done
cd "$SCRIPT_DIR" && exec ./copilot.sh "${COPILOT_ARGS[@]}" --model "gemini/$MODEL"
