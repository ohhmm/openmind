#!/bin/sh
SCRIPT_DIR=$(dirname "$0") || exit 1
SCRIPT_DIR=$(CDPATH='' cd "$SCRIPT_DIR" && pwd) || exit 1

if [ "$#" -gt 0 ]; then
   echo "Arguments were provided:"
   printf '  %s\n' "$@"
   PARAMS=HEAD:$*
else
   echo "No arguments were provided, not force-pushing. Would you like:"
   echo ./harness.sh /pre-push
   echo git push origin --force-with-lease origin $PARAMS
   exit 1
fi

exec git -C "$SCRIPT_DIR" push origin --force-with-lease $PARAMS

