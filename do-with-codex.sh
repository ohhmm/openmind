#!/bin/sh
SCRIPT_DIR=$(dirname "$0") || exit 1
SCRIPT_DIR=$(CDPATH='' cd "$SCRIPT_DIR" && pwd) || exit 1

if [ "$#" -ne 0 ]; then
   INPUT="$*"
else
   INPUT=Hi
fi

cd "$SCRIPT_DIR" &&
   time ./codex.sh --yes --exec "$INPUT" --dangerously-bypass-approvals-and-sandbox --ephemeral
