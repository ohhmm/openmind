#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ "$#" -ne 0 ]; then
   INPUT=$@
else
   INPUT=Hi
fi

launch_beam() {
   [[ -n "${REFLECTION_API_KEY:-}" || -r "${HOME}/.mirror/reflection_api_key" ]] &&
      time ./reflection-claude-beam.sh "$@"
}

launch_cloudflare() {
   if [[ -n "${CLOUDFLARE_API_TOKEN:-}" && -n "${CLOUDFLARE_ACCOUNT_ID:-}" ]]; then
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

args=(--allow-dangerously-skip-permissions --dangerously-skip-permissions --effort max --no-session-persistence -p "$INPUT")
cd "$SCRIPT_DIR" &&
if curl -Is --connect-timeout 2 google.com > /dev/null 2>&1; then
   launch_beam "${args[@]}" ||
      launch_cloudflare "${args[@]}" ||
      ./do-with-codex.sh "$INPUT" ||
      time ./harness.sh "${args[@]}"
else
   echo "No internet connection detected. Running harness.sh instead."
   time ./harness.sh "${args[@]}" || true
fi
