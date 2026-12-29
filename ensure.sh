#!/bin/sh
# Run a command, ask start.sh to fix it on failure, then retry once.
SCRIPT_DIR=`dirname "$0"`
if [ "$#" -gt 0 ]; then
    if "$@"; then
        true
    elif "$SCRIPT_DIR/start.sh" fix "$@" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh" ||
         "$SCRIPT_DIR/act.sh"
    then
        exec "$@"
    else
	exec "$SCRIPT_DIR/act.sh"
    fi
else
    echo "Usage: $0 <command> [args...]" >&2
    false
fi
