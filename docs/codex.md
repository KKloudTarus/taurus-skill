# Codex

Codex installs globally and shares the canonical skill and reviewer contracts.
`compat/codex/` translates commands into skills, writes read-only TOML reviewer
stubs, and records the Codex path and invocation delta.

## Install

```bash
git clone https://github.com/KKloudTarus/taurus-skill.git ~/src/taurus-skill
cd ~/src/taurus-skill
./install.sh --target codex
```

Start a new Codex session afterwards. `CODEX_HOME` overrides the Codex directory.

## What it touches

| Target | Change |
|---|---|
| `~/.codex/taurus` | symlink to this repository |
| `~/.agents/skills/taurus` | symlink to the canonical skill |
| `~/.agents/skills/taurus-*` | one command skill per workflow |
| `~/.codex/agents/*.toml` | symlink per reviewer stub |
| `~/.codex/AGENTS.md` | `rules/always-on.md` and `compat/codex/rules-delta.md` |
| `~/.codex/hooks.json` | one `PreToolUse` hook for `Bash` and `shell` |

The installer does not write `~/.codex/config.toml` and does not enable commit
attribution. A non-empty `~/.codex/AGENTS.override.md` hides the global
`AGENTS.md`; the installer warns and leaves the override untouched.

## Use

Codex has no custom slash commands. Invoke the workflow skills directly:

```text
$taurus-deliver implement the requested feature
$taurus-verify branch
$taurus-panel compare these designs
$taurus-ship prepare the authorized PR
$taurus-style README.md
```

Reviewers are the named subagents under `~/.codex/agents/`. They are read-only,
and their TOML stubs point back at the canonical `agents/<name>.md` contracts.

## Hook trust and Windows

The `PreToolUse` hook does nothing until you review and trust it in `/hooks`.
On Windows, Codex runs hooks with cmd.exe, so the handler stores a
`commandWindows` command as well. That command uses Windows PowerShell
`-EncodedCommand` to avoid cmd.exe quoting for installed paths, forwards the JSON
payload as UTF-8, and preserves the guard's exit code.

The guard blocks invalid commit messages, agent-config paths, and branches with a
`codex/` prefix. The Codex profile skips the AI attribution check because Codex
does not add those trailers. Git hooks installed with `--githooks` remain the
control of record and are client-agnostic, so they keep the attribution rule for
any client that commits.

## Update and remove

```bash
git -C ~/src/taurus-skill pull
./install.sh --target codex --uninstall
```

Reinstall with `--target codex` after a hook change, then review and trust the new
definition in `/hooks`.
