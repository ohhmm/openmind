#!/bin/sh
# Usage: ./uv.sh <command> [args...]   e.g. ./uv.sh tool install reflection-mirror
# Runs uv, installing it when missing.

UV=${UV:-uv}
UV_INSTALL_DIR="${UV_INSTALL_DIR:-$HOME/.local/bin}"

if ! command -v "$UV" >/dev/null 2>&1 &&
   [ -x "$UV_INSTALL_DIR/uv" ]; then
   UV="$UV_INSTALL_DIR/uv"
fi

if ! command -v "$UV" >/dev/null 2>&1; then
   echo "uv not found; installing it." >&2
   curl -LsSf https://astral.sh/uv/install.sh | sh || false
fi

if ! command -v "$UV" >/dev/null 2>&1 &&
   [ -x "$UV_INSTALL_DIR/uv" ]; then
   UV="$UV_INSTALL_DIR/uv"
fi

if ! command -v "$UV" >/dev/null 2>&1; then
   printf 'uv not found at %s/uv\n' "$UV_INSTALL_DIR" >&2
   false
elif [ "$#" -eq 0 ]; then
   printf 'Usage: %s <command> [args...]\n' "$0" >&2
   false
else
   exec "$UV" "$@"
fi