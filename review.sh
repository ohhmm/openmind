#!/bin/sh
# Usage: ./review.sh <command> [args...]
# Runs the CodeRabbit review and directs each review item to the command through stdin.
SCRIPT_DIR=`dirname "$0"`

COMMAND=$1
[ "$#" -gt 0 ] && shift

raw=$(mktemp) || exit 1
items=$(mktemp) || { rm -f "$raw"; exit 1; }
trap 'rm -f "$raw" "$items" || true' EXIT

"$SCRIPT_DIR/coderabbit.sh" --agent > "$raw"
pst=$?
grep -E '"type"[[:space:]]*:[[:space:]]*"finding"' "$raw" > "$items"
[ "$pst" -eq 0 ] || exit 1

rc=0
if [ -n "$COMMAND" ]; then
   while IFS= read -r item; do
      printf '%s\n' "$item" | "$COMMAND" "$@" || rc=1
   done < "$items"
fi
[ "$rc" -eq 0 ]