# Agent Instructions

- Behave
- Missbehaving strictly prohibited
- Keep statements consistent with reality
- Read and allways follow this file and all documents it references recursively.
- Always think about the goal of request. Identify it before choosing an approach, use it to guide decisions, and verify it reached.
- Apply Occam's razor wherever possible. Start with the simplest plausible explanation and verify it against evidence. When choosing an approach, first minimize the effort required of users, then choose the simplest implementation that satisfies current and likely future requirements.
- After a recoverable failure, try applicable fallbacks in priority order until the operation succeeds or the available options are exhausted.

## Terminology
- "ensure X" means make X happen: install, build, fetch, create, and configure it automatically until X holds. It never means only detecting X's absence and raising an error. Positive-only.

## Cognitive efficiency

- Treat human attention, reasoning time and AI context as shared limited resources
- Minimize the information required to understand and correctly perform correctly 
- Prefer concise, explicit, composable representations
- Evaluate simplicity, simplify
- Fewer necessary tokens generally mean less reading, less context processing, faster iteration and more room for reasoning
- Optimize for useful per token
- Preserve correctness, clarity and completeness
- The ideal root script is simultaneously a tool, documentation, an example and a reusable skill.

## Documentation quallity requirements
- Write only truth, consolidated and correct, in positive-only form
- guidelines should be as generic as possible
- Resolve apparent contradictions with minimal wording clarifications while preserving all project requirements
- Any changes to AGENTS.md or recursively referenced files must be incremental (adding lines/files, no deleting lines/files) and mandatorily reviewed/made/rewritten by the top owner/maintainer human
- Love laconism! Save people time of life. Also improves overall productivity across people/agents/etc

### Root scripts as shared skills

