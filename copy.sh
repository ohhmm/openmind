#!/bin/sh
source_dir=$(dirname "$0") || exit 1
source_dir=$(CDPATH='' cd "$source_dir" && pwd) || exit 1
mkdir -p script &&
    cp -- "$source_dir/script/codex_claude_gateway.py" script/
cp -- "$source_dir"/*.sh .
cp "$source_dir"/insruction.txt instruction.txt
cp "$source_dir"/instruction.txt .
