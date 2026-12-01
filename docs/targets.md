# Harness targets

The repository has one canonical delivery standard and one thin adapter per
harness. Canonical content lives at the root; an adapter owns only the paths,
invocation syntax, agent format, and enforcement wiring that its client needs.

| Harness | Install scope | Commands | Reviewers | Enforcement | Guide |
|---|---|---|---|---|---|
| Claude Code | global | `/deliver`, `/verify`, `/panel`, `/taurus-ship`, `/style` | Markdown subagents | `PreToolUse` Bash hook | [claude.md](claude.md) |
| Codex | global | `$taurus-deliver`, `$taurus-verify`, `$taurus-panel`, `$taurus-ship`, `$taurus-style` | read-only TOML stubs | `hooks.json` `PreToolUse` hook | [codex.md](codex.md) |
| OpenCode | global | `/deliver`, `/verify`, `/panel`, `/taurus-ship`, `/style` | read-only OpenCode subagents | `execute.before` plugin hook | [opencode.md](opencode.md) |
| OMP | project | Native workflow commands and `/skill:taurus-*` | read-only Markdown stubs | native `tool_call` extension | [omp.md](omp.md) |

`./install.sh --target all` installs every global target, currently Claude Code,
Codex, and OpenCode. A target that is scoped to one project installs through its
own command and is not part of `all`.

Codex and OpenCode do not emit AI attribution trailers, so their guard profiles
skip the attribution check. Claude keeps it because Claude Code does emit them.

## Canonical content

| Path | Owns |
|---|---|
| `skills/taurus/` | the one model-invoked skill and its on-demand references |
| `agents/` | the ten reviewer contracts |
| `commands/` | the workflow prompts behind the slash commands |
| `rules/always-on.md` | the small policy layer loaded in every session |
| `hooks/` | guard, linters, shell scanner, and gate report |
| `githooks/` | optional machine-wide Git enforcement |

## Adapter content

Each `compat/<harness>/` directory has a `README.md` that states its install
scope, paths, and enforcement boundary. It also has a `rules-delta.md` when the
shared policy needs client-specific paths or invocation names. The installer
reads these files directly; it does not keep a second copy of the policy.

The adapter rule is simple: put translation in `compat/<harness>/` and keep the
engineering policy in the canonical directories. When a shared file gains a
client-specific path, record the mapping in that adapter's `rules-delta.md`
instead of branching the shared text.

## Adding a harness

1. Create `compat/<harness>/` with a `README.md`, a `rules-delta.md`, and the
   agent, command, or skill files that client requires.
2. Add the install and uninstall branch to `install.sh`, plus the entries it
   links, copies, or merges.
3. Extend the structural tests so the adapter is checked against the canonical
   agents and commands.
4. Add the target row to this table and a guide under `docs/`.
