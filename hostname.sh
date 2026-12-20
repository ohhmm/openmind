#!/bin/sh
# Usage: [URL=<url>] hostname.sh [<URL>]
# Precedence: CLI argument > URL environment variable > this machine's hostname

URL=${1:-${URL:-$(uname -n)}}

rest=${URL#*://}         # drop scheme (no-op if none)
rest=${rest%%/*}         # drop path
rest=${rest##*@}         # drop userinfo
host=${rest%%:*}         # drop port (or :path in scp-style)
printf '%s\n' "$host" | tr '[:upper:]' '[:lower:]'
