#!/bin/sh
# Usage: ./fix.sh [<command> [args...]]
# review commits on origin/HEAD and fixes it with $@ (do.sh by default)
SCRIPT_DIR=`dirname "$0"`

[ $# -eq 0 ] && set -- "$SCRIPT_DIR/do.sh"

exec "$SCRIPT_DIR/review.sh" "$@"
