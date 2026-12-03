#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

unmerged=$(git ls-files --unmerged)
if [[ -n "$unmerged" ]]; then
   request='Resolve the Git conflicts in this working copy.
Use git status and git ls-files --unmerged to identify conflicted paths.
Inspect the index stages and the current working copy. Preserve compatible
changes from both sides, existing manual resolutions, and unrelated changes.
Stage only the resolved paths. Report any conflicts you cannot resolve
confidently and leave them unmerged. Leave the current Git operation paused
without committing, pushing, continuing, or aborting it.'
   if [[ -n "$(git ls-files --unmerged -- do.sh)" ]]; then
      # Use the current side, or the incoming side if the current side deleted it.
      launcher="$(git show :2:do.sh 2>/dev/null || git show :3:do.sh)"
      bash -n <<< "$launcher"
      bash -c "$launcher" ./do.sh "$request"
   else
      bash -n ./do.sh
      ./do.sh "$request"
   fi
   unmerged=$(git ls-files --unmerged)
   if [[ -n "$unmerged" ]]; then
      echo "Unresolved conflicts remain." >&2
      exit 1
   fi
fi
