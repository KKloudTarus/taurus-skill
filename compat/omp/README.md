# OMP adapter

OMP installs Taurus into one explicitly selected project. See the [OMP guide](../../docs/omp.md)
for install, upgrade, and removal commands.

| Path | Purpose |
|---|---|
| `install.py` | Copy resources and track their checksums for upgrade and removal |
| `skills/` and `commands/` | Native workflow skills and slash commands |
| `agents/` | Read-only reviewer adapters |
| `taurus.ts` | Native Bash tool hook for the shared Git guard |
| `rules-delta.md` | Rules for project paths, tool use, and delegation |

The installer combines the shared rules and OMP delta in `.omp/RULES.md`. Its
copied resources preserve the installed path `.omp/taurus/rules/omp-delta.md` so
the native skills can load the contract from the project.
