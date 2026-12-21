#!/bin/sh
SCRIPT_DIR=`dirname "$0"`

# CodeRabbit CLI launcher wrapper. Resolves, installs and verifies the CLI,
# then launches a CodeRabbit review of this repository's changes.
CODERABBIT_CMD=coderabbit
CODERABBIT_BIN="${CODERABBIT_INSTALL_DIR:-$HOME/.local/bin}/coderabbit"

if ! command -v "$CODERABBIT_CMD" >/dev/null 2>&1 &&
   [ -x "$CODERABBIT_BIN" ]; then
   CODERABBIT_CMD="$CODERABBIT_BIN"
fi

if ! command -v "$CODERABBIT_CMD" >/dev/null 2>&1; then
   echo "CodeRabbit CLI not found; installing it." >&2
   curl -fsSL https://cli.coderabbit.ai/install.sh | sh || false
fi

if ! command -v "$CODERABBIT_CMD" >/dev/null 2>&1 &&
   [ -x "$CODERABBIT_BIN" ]; then
   CODERABBIT_CMD="$CODERABBIT_BIN"
fi

if ! command -v "$CODERABBIT_CMD" >/dev/null 2>&1; then
   printf 'CodeRabbit executable not found: %s\n' "$CODERABBIT_BIN" >&2
   false
elif "$CODERABBIT_CMD" auth status --agent 2>/dev/null | grep -q '"authenticated":true'; then
   # The install does not establish login; verify authentication before reviewing.
   cd "$SCRIPT_DIR" &&
      exec ./caffeinate.sh "$CODERABBIT_CMD" review "$@"
else
   printf 'CodeRabbit is not authenticated; run: "%s" auth login\n' "$CODERABBIT_CMD" >&2
   false
fi