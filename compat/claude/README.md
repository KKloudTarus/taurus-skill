# Claude Code adapter

Claude Code is the root-native target. The canonical `skills/`, `agents/`,
`commands/`, and `rules/` directories already use its formats, so this adapter has
no copied assets. The installer links them into the Claude configuration directory
and wires the shared guard.

## Install

```bash
./install.sh                 # default target
./install.sh --target claude # explicit
```

## What it touches

| Target | Change |
|---|---|
| `~/.claude/taurus` | symlink to this repository |
| `~/.claude/skills/taurus` | symlink to the canonical skill |
| `~/.claude/agents/*.md` | symlink per reviewer |
| `~/.claude/commands/*.md` | symlink per workflow command |
| `~/.claude/settings.json` | one `PreToolUse` Bash hook for `guard-git.py` |
| `~/.claude/CLAUDE.md` | managed block containing `rules/always-on.md` |
| global gitignore | agent-config paths such as `.claude/` and `CLAUDE.md` |

Existing files are not overwritten. Reinstalling is idempotent, and uninstalling
removes only links and managed blocks that this installer created.

## Enforcement

The `PreToolUse` hook runs `guard-git.py` for every Bash call. The guard blocks
AI attribution, invalid commit messages, staged agent configuration, and broad
`git add` commands that would sweep it in. Claude Code is the target that emits
those attribution trailers, so its hook keeps the full check.

Git-side hooks in `githooks/` are optional and machine-wide. Enable them with
`./install.sh --githooks` only when the `core.hooksPath` tradeoff is acceptable.

## Update and remove

```bash
git -C ~/src/taurus-skill pull
./install.sh --uninstall --target claude
```

The installed entries are symlinks, so `git pull` updates the policy without a
reinstall.
