#!/bin/sh
# Usage: ./uvx.sh <tool-spec> [args...]   e.g. ./uvx.sh ruff check .
# Runs a Python tool via uvx, installing uv/uvx when missing.

UVX=${UVX:-uvx}
UV_INSTALL_DIR="${UV_INSTALL_DIR:-$HOME/.local/bin}"

if ! command -v "$UVX" >/dev/null 2>&1 &&
   [ -x "$UV_INSTALL_DIR/uvx" ]; then
   UVX="$UV_INSTALL_DIR/uvx"
fi

if ! command -v "$UVX" >/dev/null 2>&1; then
   echo "uv not found; installing it." >&2
   curl -LsSf https://astral.sh/uv/install.sh | sh || false
fi

if ! command -v "$UVX" >/dev/null 2>&1 &&
   [ -x "$UV_INSTALL_DIR/uvx" ]; then
   UVX="$UV_INSTALL_DIR/uvx"
fi

if ! command -v "$UVX" >/dev/null 2>&1; then
   printf 'uvx not found at %s/uvx\n' "$UV_INSTALL_DIR" >&2
   false
elif [ "$#" -eq 0 ]; then
   printf 'Usage: %s <tool-spec> [args...]\n' "$0" >&2
   false
else
   exec "$UVX" "$@"
fi