#!/bin/bash
SCRIPT_DIR=`dirname "$0"`

if [ $# -gt 0 ]; then
   if [ "${1#-}" != "$1" ]; then
      PARAMS=$@
   elif [ $# -eq 1 ] &&
      [ "${@#-}" = "$@" ] &&
      [ "${@#*:}" != "$@" ] &&
      [ "${@#*/}" = "$@" ]
     then # FORK:branch -> fetch.sh to ensure remote and fetch
      "$SCRIPT_DIR/fetch.sh" $@
      PARAMS=`git -C "$SCRIPT_DIR" rev-parse FETCH_HEAD`
   else
      PARAMS=origin/$@
   fi
else
   echo "Rebasing onto origin/main"
fi

"$SCRIPT_DIR"/fetch.sh
exec git -C "$SCRIPT_DIR" rebase --autostash -i origin/main $PARAMS
