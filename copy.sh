#!/usr/bin/env bash
source_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
mkdir -p script &&
    cp -- "$source_dir/script/codex_claude_gateway.py" script/
cp -- "$source_dir"/*.sh .
cp "$source_dir"/insruction.txt instruction.txt
cp "$source_dir"/instruction.txt .
