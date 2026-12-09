#!/bin/sh

# Simple wrapper to invoke Google Gemini model via API if API key is set.
# Falls back to the project's generic do.sh script.

SCRIPT_DIR=$(dirname "$0") || exit 1
SCRIPT_DIR=$(CDPATH='' cd "$SCRIPT_DIR" && pwd) || exit 1
INPUT="${*:-Hi}"

# If a Gemini API key is provided, call the model directly.
if [ -n "${GEMINI_API_KEY:-}" ]; then
    # Use the Gemini Pro model; adjust as needed.
    MODEL="gemini-pro"
    # Build JSON payload.
    PAYLOAD=$(printf '{"contents":[{"role":"user","parts":[{"text":"%s"}]}]}' "$INPUT")
    # Send request; jq extracts the response text.
    curl -s -X POST "https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent?key=${GEMINI_API_KEY}" \
        -H "Content-Type: application/json" \
        -d "$PAYLOAD" |
        jq -r '.candidates[0].content.parts[0].text'
else
    echo "GEMINI_API_KEY not set – falling back to generic do.sh"
    "$SCRIPT_DIR/do.sh" "$INPUT"
fi
