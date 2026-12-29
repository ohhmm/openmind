#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -z "${GEMINI_API_KEY+x}" ] && [ -f "$SCRIPT_DIR/gemini.env" ]; then
    . "$SCRIPT_DIR/gemini.env"
fi
: "${GEMINI_API_KEY:?Set GEMINI_API_KEY in gemini.env}"
MODEL="${GEMINI_MODEL:-gemini-2.5-flash}"

proxy_dir=$(mktemp -d) || exit 1
proxy_pid=
cleanup() {
    if [[ -n $proxy_pid ]]; then
        kill "$proxy_pid" 2>/dev/null || true
        wait "$proxy_pid" 2>/dev/null || true
    fi
    rm -rf "$proxy_dir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

cat > "$proxy_dir/config.yaml" <<YAML
model_list:
  - model_name: "$MODEL"
    litellm_params:
      model: gemini/$MODEL
      api_key: os.environ/GEMINI_API_KEY
litellm_settings:
  drop_params: true
  telemetry: false
general_settings:
  master_key: os.environ/LITELLM_MASTER_KEY
YAML

proxy_key=$(openssl rand -hex 32) || exit 1
export GEMINI_MODEL="$MODEL"
export LITELLM_MASTER_KEY="sk-$proxy_key"
unset proxy_key
export NO_PROXY="127.0.0.1${NO_PROXY:+,$NO_PROXY}"
export no_proxy="127.0.0.1${no_proxy:+,$no_proxy}"
PYTHONIOENCODING=utf-8 ./uvx.sh --python 3.12 --from 'litellm[proxy]==1.108.0' litellm \
    --host 127.0.0.1 --port 0 --config "$proxy_dir/config.yaml" \
    > "$proxy_dir/proxy.log" 2>&1 &
proxy_pid=$!

for ((attempt = 0; attempt < 180; ++attempt)); do
    if ! kill -0 "$proxy_pid" 2>/dev/null; then
        cat "$proxy_dir/proxy.log" >&2
        exit 1
    fi
    proxy_url=$(sed -nE 's/.*Uvicorn running on (http:\/\/127\.0\.0\.1:[0-9]+) .*/\1/p' "$proxy_dir/proxy.log")
    if [[ -n $proxy_url ]] && curl -fs --max-time 1 -o /dev/null -H "Authorization: Bearer $LITELLM_MASTER_KEY" "$proxy_url/v1/models"; then
        cd "$SCRIPT_DIR" || exit 1
        ./codex.sh "$@" \
            -c "model=\"$MODEL\"" \
            -c 'model_provider="gemini"' \
            -c "model_providers.gemini={name=\"Gemini via LiteLLM\",base_url=\"$proxy_url/v1\",env_key=\"LITELLM_MASTER_KEY\",wire_api=\"responses\"}"
        exit
    fi
    sleep 1
done

cat "$proxy_dir/proxy.log" >&2
printf '%s\n' 'Timed out waiting for the local Gemini proxy' >&2
exit 1
