#!/bin/sh
set -e

api_url=${QCI_API_URL:-https://api.qci-prod.com}
token=${QCI_TOKEN:-${QCI_PASSWORD:-${QCI_LOGIN:-}}}

check_dirac() (
  if [ -z "$token" ]; then
    echo "Dirac authentication requires QCI_TOKEN (or QCI_PASSWORD/QCI_LOGIN)"
    return 1
  fi
  if ! command -v jq > /dev/null; then
    echo "Dirac authentication check requires jq"
    return 1
  fi

  set -- -q --silent --fail --connect-timeout 5 --max-time 15 --proto '=https' --globoff
  access_token=$(
    request=$(printf '%s' "$token" | jq -Rs '{refresh_token: .}') &&
    response=$(curl "$@" --header 'Content-Type: application/json' --data-binary @- -- "${api_url%/}/auth/v1/access-tokens/" <<EOF
$request
EOF
    ) &&
    printf '%s' "$response" | jq -er '.access_token | strings | select(length > 0)'
  ) || access_token=$token

  if ! allocations=$(printf 'Authorization: Bearer %s\n' "$access_token" |
    curl "$@" --header @- -- "${api_url%/}/optimization/v1/jobs/allocations"); then
    echo "Could not retrieve Dirac allocations. Check the credentials and API connection."
    return 1
  fi
  if ! printf '%s\n' "$allocations" | jq -e '.allocations.dirac | .metered == false or (.seconds | numbers | . > 0)' > /dev/null 2>&1; then
    echo "QCI authentication succeeded, but the response did not confirm usable Dirac allocation."
    return 1
  fi
  echo "QCI authentication succeeded and Dirac allocation is available."
)

if check_dirac; then
  echo "configured=true" >> "${GITHUB_OUTPUT:-/dev/null}"
else
  echo "configured=false" >> "${GITHUB_OUTPUT:-/dev/null}"
  exit 1
fi
