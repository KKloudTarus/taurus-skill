# Taurus delivery standard

A delivery-standard skill pack for Claude Code, Codex, and OMP. Claude and Codex
install globally. OMP installs only into the projects you select, with native
skills, read-only reviewers, and a project-local Git guard extension.

## Install

```bash
git clone https://github.com/KKloudTarus/taurus-skill.git ~/src/taurus-skill
cd ~/src/taurus-skill
./install.sh
```

Start a new Claude Code session afterwards. Update with `git pull` in the clone;
the install uses symlinks, so no reinstall is needed.

```bash
./install.sh --dry-run        # show what would change
./install.sh --githooks       # opt in to global Git-side enforcement
./install.sh --no-gitignore   # skip the global gitignore entries
./install.sh --uninstall      # remove everything the installer created
./install.sh --target codex   # install for Codex instead of Claude Code
./install.sh --target all     # install both
```

What it touches, all idempotently:

| Target | Change |
|---|---|
| `~/.claude/taurus` | symlink to this repo |
| `~/.claude/skills/taurus` | symlink to the one skill |
| `~/.claude/agents/*.md` | symlink per agent |
| `~/.claude/commands/*.md` | symlink per command |
| `~/.claude/settings.json` | adds one `PreToolUse` Bash hook, preserving existing hooks |
| `~/.claude/CLAUDE.md` | replaces the block between the `taurus:begin` and `taurus:end` markers |
| global gitignore | adds `.claude/`, `CLAUDE.md`, `AGENTS.md`, `.mcp.json`, `.codex/` |
| global `core.hooksPath` | unchanged by default; `--githooks` points it at `githooks/` |
| | Opt-in hooks chain back to each repo's own `.git/hooks/<name>` |

Existing files are never overwritten. A path that already exists and is not a
symlink is skipped with a message. Reinstalling prunes symlinks into the repo that
no longer resolve, so a rename or a consolidation leaves nothing stale behind.

Codex uses the same source files through `--target codex`. `git pull` still updates
policy, because the installed entries are symlinks. Codex has no custom slash
commands, so each command is a skill invoked as `$taurus-verify` and the other four
names. Subagents are TOML stubs that point back at `agents/*.md`. The installer does
not write `~/.codex/config.toml`. On Windows the hook command is stored as
`commandWindows`, because Codex runs hooks with cmd.exe. The Windows command uses
Windows PowerShell's `-EncodedCommand` to pass installed paths without cmd.exe
quoting, including spaces and Unicode. It forwards the JSON payload as UTF-8 and
preserves the guard's exit code. The launcher uses the system PowerShell path under
`%SystemRoot%`, which must not contain spaces. Reinstall with `--target codex` to
update existing hook wiring, then review and trust the changed hook definition in
Codex.

| Target | Change |
|---|---|
| `~/.codex/taurus` | symlink to this repo (`CODEX_HOME` overrides the directory) |
| `~/.agents/skills/taurus` | symlink to the one skill |
| `~/.agents/skills/taurus-*` | one skill stub per command |
| `~/.codex/agents/*.toml` | symlink per subagent |
| `~/.codex/AGENTS.md` | shared rules, then `rules/codex-delta.md`, between the same markers |
| `~/.codex/hooks.json` | one `PreToolUse` hook for `Bash` and `shell`, preserving existing hooks |
| global gitignore | same entries as the Claude install |

A non-empty `AGENTS.override.md` hides the global `AGENTS.md`. The installer warns
and leaves the override in place. Trust the new hook in `/hooks` before Codex will
run it. Commit rules do not change: `AGENTS.md` stays uncommitted, and `.codex/`
is blocked the same way `.claude/` is. The installer does not enable commit
attribution.

## OMP: selected projects only

Use an existing project directory. OMP is deliberately not included in `--target all`,
which still means the two global targets.

```bash
./install.sh --target omp --project /path/to/project --dry-run
./install.sh --target omp --project /path/to/project
```

