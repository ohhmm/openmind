#!/bin/sh
# Usage: ./review.sh <command> [args...]
# Runs the CodeRabbit review and directs each review item to the command through stdin
SCRIPT_DIR=`dirname "$0"`

[ $# -eq 0 ] && set -- cat

"$SCRIPT_DIR/coderabbit.sh" review --agent \
   | grep -E '"type"[[:space:]]*:[[:space:]]*"finding"' \
   | while IFS= read -r line; do
        printf '%s\n' "$line" | "$@"
     done
