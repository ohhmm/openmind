#!/bin/sh
SCRIPT_DIR=`dirname "$0"`

unmerged=$(git -C "$SCRIPT_DIR" ls-files --unmerged)
if [ -n "$unmerged" ]; then
   request='Resolve the Git conflicts in this working copy.
Use git status and git ls-files --unmerged to identify conflicted paths.
Inspect the index stages and the current working copy. Preserve compatible
changes from both sides, existing manual resolutions, and unrelated changes.
Stage only the resolved paths. Report any conflicts you cannot resolve
confidently and leave them unmerged. Leave the current Git operation paused
without committing, pushing, continuing, or aborting it.'
   if [ -n "$(git -C "$SCRIPT_DIR" ls-files --unmerged -- do.sh)" ]; then
      # Use the current side of do.sh, or the incoming side if the current side deleted it.
      launcher="$(git -C "$SCRIPT_DIR" show :2:do.sh 2>/dev/null || git show :3:do.sh)"
      printf '%s\n' "$launcher" | sh -n
      sh -c "$launcher" "$SCRIPT_DIR"/do.sh "$request"
   else
      "$SCRIPT_DIR"/do.sh -- "$request"
   fi
   unmerged=$(git -C "$SCRIPT_DIR" ls-files --unmerged)
   if [ -n "$unmerged" ]; then
      echo "Unresolved conflicts remain." >&2
      exit 1
   fi
   git_dir=$(git -C "$SCRIPT_DIR" rev-parse --absolute-git-dir)
   rebase_dir=
   if [ -d "$git_dir/rebase-merge" ]; then
      rebase_dir="$git_dir/rebase-merge"
   elif [ -d "$git_dir/rebase-apply" ]; then
      rebase_dir="$git_dir/rebase-apply"
   fi
   if [ -n "$rebase_dir" ]; then
      # Keep the index intact so staged conflict resolutions stay in the commit.
      git -C "$SCRIPT_DIR" diff --quiet --ignore-submodules=none
      diff_status=$?
      if [ "$diff_status" -eq 1 ]; then
         # Hand the stash to continue.sh for restoration after the rebase completes.
         pending_file="$rebase_dir/continue.sh-stashes"
         pending=
         if [ -f "$pending_file" ]; then
            pending=$(cat "$pending_file")
         fi
         dirty=$(git -C "$SCRIPT_DIR" status --porcelain --untracked-files=no)
         before=$(git -C "$SCRIPT_DIR" rev-parse --verify --quiet refs/stash)
         if git -C "$SCRIPT_DIR" stash push --keep-index -m "resolve.sh: pre-continue unstaged changes"; then
            after=$(git -C "$SCRIPT_DIR" rev-parse --verify --quiet refs/stash)
            if [ -n "$after" ] && [ "$after" != "$before" ]; then
               pending="${pending:+$pending
}$after"
               if ! printf '%s\n' "$pending" > "$pending_file"; then
                  echo "Failed to record the stashed working copy $after; it remains in the stash list." >&2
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
   fi
fi
