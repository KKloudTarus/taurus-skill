#!/usr/bin/env bash
# Run every test in the pack and report all failing suites.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

FAILED=()
run_suite() {
  local label="$1"
  printf '\n=== %s ===\n' "$label"
  shift
  if ! "$@"; then FAILED+=("$label"); fi
}

run_suite "prose linter"   python3 tests/test_lint_prose.py
run_suite "commit linter"  python3 tests/test_lint_commit.py
run_suite "gate report"    python3 tests/test_gate_report.py
run_suite "git guard"      python3 tests/test_guard_git.py
run_suite "git hooks"      python3 tests/test_git_hooks.py
run_suite "installer"      bash    tests/test_install.sh
run_suite "windows hook"   python3 tests/test_windows_hook.py
if command -v node >/dev/null 2>&1 && node -e 'process.exit(Number(process.versions.node.split(".")[0]) >= 22 ? 0 : 1)'; then
  run_suite "opencode plugin" node --test tests/test_opencode_plugin.mjs
elif command -v bun >/dev/null 2>&1; then
  run_suite "opencode plugin" bun test ./tests/test_opencode_plugin.mjs
else
  printf '\n=== opencode plugin ===\nskipped: Node.js 22 or later and Bun were not found\n'
fi
run_suite "OMP installer"  python3 tests/test_omp_install.py
run_suite "OMP extension"  bun test ./tests/test_omp_extension.ts
run_suite "repo integrity" python3 tests/test_repo_integrity.py

printf '\n'
if [ ${#FAILED[@]} -eq 0 ]; then
  echo "all suites passed"
  exit 0
fi
printf 'failed suites: %s\n' "${FAILED[*]}"
exit 1
