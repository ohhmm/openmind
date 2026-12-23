#!/bin/sh
# Usage: ./review.sh <command> [args...]
# Runs the CodeRabbit review and directs each review item to the command through stdin
SCRIPT_DIR=`dirname "$0"`

[ $# -eq 0 ] && set --

items=$("$SCRIPT_DIR/coderabbit.sh" review --agent) || exit $?

findings=$(printf '%s\n' "$items" |
   grep -E '"type"[[:space:]]*:[[:space:]]*"finding"' || true)

if [ -n "$1" ] && [ -n "$findings" ]; then
   printf '%s\n' "$findings" |
      while IFS= read -r line; do
         printf '%s\n' "$line" | "$@"
      done
fi
