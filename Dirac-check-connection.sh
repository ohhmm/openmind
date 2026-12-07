#!/usr/bin/env bash
set -eo pipefail

api_url=${QCI_API_URL:-https://api.qci-prod.com}
token=${QCI_TOKEN:-${QCI_PASSWORD:-${QCI_LOGIN:-}}}
curl_options=(-q --silent --fail --connect-timeout 5 --max-time 15 --proto '=https' --globoff)

check_dirac() {
  if [[ -z "$token" ]]; then
    echo "Dirac authentication requires QCI_TOKEN (or QCI_PASSWORD/QCI_LOGIN)"
    return 1
  fi
  if ! command -v jq > /dev/null; then
    echo "Dirac authentication check requires jq"
    return 1
  fi

  local access_token allocations
  access_token=$(printf '%s' "$token" | jq -Rs '{refresh_token: .}' |
    curl "${curl_options[@]}" --header 'Content-Type: application/json' --data-binary @- -- "${api_url%/}/auth/v1/access-tokens/" |
    jq -er '.access_token | strings | select(length > 0)') || access_token=$token

  if ! allocations=$(printf 'Authorization: Bearer %s\n' "$access_token" |
    curl "${curl_options[@]}" --header @- -- "${api_url%/}/optimization/v1/jobs/allocations"); then
    echo "Could not retrieve Dirac allocations. Check the credentials and API connection."
    return 1
  fi
  if ! jq -e '.allocations.dirac | .metered == false or (.seconds | numbers | . > 0)' <<< "$allocations" > /dev/null 2>&1; then
    echo "QCI authentication succeeded, but the response did not confirm usable Dirac allocation."
    return 1
  fi
  echo "QCI authentication succeeded and Dirac allocation is available."
}

if check_dirac; then
  echo "configured=true" >> "${GITHUB_OUTPUT:-/dev/null}"
else
  echo "configured=false" >> "${GITHUB_OUTPUT:-/dev/null}"
  exit 1
fi
