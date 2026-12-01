# OMP

Select an existing project directory for OMP. `--target all` installs the global
Claude Code, Codex, and OpenCode adapters.

## Install

```bash
./install.sh --target omp --project /path/to/project --dry-run
./install.sh --target omp --project /path/to/project
```

The direct installer runs in PowerShell with Python and ordinary file permissions.

```powershell
python compat/omp/install.py --project "C:\work\my project" --dry-run
python compat/omp/install.py --project "C:\work\my project"
```

Start OMP from the selected project root so it loads the project extension.
Use a client with project extensions, native skills, task agents, and
`.omp/RULES.md` support. The guard needs Git on PATH and uses `python` on Windows
or `python3` elsewhere. Set `TAURUS_PYTHON` to select an interpreter.

| Project path | Installed content |
|---|---|
| `.omp/skills/taurus` | Shared router and references |
| `.omp/skills/taurus-*` | Five workflow skill adapters |
| `.omp/commands/*.md` | `/deliver`, `/verify`, `/panel`, `/taurus-ship`, and `/style` |
| `.omp/agents/*.md` | Ten read-only reviewers using `@default` and auto effort |
| `.omp/extensions/taurus.ts` | Native `bash` tool hook for the Git guard |
| `.omp/taurus` | Shared reviewer contracts, workflows, rules, and Python hooks |
| `.omp/RULES.md` | Managed block alongside existing project instructions |
| `.omp/taurus-install.json` | Ownership checksums for updates and removal |

The installer preserves existing model mappings, credentials, OMP settings,
and Git configuration. Existing project agents and instructions stay in place.

## Use

Open `/skill:taurus` to load the router. If an OMP built-in reserves a workflow
alias, invoke the corresponding `/skill:taurus-*` entry.

```text
/skill:taurus-deliver implement the requested feature
/skill:taurus-verify branch
/skill:taurus-panel compare these designs
/skill:taurus-ship prepare the authorized PR
/skill:taurus-style README.md
```

The [OMP rules delta](../compat/omp/rules-delta.md) defines the tool and path
mappings. The orchestrator coordinates, executors implement and run checks, and
reviewers inspect evidence using `read`, `grep`, and `glob`. A user-defined
`pr-gate` runs when explicitly requested.

The project extension checks the native `bash` tool before execution. It
returns the Git guard's diagnostic for a blocked call. Eval subprocesses and
external terminals are outside this hook's scope. Keep project extensions
enabled for enforcement. The installer rejects `--githooks` for OMP.

## Update and remove

Rerun the installer in every selected project after updating the source clone.
It upgrades unchanged owned copies, including replacing the old `/ship` alias
with `/taurus-ship`. Conflicting user files and edited managed assets are
reported before any writes.

Use one of these commands to remove unchanged owned assets and the managed
rules block. Locally edited assets stay in place.

```bash
./install.sh --target omp --project /path/to/project --uninstall
```

```powershell
python compat/omp/install.py --project "C:\work\my project" --uninstall
```
