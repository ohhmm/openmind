#!/bin/sh
# test_hostname.sh - run from the directory containing hostname.sh
SCRIPT_DIR=`dirname "$0"`
root=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)

script=${HOSTNAME_SH:-$root/hostname.sh}
fail=0
count=0

# check DESCRIPTION EXPECTED [args...]   (runs with URL unset)
check() {
  desc=$1 expected=$2; shift 2
  actual=$(env -u URL "$script" "$@")
  count=$((count + 1))
  if [ "$actual" = "$expected" ]; then
    echo "ok   - $desc"
  else
    echo "FAIL - $desc: expected '$expected', got '$actual'"
    fail=$((fail + 1))
  fi
}

# check_env DESCRIPTION EXPECTED URL_VALUE [args...]   (runs with URL set)
check_env() {
  desc=$1 expected=$2 urlval=$3; shift 3
  actual=$(URL=$urlval "$script" "$@")
  count=$((count + 1))
  if [ "$actual" = "$expected" ]; then
    echo "ok   - $desc"
  else
    echo "FAIL - $desc: expected '$expected', got '$actual'"
    fail=$((fail + 1))
  fi
}

# --- URL forms (via CLI) ---
check "https URL"           github.com   'https://github.com/user/repo'
check "http URL"            github.com   'http://github.com/user/repo'
check "ssh URL with port"   github.com   'ssh://git@github.com:22/user/repo'
check "scp-style"           github.com   'git@github.com:user/repo.git'
check "userinfo + port"     example.com  'https://user:pw@example.com:8080/x'
check "bare host"           example.com  'example.com'
check "host with path only" example.com  'example.com/some/path'
check "no path"             github.com   'https://github.com'
check "uppercase lowercased" github.com  'https://GitHub.COM/User/Repo'
check "@ in path ignored"   example.com  'https://example.com/a@b'
check "lookalike kept"      github.com.evil.com 'https://github.com.evil.com/x'

# --- precedence: CLI > env > default ---
check_env "env var used"         a.com "https://a.com"
check_env "CLI beats env"        b.com "https://a.com" 'https://b.com'
check_env "empty CLI -> env"     a.com "https://a.com" ''
check     "default is uname -n"  "$(uname -n | tr '[:upper:]' '[:lower:]')"
check_env "empty env -> default" "$(uname -n | tr '[:upper:]' '[:lower:]')" ''

echo "$((count - fail))/$count passed"
[ "$fail" -eq 0 ]
