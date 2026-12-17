#!/bin/sh
# Apply a received patch/diff to the current dir (branch-unaware): git am, or git apply for plain diffs.
# Usage: ./am.sh [patchfile]  (patch/diff from patchfile arg, or stdin if no arg)
SCRIPT_DIR=`dirname "$0"`
if [ -n "$1" ]; then
  git -C "$SCRIPT_DIR" am "$1" 2>/dev/null || git -C "$SCRIPT_DIR" apply "$1"
else
  git -C "$SCRIPT_DIR" am 2>/dev/null || git -C "$SCRIPT_DIR" apply
fi