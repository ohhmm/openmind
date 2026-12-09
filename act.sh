#!/bin/sh
SCRIPT_DIR=$(dirname "$0") || exit 1
SCRIPT_DIR=$(CDPATH='' cd "$SCRIPT_DIR" && pwd) || exit 1

REQUEST="continue thinking.log on consistent successful mergable resolve of task.md till branch passed CI"
REQUEST="$REQUEST $*"

"$SCRIPT_DIR/update.sh"
"$SCRIPT_DIR/do.sh" "$REQUEST" >> "$SCRIPT_DIR/thinking.log" &&
    "$SCRIPT_DIR"/show.sh &&
    "$SCRIPT_DIR"/status.sh
