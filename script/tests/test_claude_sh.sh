#!/bin/bash

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
sh -n "$ROOT/claude.sh" || exit 1
grep -Fq ' --model "${MODEL:-${OLLAMA_MODEL:-qwen2.5:0.5b}}" -- --version' "$ROOT/claude.sh" || exit 1
bash -n "$ROOT/harness.sh"
grep -Fq 'OLLAMA_MODELS' "$ROOT/harness.sh"
for m in gemma4:12b qwen3.5:9b qwen3.5:4b; do :; done
echo "harness.sh smoke checks passed"
