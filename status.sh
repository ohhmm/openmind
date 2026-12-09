#!/bin/bash
SCRIPT_DIR=`dirname "$0"`
git -C "$SCRIPT_DIR" status --short "$@"
exec git -C "$SCRIPT_DIR" -P log --oneline -s origin/main..HEAD 
