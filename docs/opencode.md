# OpenCode

OpenCode installs globally and uses native skills, agents, commands, and
plugins. `compat/opencode/` translates the canonical Taurus content into those
formats.

## Install

```bash
git clone https://github.com/KKloudTarus/taurus-skill.git ~/src/taurus-skill
cd ~/src/taurus-skill
./install.sh --target opencode
```

Restart OpenCode afterwards. OpenCode 1.18.29 or later is supported; the plugin
exports both the V1 and V2 entrypoints. `XDG_CONFIG_HOME` overrides the
configuration root; the default is `~/.config/opencode`.

## What it touches

| Target | Change |
|---|---|
| `~/.config/opencode/taurus` | symlink to this repository |
| `~/.config/opencode/skills/taurus` | symlink to the canonical skill |
| `~/.config/opencode/agents/*.md` | symlink per reviewer adapter |
| `~/.config/opencode/commands/*.md` | symlink per workflow command |
| `~/.config/opencode/plugins/taurus.ts` | symlink to the guard plugin |
| `~/.config/opencode/AGENTS.md` | `rules/always-on.md` and the OpenCode delta |

The installer does not write `opencode.json` and does not override model or agent
settings. It replaces only the block between the `taurus:begin` and `taurus:end`
markers in `AGENTS.md`.
The managed block records the resolved pack root for commands and reviewers,
including when `XDG_CONFIG_HOME` selects a custom directory.

## Use

| Command | Does |
|---|---|
| `/deliver <task>` | Risk-tiered delivery from inspection through verification evidence |
| `/verify [scope]` | Tier-aware checks, reviewers, and a worktree-bound JSON report |
| `/panel <question>` | Two or three independent agents on a decision, then an unbiased synthesis |
| `/taurus-ship [subject]` | Pre-commit audit, atomic commits, PR body |
| `/style [files]` | Review prose for natural voice and inspect linter signals |

The native `skill` tool lists `taurus`. The command files are native OpenCode
commands, so `$ARGUMENTS` is expanded before the prompt is submitted.

## Reviewers

The ten reviewer adapters use `mode: subagent`. They deny `edit`, `shell`, and
`subagent`, so a reviewer can read files and search the tree but cannot change
code, run checks, or delegate. The orchestrator runs verification and gives the
reviewer its output.

## Enforcement

The `taurus.guard` plugin hooks `execute.before` for `shell` and `bash` calls and
runs `hooks/guard-git.py --profile opencode`. It blocks invalid commit messages,
agent-config paths, and broad staging. The diagnostic from the guard is returned
so the caller can fix the command.

The OpenCode profile skips the attribution check because OpenCode does not emit
AI attribution. The Claude target keeps that check for the client that does emit
it. The plugin is not an OS sandbox: external terminals and tools outside the
OpenCode tool hook are not intercepted.

`--target opencode --githooks` is rejected. Global Git hooks are a machine-wide
layer installed through the Claude or Codex target, not an OpenCode feature.

## Update and remove

```bash
git -C ~/src/taurus-skill pull
./install.sh --target opencode --uninstall
```

Symlinks make `git pull` sufficient for policy updates. Restart OpenCode after a
plugin or instruction change.
