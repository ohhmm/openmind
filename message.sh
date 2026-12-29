#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ "$#" -gt 0 ]; then
    exec git -C "$SCRIPT_DIR" commit --amend --reset-author -m "$*"
else
    exec git -C "$SCRIPT_DIR" commit --amend --reset-author --no-edit
fi
