#!/bin/sh
SCRIPT_DIR=$(dirname "$0") || exit 1
SCRIPT_DIR=$(CDPATH='' cd "$SCRIPT_DIR" && pwd) || exit 1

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
      echo "Trying Cloudflare GPT-OSS 120B." >&2
      time ./cloudflare-gpt-oss-120b-claude.sh "$@" || {
         echo "Cloudflare GPT-OSS 120B failed." >&2
         false
      }
   else
      echo "Export CLOUDFLARE_API_TOKEN and CLOUDFLARE_ACCOUNT_ID to enable the Cloudflare GPT-OSS 120B fallback." >&2
      false
   fi
}

set -- --allow-dangerously-skip-permissions --dangerously-skip-permissions --effort max --no-session-persistence -p "$INPUT"
cd "$SCRIPT_DIR" &&
if curl -Is --connect-timeout 2 google.com > /dev/null 2>&1; then
   launch_beam "$@" ||
      launch_cloudflare "$@" ||
      ./do-with-codex.sh "$INPUT" ||
      time ./harness.sh "$@"
else
   echo "No internet connection detected. Running harness.sh instead."
   time ./harness.sh "$@" || true
fi
