#!/bin/sh
SCRIPT_DIR=$(dirname "$0") || exit 1
SCRIPT_DIR=$(CDPATH='' cd "$SCRIPT_DIR" && pwd) || exit 1

manifest=$(tr '\n' ' ' < "$SCRIPT_DIR/vcpkg.json") || exit 1
baseline=$(printf '%s\n' "$manifest" | sed -n 's/.*[{,][[:space:]]*"builtin-baseline"[[:space:]]*:[[:space:]]*"\([0-9a-fA-F]\{40\}\)"[[:space:]]*[,}].*/\1/p')
if [ -n "$baseline" ]; then
    printf '%s\n' "$baseline"
else
    printf '%s\n' 'builtin-baseline must be a 40-digit Git SHA' >&2
    exit 1
fi