On Windows, no Bash or symlink privileges are needed for the direct installer:

```powershell
python compat/omp/install.py --project "C:\work\my project" --dry-run
python compat/omp/install.py --project "C:\work\my project"
```

Run the same command separately for each project you want to opt in. Start OMP
from that project root; do not assume launching in a child folder loads native
project extensions. OMP must support project extensions, native skills, task agents,
and `.omp/RULES.md`. The guard needs Git and Python on PATH (`python` on Windows,
`python3` elsewhere); `TAURUS_PYTHON` can name an absolute interpreter executable.

| Project path | Installed content |
|---|---|
| `.omp/skills/taurus` | Shared router and references |
| `.omp/skills/taurus-*` | Five native workflow skill adapters |
| `.omp/commands/*.md` | Native `/deliver`, `/verify`, `/panel`, `/ship`, and `/style` workflow aliases |
| `.omp/agents/*.md` | Ten read-only reviewer adapters using `@default` and auto effort |
| `.omp/extensions/taurus.ts` | Native `bash` pre-tool Git guard |
| `.omp/taurus` | Shared agent, command, rule, and Python hook resources |
| `.omp/RULES.md` | Managed rules block, preserving surrounding project rules |
| `.omp/taurus-install.json` | Ownership checksums for update and uninstall |

No global OMP files, model roles, credentials, global Git ignore, or `core.hooksPath`
are changed. Existing `.omp/config.yml`, `models.yml`, and unrelated agents stay
untouched. The installer does not create an `AGENTS.md` that would shadow project
instructions. `.omp/` stays local; add it to your project's local exclude rules if
desired. The Git guard rejects staging it even without an ignore entry.

OMP uses copies, not symlinks. After updating the source clone, rerun the installer
for each project. It refuses conflicting files or locally edited managed copies
before writing. Resolve those conflicts explicitly; it never silently overwrites
them. Uninstall removes unchanged owned assets and preserves edited assets:

```bash
./install.sh --target omp --project /path/to/project --uninstall
# Native Windows equivalent:
python compat/omp/install.py --project "C:\work\my project" --uninstall
```

An existing hand-written `.omp/` setup is user-owned. Back up and move only its
conflicting Taurus files before switching to this installer; do not remove unrelated
agents, settings, or rules. The installer does not silently adopt symlinks or files
that were created outside its ownership manifest.

Use `/skill:taurus` for the router. Native `/deliver`, `/verify`, `/panel`, `/ship`,
and `/style` invoke the same workflows as the skills below. OMP built-ins reserve
their names first; if a client version reserves one of these aliases, use its
`/skill:taurus-*` form.

```text
/skill:taurus-deliver implement the requested feature
/skill:taurus-verify branch
/skill:taurus-panel compare these designs
/skill:taurus-ship prepare the authorized PR
/skill:taurus-style README.md
```

`rules/omp-delta.md` adapts the shared contracts: the orchestrator coordinates,
executors implement and run checks, and reviewers inspect the resulting evidence.
Reviewers have only `read`, `grep`, and `glob`; unavailable evidence stays an
explicit unknown, not a claimed pass. Native `task` dispatch uses `context`,
`tasks[]`, and `solutionSpace`. Existing user model mappings are not replaced.
A separate user-defined `pr-gate` is opt-in only, never a Taurus lifecycle step.

The extension blocks failing Git guard checks on the native `bash` tool and returns
the guard's bounded diagnostic so the caller can correct the rejected command. It is
not an OS sandbox: eval subprocesses, external terminals, and other execution tools
are not intercepted. Disabling project extensions disables this guard. The OMP
installer rejects `--githooks` rather than changing machine-wide policy.

## Commands

| Command | Does |
|---|---|
| `/deliver <task>` | Risk-tiered delivery from inspection through verification evidence |
| `/verify [scope]` | Tier-aware checks, reviewers, and a worktree-bound JSON report |
| `/panel <question>` | 2 to 3 independent agents on a decision, then an unbiased synthesis |
| `/ship [subject]` | Pre-commit audit, atomic commits, PR body |
| `/style [files]` | Review prose for natural voice and inspect linter signals |

