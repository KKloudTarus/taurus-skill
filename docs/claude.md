# Claude Code

Claude Code is the root-native target. The canonical `skills/`, `agents/`,
`commands/`, and `rules/` files are in its format, and the installer links them
into `~/.claude`.

## Install

```bash
git clone https://github.com/KKloudTarus/taurus-skill.git ~/src/taurus-skill
cd ~/src/taurus-skill
./install.sh
```

Start a new Claude Code session afterwards. `CLAUDE_CONFIG_DIR` overrides the
Claude configuration directory, which the test suite uses to isolate an install.

## What it touches

| Target | Change |
|---|---|
| `~/.claude/taurus` | symlink to this repository |
| `~/.claude/skills/taurus` | symlink to the canonical skill |
| `~/.claude/agents/*.md` | symlink per reviewer |
| `~/.claude/commands/*.md` | symlink per workflow command |
| `~/.claude/settings.json` | one `PreToolUse` Bash hook, preserving existing hooks |
| `~/.claude/CLAUDE.md` | managed block containing `rules/always-on.md` |

The installer replaces only the block between the `taurus:begin` and `taurus:end`
markers. It skips an existing path that is not a symlink and prunes stale links
that no longer resolve after a rename.

## Use

| Command | Does |
|---|---|
| `/deliver <task>` | Risk-tiered delivery from inspection through verification evidence |
| `/verify [scope]` | Tier-aware checks, reviewers, and a worktree-bound JSON report |
| `/panel <question>` | Two or three independent agents on a decision, then an unbiased synthesis |
| `/taurus-ship [subject]` | Pre-commit audit, atomic commits, PR body |
| `/style [files]` | Review prose for natural voice and inspect linter signals |

The `taurus` skill is the only picker entry. It routes to the reference files
under `skills/taurus/references/` when the task needs them.

## Enforcement

The `PreToolUse` hook runs `hooks/guard-git.py` for Bash calls. Claude Code emits
AI attribution trailers, so this target keeps the full attribution check along
with commit grammar and agent-config path rules.

Git-side enforcement in `githooks/` is optional because `core.hooksPath` affects
every repository on the machine. Enable it with `./install.sh --githooks` only
when that tradeoff is intentional.

## Update and remove

```bash
git -C ~/src/taurus-skill pull
./install.sh --uninstall --target claude
```

Symlinks make `git pull` sufficient for policy updates. Run the installer again
after changing hook wiring.
