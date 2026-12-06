#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

REPO_DIR="$(git rev-parse --show-toplevel)"

cd "$REPO_DIR"

if ! git rev-parse --verify HEAD >/dev/null 2>&1 ||
    git diff --cached --quiet --ignore-submodules=none --
then
    echo "nothing to amend" >&2
    false
fi

# Amend HEAD using only changes already staged in the index.
# Unstaged working-tree changes are left untouched, and the commit message is preserved.
exec git commit --amend --no-edit
