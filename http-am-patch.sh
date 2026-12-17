#!/usr/bin/env bash
# Listen for HTTP POST with multipart form containing 'patch' (diff file) and 'branch' (target branch).
# Apply the patch onto a clean origin/main checkout and push to the specified branch.
cd `dirname "$0"`
PORT=${PORT:-8080}

while true; do
  echo "Listening on $PORT"
  # Netcat listens, then we process the request.
  nc -l $PORT -q 1 | {
    # Read request line (e.g., POST / HTTP/1.1)
    read -r request_line
    # Collect headers until an empty line.
    boundary=""
    while read -r header && [[ -n $header && $header != $'\r' ]]; do
      if [[ $header =~ ^Content-Type:\ multipart/form-data\;\ boundary=(.*) ]]; then
        boundary="${BASH_REMATCH[1]}"
      fi
    done
    # Read the rest as body.
    body=$(cat)
    # Use Python to parse multipart data and perform git actions.
    python3 - <<PY
import sys, subprocess, tempfile, email, os
data = sys.stdin.buffer.read()
msg = email.message_from_bytes(data, policy=email.policy.default)
patch_content = None
branch_name = None
for part in msg.iter_parts():
    if part.get_content_disposition() != 'form-data':
        continue
    name = part.get_param('name', header='content-disposition')
    if name == 'patch':
        patch_content = part.get_payload(decode=True)
    elif name == 'branch':
        branch_name = part.get_payload(decode=True).decode().strip()
if not patch_content or not branch_name:
    sys.exit(0)
# Write patch to a temporary file.
with tempfile.NamedTemporaryFile(delete=False) as tf:
    tf.write(patch_content)
    patch_path = tf.name
# Git workflow.
subprocess.run(['git', 'fetch', 'origin'], check=True)
subprocess.run(['git', 'checkout', '--detach', 'origin/main'], check=True)
subprocess.run(['git', 'apply', patch_path], check=True)
subprocess.run(['git', 'checkout', '-b', branch_name], check=True)
subprocess.run(['git', 'push', 'origin', branch_name], check=True)
PY
    # Simple HTTP response.
    echo -e "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nOK"
  }
  # Small pause to avoid rapid restart loops.
  sleep 1
done
