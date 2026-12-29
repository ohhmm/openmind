#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/cloudflare.env" ]; then
    . "$SCRIPT_DIR/cloudflare.env"
fi
MODEL=@cf/qwen/qwen3.8-27b
: "${CLOUDFLARE_ACCOUNT_ID:?Set CLOUDFLARE_ACCOUNT_ID}"
: "${CLOUDFLARE_API_TOKEN:?Set CLOUDFLARE_API_TOKEN}"
cloudflare_token=$CLOUDFLARE_API_TOKEN
unset CLOUDFLARE_API_TOKEN

proxy_dir=$(mktemp -d) || exit 1
proxy_pid=
cleanup() {
   if [[ -n $proxy_pid ]]; then
      kill "$proxy_pid" 2>/dev/null || true
      wait "$proxy_pid" 2>/dev/null || true
   fi
   rm -rf -- "$proxy_dir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

cat > "$proxy_dir/config.yaml" <<'YAML' || exit 1
model_list:
  - model_name: "@cf/qwen/qwen3.8-27b"
    litellm_params:
      model: custom_openai/@cf/qwen/qwen3.8-27b
      api_base: os.environ/CLOUDFLARE_API_BASE
      api_key: os.environ/CLOUDFLARE_API_TOKEN
litellm_settings:
  callbacks: ["workers_ai.chat_messages"]
  drop_params: true
  telemetry: false
general_settings:
  master_key: os.environ/LITELLM_MASTER_KEY
YAML

# Workers AI accepts text strings in Chat Completions messages.
cat > "$proxy_dir/workers_ai.py" <<'PYTHON' || exit 1
from litellm.integrations.custom_logger import CustomLogger


class WorkersAIChatMessages(CustomLogger):
    async def async_pre_call_deployment_hook(self, kwargs, call_type):
        for message in kwargs.get("messages", []):
            content = message.get("content")
            if content is None and message.get("tool_calls"):
                message["content"] = ""
            elif isinstance(content, list) and all(part.get("type") == "text" for part in content):
                message["content"] = "\n".join(part["text"] for part in content)
        return kwargs


chat_messages = WorkersAIChatMessages()
PYTHON

# Let Uvicorn bind an available port atomically for each session.
port=${CLOUDFLARE_PROXY_PORT:-0}
unset ANTHROPIC_BASE_URL
proxy_key=$(openssl rand -hex 32) || exit 1
export ANTHROPIC_AUTH_TOKEN="sk-$proxy_key"
unset proxy_key
export ANTHROPIC_API_KEY=
export NO_PROXY="127.0.0.1${NO_PROXY:+,$NO_PROXY}"
export no_proxy="127.0.0.1${no_proxy:+,$no_proxy}"

PYTHONIOENCODING=utf-8 CLOUDFLARE_API_TOKEN="$cloudflare_token" \
   CLOUDFLARE_API_BASE="https://api.cloudflare.com/client/v4/accounts/$CLOUDFLARE_ACCOUNT_ID/ai/v1" \
   LITELLM_MASTER_KEY="$ANTHROPIC_AUTH_TOKEN" \
   ./uvx.sh --python 3.12 --from 'litellm[proxy]==1.108.0' litellm \
      --host 127.0.0.1 --port "$port" --config "$proxy_dir/config.yaml" \
      > "$proxy_dir/proxy.log" 2>&1 &
proxy_pid=$!
unset cloudflare_token

for ((attempt = 0; attempt < 180; ++attempt)); do
   if ! kill -0 "$proxy_pid" 2>/dev/null; then
      cat "$proxy_dir/proxy.log" >&2
      exit 1
   fi
   # Use the bound address reported by this session's proxy.
   proxy_url=$(sed -nE 's/.*Uvicorn running on (http:\/\/127\.0\.0\.1:[0-9]+) .*/\1/p' "$proxy_dir/proxy.log")
   if [[ -n $proxy_url ]] && curl -fs --max-time 1 -o /dev/null -H "Authorization: Bearer $ANTHROPIC_AUTH_TOKEN" "$proxy_url/v1/models"; then
      export ANTHROPIC_BASE_URL="$proxy_url"
      export CLAUDE_CODE_MAX_CONTEXT_TOKENS=128000
      export ANTHROPIC_DEFAULT_OPUS_MODEL=$MODEL ANTHROPIC_DEFAULT_SONNET_MODEL=$MODEL ANTHROPIC_DEFAULT_HAIKU_MODEL=$MODEL
      export API_TIMEOUT_MS=1800000
      cd "$SCRIPT_DIR" || exit 1
      ./caffeinate.sh ./claude.sh --model "$MODEL" "$@"
      exit
   fi
   sleep 1
done

cat "$proxy_dir/proxy.log" >&2
printf '%s\n' 'Timed out waiting for the local Cloudflare proxy' >&2
exit 1
