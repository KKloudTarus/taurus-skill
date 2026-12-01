# OpenCode project session

Apply these runtime adaptations when Taurus runs in OpenCode. The shared
engineering criteria and verdict schemas remain authoritative; this section
replaces client-specific paths, invocation syntax, tool names, and execution
assumptions.

## Paths and invocation

- The pack root is `~/.config/opencode/taurus`. The skill root is
  `~/.config/opencode/skills/taurus`. A shared document that says
  `~/.claude/taurus` means the pack root, and one that says `~/.claude/skills`
  means the skill root.
- Load the router with the native `skill` tool using the bare ID `taurus`. The
  workflow commands are `/deliver`, `/verify`, `/panel`, `/taurus-ship`, and
  `/style`. The command body supplies `$ARGUMENTS` to the canonical workflow.
- OpenCode discovers `~/.config/opencode/skills` before the compatibility paths
  `~/.claude/skills` and `~/.agents/skills`, so the explicit Taurus install wins
  if another client also installed the same skill ID.
- Installation is global. It does not write `opencode.json`, override model
  choices, or replace user agents. Restart OpenCode after the installer changes
  the plugin or instruction files.

## Tools and delegation

- Run shell commands with the native `shell` tool. Search with `grep` and `glob`,
  read with `read`, and launch a reviewer with the `subagent` tool. OpenCode V2
  has no todo tool by default; track multi-step work in a plan file when the
  `experimental.todo` setting is off.
- The orchestrator coordinates: inspect scope, select the tier, delegate
  implementation, schedule verification, and reconcile evidence. A reviewer
  inspects evidence; it does not edit code or run checks.
- Taurus reviewer adapters deny `edit`, `shell`, and `subagent`. Request a check
  from the orchestrator instead of trying to run it inside a review. Missing
  required runtime evidence means `fail` with explicit unknowns, not a
  fabricated pass.
- Preserve each reviewer's `VERDICT` contract. Load only the references the task
  needs.

## Enforcement

- The `taurus.guard` plugin hooks `execute.before` for `shell` and `bash` calls
  and runs `hooks/guard-git.py --profile opencode`. It blocks invalid commit
  messages, agent-config paths, and broad staging, and returns the guard's
  bounded diagnostic so the caller can correct the command.
- The OpenCode profile does not run the attribution check. OpenCode does not add
  AI attribution trailers, so the check would only create false blocks.
- The plugin is not an OS sandbox. External terminals, editor tasks, and tools
  that do not pass through the OpenCode tool hook are outside its boundary.
  Machine-wide Git hooks installed through the Claude or Codex target remain
  client-agnostic if the user opted into them.
- Use native OpenCode tools rather than another client's tool names. Do not add
  AI attribution, commit local agent state, or infer authorization for
  publishing, merging, deployment, or other external actions.
