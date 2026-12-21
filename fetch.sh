#!/bin/bash
# git fetch wrapper. Plain git fetch args pass through unchanged.
# Fetches by branchname or ACCOUNT:branch for convenient copy-pasting the spec fork PR branchname from GitHub web interface
SCRIPT_DIR=`dirname "$0"`

# A single ACCOUNT:branch argument (as copied from the GitHub web UI) fetches that branch from the account's fork.
if [ $# -eq 1 ] && [ "${1#-}" = "$1" ] && [ "${1#*:}" != "$1" ] && [ "${1#*/}" = "$1" ]; then
  ACCOUNT=${1%%:*}
  BRANCH=${1#*:}
  if ! git -C "$SCRIPT_DIR" remote get-url "$ACCOUNT" >/dev/null 2>&1; then
    FORK=$("$SCRIPT_DIR/forks.sh" | grep "^$ACCOUNT/" | head -1)
    if [ -z "$FORK" ]; then
      echo "Error: $ACCOUNT is not a known fork of this repository" >&2
      false
    fi
    git -C "$SCRIPT_DIR" remote add "$ACCOUNT" "git@github.com:$FORK.git"
  fi
  set -- $ACCOUNT $BRANCH
fi

exec git -C "$SCRIPT_DIR" fetch --prune --tags -j7 "$@"
