#!/bin/sh
SCRIPT_DIR=$(dirname "$0") || exit 1
SCRIPT_DIR=$(CDPATH='' cd "$SCRIPT_DIR" && pwd) || exit 1
git -C "$SCRIPT_DIR" status --short "$@"
exec git -C "$SCRIPT_DIR" -P log --oneline -s origin/main..HEAD 
