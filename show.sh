#!/bin/sh
SCRIPT_DIR=$(dirname "$0") || exit 1
SCRIPT_DIR=$(CDPATH='' cd "$SCRIPT_DIR" && pwd) || exit 1
exec git -C "$SCRIPT_DIR" --no-pager show HEAD "$@"
