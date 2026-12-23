#!/bin/sh
# Simulate git rebase --continue --autostash: stash unstaged working-copy
# changes before continuing, then restore them once the rebase completes.
SCRIPT_DIR=`dirname "$0"`

unmerged=$(git -C "$SCRIPT_DIR" ls-files --unmerged)
if [ -n "$unmerged" ]; then
   echo "Resolving" >&2
   "$SCRIPT_DIR/resolve.sh"
   unmerged=$(git -C "$SCRIPT_DIR" ls-files --unmerged)
    if [ -n "$unmerged" ]; then
       echo "Need to resolve" >&2
       exit 1
    fi
fi

# REBASE_HEAD persists after completion; the rebase state directories do not.
git_dir=$(git -C "$SCRIPT_DIR" rev-parse --absolute-git-dir)
rebase_dir=
if [ -d "$git_dir/rebase-merge" ]; then
   rebase_dir="$git_dir/rebase-merge"
elif [ -d "$git_dir/rebase-apply" ]; then
   rebase_dir="$git_dir/rebase-apply"
fi

if [ -n "$rebase_dir" ]; then
   pending_file="$rebase_dir/continue.sh-stashes"
   pending=
   if [ -f "$pending_file" ]; then
      pending=$(cat "$pending_file")
   fi

   # Keep the index intact so staged conflict resolutions stay in the commit.
   git -C "$SCRIPT_DIR" diff --quiet --ignore-submodules=none
   diff_status=$?
   if [ "$diff_status" -eq 1 ]; then
      dirty=$(git -C "$SCRIPT_DIR" status --porcelain --untracked-files=no)
      before=$(git -C "$SCRIPT_DIR" rev-parse --verify --quiet refs/stash)
      if git -C "$SCRIPT_DIR" stash push --keep-index -m "continue.sh: pre-continue unstaged changes"; then
         after=$(git -C "$SCRIPT_DIR" rev-parse --verify --quiet refs/stash)
         if [ -n "$after" ] && [ "$after" != "$before" ]; then
            pending="${pending:+$pending
}$after"
            if ! printf '%s\n' "$pending" > "$pending_file"; then
               echo "Failed to record the stashed working copy; it remains in the stash list." >&2
               exit 1
            fi
         fi
      else
         echo "Failed to stash the uncommitted changes:" >&2
         printf '%s\n' "$dirty" >&2
         exit 1
      fi
   elif [ "$diff_status" -ne 0 ]; then
      echo "Failed to inspect the working copy." >&2
      exit 1
   fi

   git -C "$SCRIPT_DIR" rebase --continue
   continued=$?

   # Restore only when the rebase completed; a further stopped commit keeps
   # its pending stashes recorded in the rebase state directory.
   if [ -d "$git_dir/rebase-merge" ] || [ -d "$git_dir/rebase-apply" ]; then
      if [ "$continued" -eq 0 ]; then
         continued=1
      fi
   else
      result=$continued
      for stashed in $pending; do
         stash_ref=$(git -C "$SCRIPT_DIR" stash list --format='%gd %H' | while read -r name hash; do
            if [ "$hash" = "$stashed" ]; then
               echo "$name"
            fi
         done)
         if [ -z "$stash_ref" ]; then
            echo "The stashed working copy $stashed is no longer in the stash list." >&2
            result=1
         else
            # Apply only the unstaged delta over the saved index; the index
            # itself was already committed by the continuation.
            patch=$(git -C "$SCRIPT_DIR" diff --binary --no-ext-diff --no-renames --no-color "${stashed}^2" "$stashed")
            patch_status=$?
            if [ "$patch_status" -ne 0 ]; then
               echo "Failed to read the stashed working copy $stashed; it remains in the stash list." >&2
               result=1
            elif [ -z "$patch" ] || printf '%s\n' "$patch" | git -C "$SCRIPT_DIR" apply --whitespace=nowarn -; then
               if ! git -C "$SCRIPT_DIR" stash drop "$stash_ref"; then
                  echo "Restored the stashed working copy $stashed, but failed to drop $stash_ref from the stash list." >&2
                  result=1
               fi
            else
               echo "Failed to restore the stashed working copy $stashed; it remains in the stash list." >&2
               result=1
            fi
         fi
      done
      continued=$result
   fi
   exit "$continued"
else
   echo "No rebase in progress." >&2
   false
fi
