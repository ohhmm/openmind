#!/bin/sh
SCRIPT_DIR=$(dirname "$0") || exit 1
SCRIPT_DIR=$(CDPATH='' cd "$SCRIPT_DIR" && pwd) || exit 1
cd $SCRIPT_DIR &&
    exec ./start.sh resolve issue marked next
