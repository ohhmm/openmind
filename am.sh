#!/bin/sh
# Apply a received patch/diff to the current dir (branch-unaware).
# Patch (mbox): git am applies and commits with the patch's own message.
# Plain diff: git apply + stage + ./commit.sh (LLM composes the commit message).
# Usage: ./am.sh [patchfile]  (patch/diff from patchfile arg, or stdin if no arg)
SCRIPT_DIR=`dirname "$0"`
if git -C "$SCRIPT_DIR" am "$@" 2>/dev/null; then
  :
else
  # Not an mbox patch (or am failed): treat as plain diff.
  if [ -n "$1" ]; then
    git -C "$SCRIPT_DIR" apply "$1"
  else
    git -C "$SCRIPT_DIR" apply
  fi
  git -C "$SCRIPT_DIR" add -A
  "$SCRIPT_DIR/commit.sh"
fi