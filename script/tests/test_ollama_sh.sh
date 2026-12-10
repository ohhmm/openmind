#!/bin/sh
set -e

ROOT=$(dirname "$0") || exit 1
ROOT=$(CDPATH='' cd "$ROOT/../.." && pwd) || exit 1
sh -n "$ROOT/ollama.sh"
grep -Fq '/Applications/Ollama.app/Contents//Resources/ollama' "$ROOT/ollama.sh"
grep -Fq '/Applications/Ollama.app/Contents/Resources/ollama' "$ROOT/ollama.sh"
grep -Fq 'OLLAMA_MODELS' "$ROOT/harness.sh"
echo "ollama.sh smoke checks passed"
