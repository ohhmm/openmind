#!/bin/sh
SCRIPT_DIR="`dirname "$0"`"
exec git -C "$SCRIPT_DIR" --no-pager show HEAD "$@"
