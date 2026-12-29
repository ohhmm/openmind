#!/bin/sh
SCRIPT_DIR=`dirname "$0"`
if [ -f "$SCRIPT_DIR/cloudflare.env" ]; then
   . "$SCRIPT_DIR/cloudflare.env"
fi

if [ "$#" -ne 0 ]; then
   INPUT=$*
else
   INPUT=Hi
fi

launch_beam() {
   { [ -n "${REFLECTION_API_KEY:-}" ] || [ -r "${HOME}/.mirror/reflection_api_key" ]; } &&
      time ./reflection-claude-beam.sh "$@"
}

launch_cloudflare() {
   if [ -n "${CLOUDFLARE_API_TOKEN:-}" ] && [ -n "${CLOUDFLARE_ACCOUNT_ID:-}" ]; then
      echo "Trying Cloudflare Copilot" >&2
      time ./cloudflare-with-copilot.sh "$@" || {
         echo "Cloudflare Copilot failed." >&2
         false
      }
   else
      echo "Export CLOUDFLARE_API_TOKEN and CLOUDFLARE_ACCOUNT_ID to enable the Cloudflare Copilot fallback." >&2
      false
   fi
}

launch_cheapllm() {
   { [ -n "${CHEAPLLM_API_KEY:-}" ] || [ -n "${ANTHROPIC_AUTH_TOKEN:-}" ]; } &&
      { echo "Trying cheapllm.shop." >&2; time ./cheapllm.sh "$@"; } || {
         echo "cheapllm.shop failed." >&2
         false
      }
}

set -- --allow-dangerously-skip-permissions --dangerously-skip-permissions --effort max --no-session-persistence -p -- "$INPUT"
cd "$SCRIPT_DIR" &&
if curl -Is --connect-timeout 2 google.com > /dev/null 2>&1; then
   launch_beam "$@" ||
      launch_cloudflare "$@" ||
      time ./openrouter-with-codex.sh --exec "$INPUT" --ephemeral ||
      launch_cheapllm "$@" ||
      ./do-with-codex.sh "$INPUT" ||
      time ./harness.sh "$@"
else
   echo "No internet connection detected. Running harness.sh instead."
   time ./harness.sh "$@" || true
fi
