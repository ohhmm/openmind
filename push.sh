#!/bin/sh
SCRIPT_DIR=`dirname "$0"`

PARAMS=
if [ "$#" -gt 0 ]; then
   PARAMS="HEAD:$1"
   shift

# Determine branch name, trying branchname.sh then fallback to status.sh
BRANCH=$("$SCRIPT_DIR/branchname.sh") || {
  STATUS_OUT=$("$SCRIPT_DIR/status.sh" 2>/dev/null) || true
  BRANCH=$(echo "$STATUS_OUT" | grep -E '^[0-9a-f]+ \(HEAD,.*,[[:space:]]*[^)]+\)$' | sed -E 's/.*,[[:space:]]*([^ )]+)\).*/\1/')
}
elif [ -n "$BRANCH" ] && "$SCRIPT_DIR/current-commit-id.sh" >/dev/null
then
   if ORIGIN_MAIN_BRANCH=$("$SCRIPT_DIR/origin-default-branchname.sh"); then
      if [ "$BRANCH" != "${ORIGIN_MAIN_BRANCH#refs/remotes/origin/}" ]; then
         PARAMS="refs/heads/$BRANCH:refs/heads/$BRANCH"
         if [ "$(git -C "$SCRIPT_DIR" for-each-ref --format='%(upstream)' "refs/heads/$BRANCH")" != "refs/remotes/origin/$BRANCH" ]; then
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

if [ -n "$PARAMS" ]; then
   echo "Post-push checklist: verify the latest PR revision, its single commit, and all required CI checks."
   git -C "$SCRIPT_DIR" pull --rebase --autostash origin HEAD
   PUSH_OUTPUT=`git -C "$SCRIPT_DIR" push origin --force-with-lease $PARAMS "$@" 2>&1`
   PUSH_STATUS=$?
   echo "$PUSH_OUTPUT"
   if [ "$PUSH_STATUS" -ne 0 ] &&
      echo "$PUSH_OUTPUT" | grep -q 'GH007' &&
      git -C "$SCRIPT_DIR" diff --cached --quiet
   then
      # GitHub email privacy protection (GH007) rejected the push because HEAD was
      # authored with a private email; amend it to the configured noreply address.
      echo "HEAD was authored with a private email; amending it to the configured noreply address."
      git -C "$SCRIPT_DIR" commit --amend --no-edit --reset-author &&
         exec git -C "$SCRIPT_DIR" push origin --force-with-lease $PARAMS "$@"
   elif [ "$PUSH_STATUS" -ne 0 ]; then
      false
   fi
fi
