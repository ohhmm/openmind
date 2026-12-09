#!/bin/sh
set -e

ROOT=$(dirname "$0") || exit 1
ROOT=$(CDPATH='' cd "$ROOT/../.." && pwd) || exit 1
sh -n "$ROOT/harness.sh"
grep -Fq 'OLLAMA_MODELS' "$ROOT/harness.sh"
for m in beam:cloud qwen3.5:9b qwen3.5:4b; do grep -Fq "$m" "$ROOT/harness.sh"; done
echo "harness.sh smoke checks passed"
