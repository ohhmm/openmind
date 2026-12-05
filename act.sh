#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

REQUEST="continue thinking.log on consistent successful mergable resolve of task.md till branch passed CI"
REQUEST="$REQUEST $*"

"$SCRIPT_DIR/update.sh" &&
    "$SCRIPT_DIR/do.sh" "$REQUEST" >> "$SCRIPT_DIR/thinking.log" &&
    "$SCRIPT_DIR"/show.sh &&
    "$SCRIPT_DIR"/status.sh
