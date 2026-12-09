#!/bin/sh
SCRIPT_DIR=$(dirname "$0") || exit 1
SCRIPT_DIR=$(CDPATH='' cd "$SCRIPT_DIR" && pwd) || exit 1

REQUEST="commit staged files"

"$SCRIPT_DIR/do.sh" "$REQUEST" &&
    git -C "$SCRIPT_DIR" show