## The skill

One shared router skill, `taurus`, carries the rules and routes to the references.
Codex and OMP additionally expose the five workflow adapters as skill entries.

The client sees the skill name and description during selection. It loads the router only
when Taurus applies, then reads the engineering baseline and the smallest set of
references required by the actual risk. It does not preload the reference directory.
Engineering work reports that choice once:

```text
TAURUS ROUTE: tier=1; refs=engineering-baseline,infrastructure-delivery; review=agents
```

Review cost follows the same tier. Tier 0 uses the full panel, tier 1 uses the matched
reviewer and only necessary specialists, and tier 2 stays with focused checks and
self-review. An extra panel requires an explicit request, a hard-to-reverse decision,
or unresolved material evidence.

| Reference | Covers |
|---|---|
| `engineering-baseline.md` | Interrogation questions, rigor tiers, work sequence, definition of done |
| `writing-voice.md` | Natural technical voice, artifact-specific tone, and linter limits |
| `git-discipline.md` | Branching, commits, PRs, no AI attribution, no local agent config in any repo |
| `conventional-commits.md` | The full Conventional Commits 1.0.0 grammar, allowed types, footers, breaking changes |
| `clean-architecture.md` | Hexagonal boundaries, idiomatic Go packages, and feature-oriented frontend structure |
| `test-discipline.md` | What to test, doubles, layers, correctness-critical extras |
| `algorithm-rigor.md` | Complexity against a stated N, query plans, concurrency, pattern selection |
| `system-design.md` | Boundaries, data, async, resilience, API contracts, caching, observability |
| `infrastructure-delivery.md` | Terraform, OpenTofu, Pulumi, Kubernetes, CI/CD, state, plans, policy, rollout |
| `sre-operations.md` | SLI/SLO, error budgets, observability, capacity, incidents, recovery |
| `frontend-quality.md` | Accessibility, browser behavior, async UI states, contracts, Web Vitals |
| `ml-engineering.md` | Data lineage, leakage, reproducibility, evaluation, skew, drift, model rollout |
| `genai-agent-systems.md` | LLM and RAG evals, retrieval permissions, tool safety, memory, cost, rollout |
| `verification-gate.md` | Tier-aware checks and the machine-readable gate report |
| `review-panel.md` | The 2 to 3 agent protocol and the synthesis that trusts none of them |
| `rewrites.md` | Contextual rewrites for stiff, generic, or over-compressed prose |
| `checklists.md` | Reviewing a PR, debugging, refactoring, dependencies, migrations, incidents |

## Agents

All ten are read-only. None can edit the code they review.

`qa-verifier` · `security-auditor` · `performance-auditor` · `architecture-critic` ·
`algorithm-verifier` · `reliability-auditor` · `platform-auditor` ·
`frontend-quality-auditor` · `ai-ml-verifier` · `decision-analyst`

Each returns a structured report with a verdict, a confidence level, findings
anchored to `file:line`, and its unknowns. The caller verifies every finding against
the code before acting on it.

## Enforcement

Four mechanisms run outside the model's judgment.

**Git guard** (`hooks/guard-git.py`, called by client hooks or the OMP extension). Blocks:

- a commit message carrying AI attribution, a `Co-Authored-By` trailer, or a robot emoji
- a commit message that breaks Conventional Commits 1.0.0
- staging, committing, or pushing `.claude/`, `.codex/`, `.omp/`, `.agents/`, `CLAUDE.md`, `AGENTS.md`, `.mcp.json`
- a broad `git add` that would sweep any of those in

It fails closed. bash and git each parse a command line by their own rules, so where
the guard cannot read one with confidence it blocks and says why: a message on stdin,
command substitution, a nested shell, an unresolvable alias, a global flag it does not
know, or a message file that does not exist yet. Two spellings always work: one `-m`
per paragraph, or a message file written in its own command and passed with `-F`.

