#!/bin/sh
# Generic wrapper: listen for HTTP POST, pass each accepted request body to the given command for deserialization/processing.
# Usage: PORT=80 ./httpostin.sh command [args...]  (full request piped to command stdin; response written by wrapper)
PORT=${PORT:-80}
while true; do
  echo "Listening on $PORT"
  # Netcat listens, then we forward the request to the consumer and respond.
  nc -l $PORT -w 1 | "$@"
  echo -e "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nOK"
done