# OpenCode adapter

OpenCode uses native skills, agents, commands, and plugins. This adapter
translates the canonical Taurus content into those formats and keeps the shared
engineering policy at the repository root.

| Path | Purpose |
|---|---|
| `agents/*.md` | read-only reviewer adapters with `mode: subagent` and denied `edit`, `shell`, and `subagent` actions |
| `commands/*.md` | native `/deliver`, `/verify`, `/panel`, `/taurus-ship`, and `/style` commands |
| `plugins/taurus.ts` | `execute.before` hook that runs `guard-git.py --profile opencode` |
| `rules-delta.md` | OpenCode paths, tool names, delegation, and enforcement boundary |

The canonical reviewer bodies remain in `agents/`, and the canonical workflow
prompts remain in `commands/`. The adapters point at those files so policy has
one source.

## Install

```bash
./install.sh --target opencode
```

OpenCode 1.18.29 or later is supported. The plugin exports both the V1 object
entrypoint and the V2 setup entrypoint, and each agent file carries both the V1
`permission` map and the V2 `permissions` list. The installer uses
`XDG_CONFIG_HOME` when set and otherwise writes under `~/.config/opencode`.

## What it touches

| Target | Change |
|---|---|
| `~/.config/opencode/taurus` | symlink to this repository |
| `~/.config/opencode/skills/taurus` | symlink to the canonical skill |
| `~/.config/opencode/agents/*.md` | symlink per reviewer adapter |
| `~/.config/opencode/commands/*.md` | symlink per workflow command |
| `~/.config/opencode/plugins/taurus.ts` | symlink to the guard plugin |
| `~/.config/opencode/AGENTS.md` | `rules/always-on.md`, then `compat/opencode/rules-delta.md` |

The installer does not write `opencode.json` or override model and agent
settings. Existing `AGENTS.md` content outside the managed markers is preserved.

## Enforcement

The plugin runs `guard-git.py --profile opencode` before a shell call. The
OpenCode profile skips the AI attribution check because OpenCode does not emit
attribution trailers. Commit grammar and agent-config path rules still apply.

`./install.sh --target opencode --githooks` is rejected. The global Git hooks
are a machine-wide layer, not an OpenCode feature, and enabling them would keep
the attribution rule that OpenCode does not need.

## Update and remove

```bash
git -C ~/src/taurus-skill pull
./install.sh --target opencode --uninstall
```

Symlinks make `git pull` sufficient for policy updates. Restart OpenCode after a
plugin or instruction change.
