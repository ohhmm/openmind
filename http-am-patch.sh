#!/bin/sh
# Listen for HTTP POST with a patch/diff and apply it, pushing the result to a new branch.
# Delegates listening to httpostin.sh and patch application to am.sh.
# Usage: PORT=8080 ./http-am-patch.sh
cd "`dirname "$0"`"
PORT=${PORT:-8080}
export PORT
exec ./httpostin.sh ./patch-consumer.sh