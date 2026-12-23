#!/bin/sh
source_dir="`dirname "$0"`"

mkdir -p script &&
    cp -- "$source_dir/script/codex_claude_gateway.py" script/
mkdir -p .agents/skills &&
    cp -cr "$source_dir/.agents" .
cp -- "$source_dir"/*.sh .
# Copy *.env with tokens and other secrets grepped out, keeping the line for reference.
for env_file in "$source_dir"/*.env; do
    [ -f "$env_file" ] || continue
    env_name=`basename "$env_file"`
    [ "$env_file" = "./$env_name" ] ||
        sed -E 's/^([[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*_)?(TOKEN|KEY|SECRET|PASSWORD)[A-Za-z0-9_]*=).*/\1<redacted>/' "$env_file" > "$env_name"
done
cp "$source_dir"/insruction.txt instruction.txt > /dev/null
cp "$source_dir"/instruction.txt .

./status.sh
