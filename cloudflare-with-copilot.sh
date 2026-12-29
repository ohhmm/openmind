#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/cloudflare.env" ]; then
    . "$SCRIPT_DIR/cloudflare.env"
fi
MODEL="${CLOUDFLARE_MODEL:-@cf/qwen/qwen3.8-27b}"
: "${CLOUDFLARE_ACCOUNT_ID:?Set CLOUDFLARE_ACCOUNT_ID}"
: "${CLOUDFLARE_API_TOKEN:?Set CLOUDFLARE_API_TOKEN}"


config_dir=$(mktemp -d) || exit 1
cleanup() {
    rm -rf "$config_dir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
export COPILOT_PROVIDERS_CONFIG="$config_dir/providers.json"
export CLOUDFLARE_API_BASE="https://api.cloudflare.com/client/v4/accounts/$CLOUDFLARE_ACCOUNT_ID/ai/v1"
export CLOUDFLARE_API_KEY="$CLOUDFLARE_API_TOKEN"
unset CLOUDFLARE_API_TOKEN

./jq.sh -n --arg model "$MODEL" --arg base_url "$CLOUDFLARE_API_BASE" '{
    providers: [{
        name: "cloudflare",
        type: "openai",
        baseUrl: $base_url,
        apiKeyCommand: "printf %s \"$CLOUDFLARE_API_KEY\""
    }],
    models: [{
        id: $model,
        name: $model,
        provider: "cloudflare",
        capabilities: {
            supports: {
                vision: false,
                reasoningEffort: false,
                structuredOutputs: false
            }
        }
    }]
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
cd "$SCRIPT_DIR" && exec ./copilot.sh "${COPILOT_ARGS[@]}" --model "cloudflare/$MODEL"
