# Codex adapter

Codex shares the canonical skill and reviewer contracts but uses different
invocation and agent formats. This directory holds only that translation layer.

| Path | Purpose |
|---|---|
| `agents/*.toml` | read-only reviewer stubs that point at `agents/<name>.md` |
| `skills/taurus-*` | one skill per workflow command, invoked as `$taurus-verify` and so on |
| `rules-delta.md` | Codex paths, invocation names, and hook trust boundary |

The canonical workflow text remains in `commands/` and the canonical reviewer
contract remains in `agents/`. The stubs avoid copying either one.

## Install

```bash
./install.sh --target codex
```

## What it touches

| Target | Change |
|---|---|
| `~/.codex/taurus` | symlink to this repository (`CODEX_HOME` overrides the directory) |
| `~/.agents/skills/taurus` | symlink to the canonical skill |
| `~/.agents/skills/taurus-*` | one command skill per workflow |
| `~/.codex/agents/*.toml` | symlink per reviewer stub |
| `~/.codex/AGENTS.md` | `rules/always-on.md`, then `compat/codex/rules-delta.md` |
| `~/.codex/hooks.json` | one `PreToolUse` hook for `Bash` and `shell` |
| global gitignore | the same agent-config entries as the Claude target |

The installer does not write `~/.codex/config.toml` and does not enable commit
attribution. The Codex guard profile skips the attribution check because Codex
does not add those trailers, and it refuses to create branches with a `codex/`
prefix. A non-empty `AGENTS.override.md` hides the global `AGENTS.md`, so the
installer warns and leaves the override in place.

## Windows hook

Codex runs hooks with cmd.exe on Windows, so the handler also stores a
`commandWindows` value. That command uses Windows PowerShell `-EncodedCommand` to
pass installed paths without cmd.exe quoting, including spaces and Unicode. It
forwards the JSON payload as UTF-8 and preserves the guard's exit code.

## Update and remove

```bash
git -C ~/src/taurus-skill pull
./install.sh --target codex --uninstall
```

Reinstall with `--target codex` after a hook change, then review and trust the new
definition in `/hooks`. The hook does nothing until it is trusted.