The guard is the default enforcement layer for Claude Code. `--target codex` wires
the same script. Git-side enforcement in
`githooks/` is optional because `core.hooksPath` affects every Git repository and
can conflict with an existing hook manager or macOS permissions. Enable it only when
that machine-level tradeoff is intentional:

```bash
./install.sh --githooks
```

This repo carries a `.taurus-skill-source` marker, which exempts it from the path
rules so it can version its own configuration. The attribution rules apply everywhere.

**Prose linter** (`hooks/lint-prose.py`). Standalone, usable in CI and in a
pre-commit hook.

```bash
python3 hooks/lint-prose.py docs/*.md
python3 hooks/lint-prose.py --severity warn --format json README.md
echo "$MSG" | python3 hooks/lint-prose.py --stdin --profile commit
```

Exit 0 means no finding reached the configured failure threshold; warnings may still
be printed. Exit 1 means the threshold was reached, and exit 2 is a usage error. Suppress with
`<!-- prose-lint-disable -->` and `<!-- prose-lint-enable -->`, or
`prose-lint-disable-line` on a single line. Code fences, inline code, and URLs are
skipped automatically.

**Commit linter** (`hooks/lint-commit.py`). Validates a message against Conventional
Commits 1.0.0: type prefix, scope shape, subject length, the blank line before the
body, footer tokens, and both breaking-change forms.

```bash
python3 hooks/lint-commit.py .git/COMMIT_EDITMSG
echo "$MSG" | python3 hooks/lint-commit.py --stdin
python3 hooks/lint-commit.py --stdin --pr-title <<< "$PR_TITLE"
```

Same exit codes. Messages git generates itself are skipped: `Merge ...`, `Revert "..."`,
`fixup!`, `squash!`.

**Gate report** (`hooks/gate-report.py`). Writes and validates a machine-readable
verification result bound to the current commit and worktree. The default report is
`.git/taurus/verification.json`, so it stays out of the project tree.

```bash
python3 hooks/gate-report.py write /tmp/taurus-gate-input.json
python3 hooks/gate-report.py validate
python3 hooks/gate-report.py fingerprint
```

A changed commit, tracked file, untracked file, or symlink makes the report stale.
The schema enforces tier-specific checks, domain evidence such as an infrastructure
plan or model evaluation, reviewers, and unresolved findings.

## Using it in a project's CI

```yaml
- run: python3 ~/.claude/taurus/hooks/lint-prose.py $(git diff --name-only origin/main -- '*.md')
- run: python3 ~/.claude/taurus/hooks/lint-commit.py --stdin --pr-title <<< "$PR_TITLE"
```

Install Git-side checks with `./install.sh --githooks` when machine-wide enforcement
is wanted. The gate report is local evidence for the exact pre-ship worktree; CI
should still run its own build, test, lint, and type-check jobs.

## Tests

```bash
./run-tests.sh
```

Seven suites: the prose linter, commit linter, gate report, git guard, git hooks,
installer against an isolated config directory, and the pack's own structure. The structure
suite lints every markdown file in the pack against the standard it ships, replays
every commit in this repo's history through the commit linter, and validates every
commit example the documentation prints, so the pack cannot violate its own rules.

## Layout

```
rules/always-on.md      merged into ~/.claude/CLAUDE.md, applies to every session
skills/taurus/SKILL.md  the one model-invoked skill, a router plus the core rules
skills/taurus/references/  the depth, read on demand, invisible to the picker
agents/<name>.md        specialist subagents
commands/<name>.md      slash commands
hooks/                  guards, linters, shell scanner, gate report writer
githooks/               optional commit-msg, pre-commit, and pre-push enforcement
tests/                  Python, Bash, and Bun regression suites
install.sh              installer, updater, uninstaller
compat/omp/             native project installer, agents, skills, and extension
rules/omp-delta.md      OMP project paths, delegation, and tool-boundary contract
```
