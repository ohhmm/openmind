#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PARAMS=
if (( $# > 0 )); then
   PARAMS="HEAD:$1"
   shift
elif BRANCH=$("$SCRIPT_DIR/branchname.sh") &&
     "$SCRIPT_DIR/current-commit-id.sh" >/dev/null
then
   if ORIGIN_MAIN_BRANCH=$("$SCRIPT_DIR/origin-default-branchname.sh"); then
      if [[ "$BRANCH" != "${ORIGIN_MAIN_BRANCH#refs/remotes/origin/}" ]]; then
         PARAMS="refs/heads/$BRANCH:refs/heads/$BRANCH"
         if [[ "$(git -C "$SCRIPT_DIR" for-each-ref --format='%(upstream)' "refs/heads/$BRANCH")" != "refs/remotes/origin/$BRANCH" ]]; then
            set -- --set-upstream "$@"
         fi
      else
         echo "Check out a feature branch, or pass a destination branch explicitly." >&2
      fi
   else
      echo "Resolve origin's default branch before pushing." >&2
   fi
else
   echo "Check out an existing branch, or pass a destination branch explicitly." >&2
   echo ./harness.sh /pre-push >&2
fi

if [[ -n "$PARAMS" ]]; then
   echo "Post-push checklist: verify the latest PR revision, its single commit, and all required CI checks."
   git -C "$SCRIPT_DIR" pull --rebase --autostash origin HEAD &&
      exec git -C "$SCRIPT_DIR" push origin --force-with-lease "$PARAMS" "$@"
fi
