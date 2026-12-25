#!/bin/sh
SCRIPT_DIR=$(dirname "$0") || exit 1
SCRIPT_DIR=$(CDPATH='' cd "$SCRIPT_DIR" && pwd) || exit 1
MODEL=Beam-1.0-501B-A23B
MIRROR_CMD=mirror

if ! command -v "$MIRROR_CMD" >/dev/null 2>&1; then
   ./uv.sh tool install reflection-mirror || false
   MIRROR_CMD="${UV_TOOL_BIN_DIR:-$HOME/.local/bin}/mirror"
fi

cd "$SCRIPT_DIR" &&
   exec "$SCRIPT_DIR"/caffeinate.sh "$MIRROR_CMD" --api reflection --model "$MODEL" "$@"
