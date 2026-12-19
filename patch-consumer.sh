#!/bin/sh
# Consume one HTTP request piped by httpostin.sh: extract the patch and branch
# multipart fields, apply the patch in a clean origin/main worktree, and push
# the result to a new branch.
# Usage: invoked by httpostin.sh with the full request on stdin.
SCRIPT_DIR=`cd "`dirname "$0"`" && pwd`
WORKTREE=${WORKTREE:-/tmp/http-am-patch-worktree}
# Parse the request: headers until the blank line, then exactly Content-Length bytes.
parsed=`python3 -c '
import sys
from email import message_from_bytes
from email.policy import default
data = sys.stdin.buffer.read()
head, _, body = data.partition(b"\r\n\r\n")
headers = head.decode(errors="replace")
boundary = length = None
for line in headers.splitlines():
    if line.lower().startswith("content-type:") and "boundary=" in line:
        boundary = line.split("boundary=", 1)[1].strip().strip("\"")
    elif line.lower().startswith("content-length:"):
        length = int(line.split(":", 1)[1])
body = body[:length] if length is not None else body
msg = message_from_bytes(
    b"Content-Type: multipart/form-data; boundary=" + boundary.encode()
    + b"\r\n\r\n" + body, policy=default)
patch = branch = None
for part in msg.iter_parts():
    if part.get_content_disposition() != "form-data":
        continue
    name = part.get_param("name", header="content-disposition")
    if name == "patch":
        patch = part.get_payload(decode=True)
    elif name == "branch":
        branch = part.get_payload(decode=True).decode().strip()
sys.stdout.buffer.write(patch or b"")
sys.stderr.write(branch or "")
' 2>"$WORKTREE.branch" > "$WORKTREE.patch"`
[ -s "$WORKTREE.patch" ] || exit 1
branch=`cat "$WORKTREE.branch" 2>/dev/null`
[ -n "$branch" ] || exit 1
# Apply in a clean worktree and push. am.sh applies to its own directory, so
# run a copy from inside the worktree.
(
    cd "$WORKTREE" &&
    git fetch origin &&
    git checkout --detach origin/main &&
    git checkout -- . && git clean -fd &&
    cp "$SCRIPT_DIR/am.sh" ./am.sh &&
    ./am.sh "$WORKTREE.patch" &&
    rm -f ./am.sh &&
    git checkout -b "$branch" &&
    git add -A &&
    git commit -m "Apply patch" &&
    git push origin "$branch"
)
status=$?
rm -f "$WORKTREE.patch" "$WORKTREE.branch"
exit $status