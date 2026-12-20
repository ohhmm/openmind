#!/bin/sh
# List public forks of the current GitHub repository.

SCRIPT_DIR=`dirname "$0"`

# Get remote URL of origin
remote_url=$(git -C "$SCRIPT_DIR" remote get-url origin 2>/dev/null) || {
  echo "Error: unable to get origin remote URL" >&2
  exit 1
}

# Extract owner and repo from supported URL formats
if [[ "$remote_url" == https://github.com/*/* ]]; then
  path=${remote_url#https://github.com/}
elif [[ "$remote_url" == git@github.com:*/* ]]; then
  path=${remote_url#git@github.com:}
else
  echo "Error: unsupported remote URL format: $remote_url"
  exit 1
fi

owner=$(printf '%s' "$path" | cut -d/ -f1)
repo=$(printf '%s' "$path" | cut -d/ -f2 | sed 's/\.git$//')

api_url="https://api.github.com/repos/$owner/$repo/forks?per_page=100"

# Fetch forks via GitHub API
response=$(curl -sSf "$api_url") || {
  echo "Error: failed to fetch forks from GitHub API"
  exit 1
}

# Print fork names
printf '%s\n' "$response" \
 | sed -n 's/.*"full_name": *"\([^"]*\)".*/\1/p' \
 | sort