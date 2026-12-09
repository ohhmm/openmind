#!/bin/bash
SCRIPT_DIR=`dirname "$0"`

if [ "$#" -gt 0 ]; then
   echo "Arguments were provided:"
   printf '  %s\n' "$@"
   if [[ "$@" == -* ]]; then
      PARAMS=$@
   else
      PARAMS=origin/$@
   fi
else
   echo "No arguments were provided, rebasing onto origin/main"
fi

git -C "$SCRIPT_DIR" fetch --prune --tags
exec git -C "$SCRIPT_DIR" rebase --autostash -i origin/main $PARAMS
