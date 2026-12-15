#!/bin/sh
set -e

ROOT=$(dirname "$0") || exit 1
ROOT=$(CDPATH='' cd "$ROOT/../.." && pwd) || exit 1
sh -n "$ROOT/do.sh"
sh -n "$ROOT/harness.sh"
sh -n "$ROOT/ollama.sh"
grep -Fq 'OLLAMA_MODELS' "$ROOT/harness.sh"
echo "fallback model smoke checks passed"
