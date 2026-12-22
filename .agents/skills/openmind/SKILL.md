---
name: openmind
description: Use OpenMind's root shell scripts for repository status, Git and GitHub operations, builds, model launchers and patch submissions. Use when invoking, composing, adding or changing these scripts.
---

Run from the target worktree's root. Follow its AGENTS.md. Discover the available commands with `git ls-files -- ':(top,glob)*.sh'`. A request like `./update.sh` selects that script directly.

Prefer the matching executable. Read its usage and relevant code before running unfamiliar commands. Check the actual defaults, arguments, environment and side effects in this checkout. Some wrappers install tools, launch other agents or publish changes.

| Intent | Root commands |
| --- | --- |
| Inspect checkout or revision | `./status.sh`, `./branchname.sh`, `./current-commit-id.sh`, `./show.sh` |
| Sync, apply or amend | `./update.sh`, `./am.sh`, `./amend.sh` |
| Query GitHub or discover forks | `./gh.sh`, `./forks.sh`, `./branches.sh` |
| Publish or open a PR | `./submit.sh`, `./push.sh`, `./pr.sh`, `./upstream.sh` |
| Build or draw | `./cmake.sh`, `./draw.sh` |
| Launch a requested tool | `./ollama.sh`, `./harness.sh`, `./claude.sh`, `./codex.sh`, `./copilot.sh` |
| Run a Python tool | `./uvx.sh`, `./uv.sh` |
| Review changes | `./review.sh`, `./coderabbit.sh` |

Availability varies by branch. Check the local script before relying on an example. Check authorization before external writes or delegation. Keep credentials out of output. Distinguish a published branch from a verified PR.

When extending a root command, pair the script with its test in `script/tests/`. Follow [hostname.sh](../../../hostname.sh) and [its test](../../../script/tests/test_hostname.sh). Keep the implementation in the script so humans and agents run the same code.
