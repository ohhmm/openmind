#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ "$#" -ne 0 ]; then
   INPUT=$@
else
   INPUT=Hi
fi

cd "$SCRIPT_DIR" &&
   if ! curl -Is --connect-timeout 2 google.com > /dev/null 2>&1; then
  echo "No internet connection detected. Running harness.sh instead."
  time ./harness.sh --allow-dangerously-skip-permissions --dangerously-skip-permissions --effort max --no-session-persistence -p "${INPUT}"
  exit 0
fi
beam_status=
if [[ -n "${REFLECTION_API_KEY:-}" || -r "${HOME}/.mirror/reflection_api_key" ]]; then
   time ./reflection-claude-beam.sh --allow-dangerously-skip-permissions --dangerously-skip-permissions --effort max --no-session-persistence -p "${INPUT}"
   beam_status=$?
   if [[ $beam_status == 0 ]]; then
      exit 0
   fi
fi
if [[ -n "${CLOUDFLARE_API_TOKEN:-}" && -n "${CLOUDFLARE_ACCOUNT_ID:-}" ]]; then
   echo "Trying Cloudflare GPT-OSS 120B." >&2
   if time ./cloudflare-gpt-oss-120b-claude.sh --allow-dangerously-skip-permissions --dangerously-skip-permissions --effort max --no-session-persistence -p "${INPUT}"; then
      exit 0
   fi
   echo "Cloudflare GPT-OSS 120B failed. Trying harness.sh." >&2
elif [[ -n "$beam_status" ]]; then
   echo "Export CLOUDFLARE_API_TOKEN and CLOUDFLARE_ACCOUNT_ID to enable the Cloudflare GPT-OSS 120B fallback." >&2
fi
time ./harness.sh --allow-dangerously-skip-permissions --dangerously-skip-permissions --effort max --no-session-persistence -p "${INPUT}"
