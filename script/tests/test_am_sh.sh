#!/bin/bash
# Functional tests for am.sh across all input scenarios:
#   patch via filepath, patch via stdin, diff via filepath, diff via stdin.
# Patch (mbox) paths commit with the patch's own message (git am).
# Diff paths apply, stage, and commit via ./commit.sh (stubbed here to avoid LLM calls).
set -e

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
bash -n "$ROOT/am.sh"

# Build a fresh hermetic repo per scenario; return its path via global REPO.
make_repo() {
  REPO=$(mktemp -d)
  git init -q --bare "$REPO/remote.git"
  git clone -q "$REPO/remote.git" "$REPO/work"
  git -C "$REPO/work" config user.email t@t
  git -C "$REPO/work" config user.name t
  echo base > "$REPO/work/f.txt"
  git -C "$REPO/work" add f.txt
  git -C "$REPO/work" commit -qm base
  git -C "$REPO/work" push -q origin HEAD:main
  git clone -q "$REPO/remote.git" "$REPO/checkout"
  # Stub commit.sh so the diff path does not invoke an LLM.
  cat > "$REPO/checkout/commit.sh" <<'EOF'
#!/bin/sh
git commit -qm "diff commit via stub"
EOF
  chmod +x "$REPO/checkout/commit.sh"
  cp "$ROOT/am.sh" "$REPO/checkout/"
}

# Produce an mbox patch and a plain diff, both changing f.txt base->patched.
make_inputs() {
  echo patched > "$REPO/work/f.txt"
  git -C "$REPO/work" add f.txt
  git -C "$REPO/work" commit -qm "patch commit"
  git -C "$REPO/work" format-patch -1 --stdout > "$REPO/p.mbox"
  git -C "$REPO/work" reset -q --hard HEAD~1
  echo patched > "$REPO/work/f.txt"
  git -C "$REPO/work" diff > "$REPO/p.diff"
  git -C "$REPO/work" reset -q --hard HEAD
}

assert_applied() {
  grep -q 'patched' "$REPO/checkout/f.txt" || { echo "FAIL: $1 (f.txt not patched)"; cat "$REPO/checkout/run.log" 2>/dev/null; exit 1; }
}

# Scenario 1: patch via filepath -> git am commits with patch's own message.
make_repo; make_inputs
(cd "$REPO/checkout" && ./am.sh "$REPO/p.mbox" > run.log 2>&1)
assert_applied "patch/filepath"
grep -q 'patch commit' <(git -C "$REPO/checkout" log --oneline) || { echo "FAIL: patch/filepath (patch message not used)"; exit 1; }
rm -rf "$REPO"

# Scenario 2: patch via stdin -> git am commits with patch's own message.
make_repo; make_inputs
(cd "$REPO/checkout" && ./am.sh < "$REPO/p.mbox" > run.log 2>&1)
assert_applied "patch/stdin"
grep -q 'patch commit' <(git -C "$REPO/checkout" log --oneline) || { echo "FAIL: patch/stdin (patch message not used)"; exit 1; }
rm -rf "$REPO"

# Scenario 3: diff via filepath -> git apply + stage + commit.sh.
make_repo; make_inputs
(cd "$REPO/checkout" && ./am.sh "$REPO/p.diff" > run.log 2>&1)
assert_applied "diff/filepath"
grep -q 'diff commit via stub' <(git -C "$REPO/checkout" log --oneline) || { echo "FAIL: diff/filepath (commit.sh not used)"; exit 1; }
rm -rf "$REPO"

# Scenario 4: diff via stdin -> git apply + stage + commit.sh.
make_repo; make_inputs
(cd "$REPO/checkout" && ./am.sh < "$REPO/p.diff" > run.log 2>&1)
assert_applied "diff/stdin"
grep -q 'diff commit via stub' <(git -C "$REPO/checkout" log --oneline) || { echo "FAIL: diff/stdin (commit.sh not used)"; exit 1; }
rm -rf "$REPO"

echo "am.sh patch/diff stdin/filepath tests passed"