#!/bin/sh
source_dir="`dirname "$0"`"

mkdir -p script &&
    cp -- "$source_dir/script/codex_claude_gateway.py" script/
mkdir -p .agents/skills &&
    cp -cr "$source_dir/.agents" .
cp -- "$source_dir"/*.sh .
cp "$source_dir"/insruction.txt instruction.txt > /dev/null
cp "$source_dir"/instruction.txt .

./status.sh
