#!/bin/sh
# Usage: ./review.sh [<command> [args...]]
# review commits on origin/HEAD
# directs each review item to $@ through stdin (cat by default)
SCRIPT_DIR=`dirname "$0"`

[ $# -eq 0 ] && set -- cat

exec "$SCRIPT_DIR/coderabbit.sh" review --agent --type committed --base-commit origin/HEAD \
   | grep -E '"type"[[:space:]]*:[[:space:]]*"finding"' \
   | while IFS= read -r line; do
        printf '%s\n' "$line" | "$@"
     done