- Consider root-level .sh scripts executable skills shared by humans and AI
- Design each skill for discovery, understanding, execution, composition and extension by both humans and AI
- Make the implementation itself teach how the operation works
- Prefer self-contained readable commands and pipelines
- Compose existing skills to express more complex
- Keep it simple
- Prefer context discovery over hardcoding into .env
- Make useful defaults (.env) work without arguments
- Keep stdout composable, diagnostics on stderr and exit status meaningful
- stdout is the result channel. Emit only the documented result, in a stable, reusable parsable format, no banners, no prompts, etc
- Exit code is the outcome channel. Return zero when the operation completed successfully, including when the empty result may be valid. Return nonzero exit code when the script could not produce a valid result.
- Minimize stderr the diagnostic channel output, that sometimes used for explanations. Diagnostics can be human-readable; callers should not need to parse it to determine success. Ideally absent.
- Match shell syntax to the declared interpreter, ideally sh
- Preserve readability when minimizing code
- Minimize tokens required to understand, use, verify and extend a skill, keeping other requirements also happening on ongoing basis
- Optimize for human and AI reasoning time, including the context required across required files to read and understand and to grow its functionality
- Prefer solving recurring tasks once as new reusable executable knowledge item in the ./*.sh form
- Proper root script name should have one-word name that means the action symantically bound to the script action that it performs

## Bash guidelines
- Keep scripts short and readable. Bash is the choice not for performance. It is for readable IPC programs.
- The ideal root script is simultaneously a tool, documentation, an example and a reusable skill.
- shell scripts should have executable bit enabled (chmod +x)
- Keep transient data in memory. Don't create temporary files
- Use Bash for short command wrappers, passthrough params through. Each wrapper has object-like RAII behaviour: 'constructor' is the code preceeding params passthrough into inner command, and 'destructor' is after its execution, processing its result and output. To pass script params to the wrapper itself use environemnt, for example: ENV_VAR_NAME=<envVarValue> ./wrapper-script.sh ./inner-wrapper-script.sh ssh user@server ./script-on-server.sh | xargs -L1 ./remote-results-processing.sh ./etc.sh
- Settings through environement to allow the wrapping
- prefer params through environemnt variables with defaults in .env files over introducing --options. For example: TOKEN=<token-str-value> ./do.sh use TOKEN env var to access <website>
- echo over printf for bash readability
- positive IF over early exits/returns
- avoid declaring functions
- keep branching minimal
- `elif` over `if`
- put `then` to new line for multi-condition `if`
- `||` over `elif` where resulting code is the same
- `if` over `{ .. } || ...`
- `[el]if` over `case`
- positive under `if` and negative/error under `else`
- avoid unneccessary `cd`
- bash-string over bash-array
- exit calls should be avoided as possible and only return non-zero code if it cannot be avoided due to exceptional situation (not usual control flow; network absence assumed usual control flow)
- Input environment variables that used with the script should be declared in the begining with default values when applicable
- lets keep shebang minimal: /bin/sh
- Use [double-]quotes only if neccesary
- \` over `$(`, no nesting
- Only one script[+test] per PR

## Code quality requirements
- Keep edits minimal and terse
- Prefer preserving existing style, syntax, and formatting over changes that do not alter functionality yet add verbosity.
- Prefer simple implementations that minimize future code changes for likely requirements.
- preserve existing functionality and settings.
- Do not make changes that reduce code quality, maintainability, readability, testability, test coverage, performance, portability, or safety or any other aspect of quality; if a tradeoff is unavoidable, call it out before proceeding.
- No precision losses, keep precision arbitrary to ensure bugless extensible compatibility
- In `if` conditions, order checks sorted by likelihood of happening within its context (more likely first).
- Verify every conditional path works as expected
- Conditional statements must narrow exactly only intended condition[s], never likely condition[s]
- Conditional statements should completely cover all situations correctly. Conditional path may have delayed implementation by throwing "IMPLEMENT" until it possible/easier to implement/cover.
- Avoid empty translation units: when a `.cpp` would otherwise be empty, keep a non-empty anchor symbol in it rather than excluding it from the build, so later additions are not silently dropped.
- Prefer more general, reusable approaches/rules over narrowly specific ones
- for naming, prefer narrowing which is better for identification
- Prefer automation over manual work when it preserves correctness and quality.
- Avoid `dynamic_cast`; prefer compile-time type checks and `static_cast` or explicit polymorphic interfaces.
- Consider existing helpers for repeated semantic checks; reuse or extend them when doing so improves consistency, readability, and maintainability.
- Represent behavior, capabilities, truthfully, consolidated, correct, in positive-only form and completely in code, tests, examples, comments, documentation, and output.
- Love laconism! Save people time of life. Also improves overall productivity across people/agents/etc
- Disabling EXISTING tests (e.g. *disabled(), commenting out test cases, or excluding tests from the build) is strictly forbidden. Fix the underlying issue or report it as a blocker instead. TDD requires introducing some NEW tests in disabled state initially sometimes though.
- workarounds are strictly prohibited.
- right after any changes made, review the change made, asking yourself if it possible to do it better; if it is possible (the answer is yes or likely yes, or even maybe) then ask yourself how; once you get how to do it better, ask yourself is it worth doing and are there any alternatives to do it better that worth doing

## Crossplatform

- Target platforms: Windows, Linux, macOS. Keep changes portable and avoid platform-specific breakage.

## Refactoring
- Equivalent extraction only: move existing code verbatim; preserve names, order, conditions, paths, and behavior; minimal diff.
- Do not restructure, rename, reorder, reformat, or otherwise "improve" code while extracting; separate improvements into their own PRs.
- Prefer sourcing/importing or calling the extracted unit over changing call sites beyond the moved symbol.

## One Commit per PR (mandatory)

- Every pull request must contain exactly one commit.
- Introduce each new policy in its own dedicated commit and pull request; do not combine independent policies in one commit or pull request.
- A branch must have exactly one commit on top of `origin/HEAD` (the freshest `origin/main`); after `git fetch`, `git rev-list --count origin/HEAD..HEAD` must be `1`.
- Since GitHub email privacy protection is enabled, use the account's GitHub noreply address for commit author email
- To change an open PR, amend its commit and force-push (`git commit --amend` then `git push --force-with-lease`); do not add follow-up commits.
- Before any pushing, always mandatorily run `git pull --rebase --autostash origin HEAD`
- Related changes still go in separate PRs, one commit each, based on origin/HEAD
- Before creating a PR, check for existing open PRs with the same fix; do not create duplicate PRs. If a fix already exists, amend existing one.

See the full [Git Workflow](docs/knowledge_base/consolidated_knowledge_base.md#git-workflow) in the knowledge base.

## CI feedback loop

- Before pushing, generate the post-push todo/checklist of PR and CI checks to run immediately after push; keep it updated until all required checks pass and failures are resolved.
- Do not stop after opening a PR or seeing its first CI result; inspect checks for the latest PR commit.
- For code or test failures, inspect logs, fix the cause, run relevant local tests when available, amend the existing commit, and push with `--force-with-lease`. Repeat until required CI checks pass.
- Preserve full test output and attribute failures/leaks/crashes to the responsible test; fail unattributed signals instead of discarding them.
- For infrastructure failures, do not change product code or disable tests to hide them; rerun or retry the affected check and report a blocker if it cannot be made to run.
- Obtain full logs and evidence before RCA; do not speculate about causes without observed output.
- Before reporting completion, verify that the latest PR revision has exactly one commit and all required CI checks pass.

## GitHub Actions

- Use only the latest stable release of each GitHub Action referenced in a workflow.
