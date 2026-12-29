#!/bin/sh
# Listen for HTTP POST with multipart form containing 'patch' (diff file) and 'branch' (target branch).
# Apply the patch onto a clean origin/main checkout and push to the specified branch.
export PORT=${PORT:-80}
exec ./httpostin.sh ./foreach-post-attachment.sh ./am.sh