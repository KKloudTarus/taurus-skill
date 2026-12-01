#!/usr/bin/env bash
# Tests for install.sh against an isolated CLAUDE_CONFIG_DIR. Run: bash tests/test_install.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0
FAIL=0

setup() {
  WORK="$(mktemp -d)"
  export CLAUDE_CONFIG_DIR="$WORK/.claude"
  export HOME_ORIG="$HOME"
}
teardown() { rm -rf "$WORK"; export HOME="$HOME_ORIG"; }

check() {
  local label="$1"; shift
  if "$@"; then PASS=$((PASS+1)); printf 'ok   %s\n' "$label"
  else FAIL=$((FAIL+1)); printf 'FAIL %s\n' "$label"; fi
}
check_not() {
  local label="$1"; shift
  if "$@"; then FAIL=$((FAIL+1)); printf 'FAIL %s\n' "$label"
  else PASS=$((PASS+1)); printf 'ok   %s\n' "$label"; fi
}
contains() { grep -qF "$2" "$1"; }

# --- install creates the expected tree --------------------------------------
setup
bash "$REPO/install.sh" --no-gitignore --no-githooks >/dev/null 2>&1
check "taurus root is a symlink to the repo"        test "$(readlink "$CLAUDE_CONFIG_DIR/taurus")" = "$REPO"
check "the single skill is linked"                   test -L "$CLAUDE_CONFIG_DIR/skills/taurus"
check "every skill is linked"                       test "$(find "$CLAUDE_CONFIG_DIR/skills" -maxdepth 1 -type l | wc -l)" -eq "$(find "$REPO/skills" -maxdepth 1 -mindepth 1 -type d | wc -l)"
check "agents are linked"                           test -L "$CLAUDE_CONFIG_DIR/agents/qa-verifier.md"
check "commands are linked"                         test -L "$CLAUDE_CONFIG_DIR/commands/deliver.md"
check "skill link resolves to a SKILL.md"           test -f "$CLAUDE_CONFIG_DIR/skills/taurus/SKILL.md"
check "references reachable through the link"       test -f "$CLAUDE_CONFIG_DIR/skills/taurus/references/writing-voice.md"
check "settings.json is valid json"                 python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$CLAUDE_CONFIG_DIR/settings.json"
check "guard hook is wired"                         contains "$CLAUDE_CONFIG_DIR/settings.json" "guard-git.py"
check "hook matcher is Bash"                        python3 -c "
import json,sys
s=json.load(open(sys.argv[1]))
pre=s['hooks']['PreToolUse']
assert any(e['matcher']=='Bash' and any('guard-git.py' in h['command'] for h in e['hooks']) for e in pre)
" "$CLAUDE_CONFIG_DIR/settings.json"
check "rules block written to CLAUDE.md"            contains "$CLAUDE_CONFIG_DIR/CLAUDE.md" "Taurus Delivery Standard"
check "rules block has begin marker"                contains "$CLAUDE_CONFIG_DIR/CLAUDE.md" "taurus:begin"
check "rules block has end marker"                  contains "$CLAUDE_CONFIG_DIR/CLAUDE.md" "taurus:end"

# --- install is idempotent ---------------------------------------------------
before_settings="$(cat "$CLAUDE_CONFIG_DIR/settings.json")"
before_memory="$(cat "$CLAUDE_CONFIG_DIR/CLAUDE.md")"
bash "$REPO/install.sh" --no-gitignore --no-githooks >/dev/null 2>&1
bash "$REPO/install.sh" --no-gitignore --no-githooks >/dev/null 2>&1
check "settings unchanged after reinstall"          test "$before_settings" = "$(cat "$CLAUDE_CONFIG_DIR/settings.json")"
check "CLAUDE.md unchanged after reinstall"         test "$before_memory" = "$(cat "$CLAUDE_CONFIG_DIR/CLAUDE.md")"
check "hook wired exactly once"                     test "$(grep -o 'guard-git.py' "$CLAUDE_CONFIG_DIR/settings.json" | wc -l)" -eq 1

# --- uninstall removes what install added ------------------------------------
bash "$REPO/install.sh" --uninstall >/dev/null 2>&1
check_not "skill links removed"                     test -L "$CLAUDE_CONFIG_DIR/skills/taurus"
check_not "agent links removed"                     test -L "$CLAUDE_CONFIG_DIR/agents/qa-verifier.md"
check_not "command links removed"                   test -L "$CLAUDE_CONFIG_DIR/commands/deliver.md"
check_not "taurus root removed"                     test -L "$CLAUDE_CONFIG_DIR/taurus"
check_not "hook unwired"                            contains "$CLAUDE_CONFIG_DIR/settings.json" "guard-git.py"
check_not "rules block removed"                     contains "$CLAUDE_CONFIG_DIR/CLAUDE.md" "taurus:begin"
check "settings still valid json after uninstall"   python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$CLAUDE_CONFIG_DIR/settings.json"
teardown

# --- existing user config is preserved ---------------------------------------
setup
mkdir -p "$CLAUDE_CONFIG_DIR"
cat > "$CLAUDE_CONFIG_DIR/settings.json" <<'JSON'
{
  "theme": "dark",
  "hooks": {
    "PreToolUse": [
      {"matcher": "Bash", "hooks": [{"type": "command", "command": "/usr/local/bin/other-hook"}]}
    ],
    "Stop": [{"matcher": "*", "hooks": [{"type": "command", "command": "notify"}]}]
  }
}
JSON
printf '# My notes\n\nKeep this line.\n' > "$CLAUDE_CONFIG_DIR/CLAUDE.md"
bash "$REPO/install.sh" --no-gitignore --no-githooks >/dev/null 2>&1
check "existing setting preserved"                  python3 -c "
import json,sys; assert json.load(open(sys.argv[1]))['theme']=='dark'" "$CLAUDE_CONFIG_DIR/settings.json"
check "existing Bash hook preserved"                contains "$CLAUDE_CONFIG_DIR/settings.json" "other-hook"
check "existing Stop hook preserved"                contains "$CLAUDE_CONFIG_DIR/settings.json" "notify"
check "guard added to the same Bash matcher"        python3 -c "
import json,sys
pre=json.load(open(sys.argv[1]))['hooks']['PreToolUse']
bash=[e for e in pre if e['matcher']=='Bash']
assert len(bash)==1, bash
assert len(bash[0]['hooks'])==2, bash
" "$CLAUDE_CONFIG_DIR/settings.json"
check "existing CLAUDE.md content preserved"        contains "$CLAUDE_CONFIG_DIR/CLAUDE.md" "Keep this line."
bash "$REPO/install.sh" --uninstall >/dev/null 2>&1
check "other hook survives uninstall"               contains "$CLAUDE_CONFIG_DIR/settings.json" "other-hook"
check "user notes survive uninstall"                contains "$CLAUDE_CONFIG_DIR/CLAUDE.md" "Keep this line."
teardown

# --- stale links from a renamed or consolidated source ----------------------
setup
bash "$REPO/install.sh" --no-gitignore --no-githooks >/dev/null 2>&1
ln -sfn "$REPO/skills/removed-skill" "$CLAUDE_CONFIG_DIR/skills/removed-skill"
ln -sfn "$REPO/agents/removed-agent.md" "$CLAUDE_CONFIG_DIR/agents/removed-agent.md"
ln -sfn "/somewhere/else/keep-me" "$CLAUDE_CONFIG_DIR/skills/keep-me"
check "stale link exists before reinstall"          test -L "$CLAUDE_CONFIG_DIR/skills/removed-skill"
bash "$REPO/install.sh" --no-gitignore --no-githooks >/dev/null 2>&1
check_not "stale skill link pruned"                 test -L "$CLAUDE_CONFIG_DIR/skills/removed-skill"
check_not "stale agent link pruned"                 test -L "$CLAUDE_CONFIG_DIR/agents/removed-agent.md"
check "foreign broken link left alone"              test -L "$CLAUDE_CONFIG_DIR/skills/keep-me"
check "live links survive the prune"                test -f "$CLAUDE_CONFIG_DIR/skills/taurus/SKILL.md"
teardown

# --- safety --------------------------------------------------------------
setup
mkdir -p "$CLAUDE_CONFIG_DIR/skills/taurus"
echo "mine" > "$CLAUDE_CONFIG_DIR/skills/taurus/SKILL.md"
bash "$REPO/install.sh" --no-gitignore --no-githooks >/dev/null 2>&1
check "real directory is not clobbered"             contains "$CLAUDE_CONFIG_DIR/skills/taurus/SKILL.md" "mine"
teardown

setup
out="$(bash "$REPO/install.sh" --dry-run --no-gitignore --no-githooks 2>&1)"
check_not "dry run creates nothing"                 test -d "$CLAUDE_CONFIG_DIR"
check "dry run reports actions"                     grep -q "would:" <<<"$out"
check "dry run reports no changes"                  grep -q "Dry run complete. No changes were made." <<<"$out"
check_not "dry run does not claim installation"     grep -q "^Installed\." <<<"$out"
teardown

setup
fake="$(mktemp -d)"
cp "$REPO/install.sh" "$fake/"
out="$(cd "$fake" && bash "$fake/install.sh" --no-gitignore --no-githooks 2>&1)"; rc=$?
check "refuses to install from a non-source dir"    test "$rc" -ne 0
check "refusal explains why"                        grep -q "not the taurus-skill repo" <<<"$out"
rm -rf "$fake"
teardown

# --- global Git hooks are opt-in and legacy installs migrate safely ---------
setup
mkdir -p "$WORK/home"
HOME="$WORK/home" bash "$REPO/install.sh" --no-gitignore >/dev/null 2>&1
check_not "default install leaves core.hooksPath unset" \
  env HOME="$WORK/home" git config --global --get core.hooksPath
HOME="$WORK/home" bash "$REPO/install.sh" --githooks --no-gitignore >/dev/null 2>&1
check "githooks flag sets the managed path" test \
  "$(HOME="$WORK/home" git config --global --get core.hooksPath)" = "$CLAUDE_CONFIG_DIR/taurus/githooks"
HOME="$WORK/home" bash "$REPO/install.sh" --no-gitignore >/dev/null 2>&1
check_not "default reinstall removes the legacy managed path" \
  env HOME="$WORK/home" git config --global --get core.hooksPath
teardown

# --- Codex target -----------------------------------------------------------
codex_setup() {
  setup
  mkdir -p "$WORK/home"
  export HOME="$WORK/home"
  export CODEX_HOME="$WORK/codex"
}
codex_teardown() {
  unset CODEX_HOME
  teardown
}

codex_setup
bash "$REPO/install.sh" --target codex --no-gitignore --no-githooks >/dev/null 2>&1
check "codex root is a symlink to the repo"          test "$(readlink "$CODEX_HOME/taurus")" = "$REPO"
check "codex skill is linked"                        test -L "$HOME/.agents/skills/taurus"
check "codex command skill is linked"                test -f "$HOME/.agents/skills/taurus-verify/SKILL.md"
check "codex agent stub is linked"                   test -L "$CODEX_HOME/agents/qa-verifier.toml"
check "codex agents.md has the shared rules"         contains "$CODEX_HOME/AGENTS.md" "Taurus Delivery Standard"
check "codex agents.md has the codex delta"          contains "$CODEX_HOME/AGENTS.md" "Codex session"
check "codex markers are a single block"             test "$(grep -c 'taurus:begin' "$CODEX_HOME/AGENTS.md")" -eq 1
check "codex hook is wired"                          contains "$CODEX_HOME/hooks.json" "guard-git.py"
check "codex hook uses the codex profile"            grep -qF -e "--profile codex" "$CODEX_HOME/hooks.json"
check "codex hook matcher covers shell"              contains "$CODEX_HOME/hooks.json" "^(Bash|shell)$"
if command -v cygpath >/dev/null 2>&1; then
  check "codex hook has a windows command"             python3 -c "
import base64, json, sys
doc = json.load(open(sys.argv[1], encoding='utf-8'))
found = []
for entry in doc['hooks']['PreToolUse']:
    for hook in entry['hooks']:
        if 'guard-git.py' in hook.get('command', ''):
            found.append(hook.get('commandWindows', ''))
assert len(found) == 1 and found[0], found
assert found[0].startswith(r'%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe ')
script = base64.b64decode(found[0].rsplit(' ', 1)[1], validate=True).decode('utf-16-le')
assert 'guard-git.py' in script
assert \"--profile 'codex'\" in script
assert 'exit \$LASTEXITCODE' in script
" "$CODEX_HOME/hooks.json"
else
  check_not "unix hook omits commandWindows"           contains "$CODEX_HOME/hooks.json" "commandWindows"
fi
check_not "codex install does not write config.toml" test -e "$CODEX_HOME/config.toml"
check_not "codex install does not write claude.md"   test -e "$CLAUDE_CONFIG_DIR/CLAUDE.md"
check_not "codex install does not write settings"    test -e "$CLAUDE_CONFIG_DIR/settings.json"
cp "$CODEX_HOME/AGENTS.md" "$WORK/agents.before"
cp "$CODEX_HOME/hooks.json" "$WORK/hooks.before"
bash "$REPO/install.sh" --target codex --no-gitignore --no-githooks >/dev/null 2>&1
check "codex rules stay byte-stable"                 cmp -s "$WORK/agents.before" "$CODEX_HOME/AGENTS.md"
check "codex hooks stay byte-stable"                 cmp -s "$WORK/hooks.before" "$CODEX_HOME/hooks.json"
check "codex guard is not duplicated"                python3 -c "
import json, sys
doc = json.load(open(sys.argv[1], encoding='utf-8'))
n = 0
for entry in doc['hooks']['PreToolUse']:
    for hook in entry.get('hooks', []):
        text = str(hook.get('command', '')) + str(hook.get('commandWindows', ''))
        if 'guard-git.py' in text:
            n += 1
assert n == 1, n
" "$CODEX_HOME/hooks.json"
codex_teardown

codex_setup
mkdir -p "$CODEX_HOME"
printf 'Keep this line.\n' > "$CODEX_HOME/AGENTS.md"
cat > "$CODEX_HOME/hooks.json" <<'EOF'
{
  "existing": true,
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "WebSearch",
        "hooks": [{ "type": "command", "command": "echo keep" }]
      }
    ]
  }
}
EOF
bash "$REPO/install.sh" --target codex --no-gitignore --no-githooks >/dev/null 2>&1
check "codex keeps a user hook"                      contains "$CODEX_HOME/hooks.json" "echo keep"
check "codex keeps a user key"                       contains "$CODEX_HOME/hooks.json" "\"existing\": true"
bash "$REPO/install.sh" --target codex --uninstall --no-gitignore --no-githooks >/dev/null 2>&1
check "codex uninstall keeps the user hook"          contains "$CODEX_HOME/hooks.json" "echo keep"
check_not "codex uninstall removes the guard"        contains "$CODEX_HOME/hooks.json" "guard-git.py"
check "codex user note survives uninstall"           contains "$CODEX_HOME/AGENTS.md" "Keep this line."
check_not "codex marker is gone after uninstall"     contains "$CODEX_HOME/AGENTS.md" "taurus:begin"
check_not "codex uninstall removes the skill link"   test -L "$HOME/.agents/skills/taurus"
codex_teardown

codex_setup
mkdir -p "$CODEX_HOME/agents"
echo "mine" > "$CODEX_HOME/agents/qa-verifier.toml"
bash "$REPO/install.sh" --target codex --no-gitignore --no-githooks >/dev/null 2>&1
check "real codex agent file is not clobbered"       contains "$CODEX_HOME/agents/qa-verifier.toml" "mine"
check "other codex agents still link"                test -L "$CODEX_HOME/agents/security-auditor.toml"
codex_teardown

codex_setup
out="$(bash "$REPO/install.sh" --target codex --dry-run --no-gitignore --no-githooks 2>&1)"
check_not "codex dry run creates nothing"            test -d "$CODEX_HOME"
check_not "codex dry run creates no skills"          test -d "$HOME/.agents"
check "codex dry run reports actions"                grep -q "would:" <<<"$out"
check "codex dry run reports no changes"             grep -q "Dry run complete. No changes were made." <<<"$out"
codex_teardown

codex_setup
mkdir -p "$CODEX_HOME"
printf 'do not use the managed file\n' > "$CODEX_HOME/AGENTS.override.md"
out="$(bash "$REPO/install.sh" --target codex --no-gitignore --no-githooks 2>&1)"
check "override warning is printed"                  grep -q "AGENTS.override.md is non-empty" <<<"$out"
check "override file is untouched"                   contains "$CODEX_HOME/AGENTS.override.md" "do not use the managed file"
check "managed agents.md is still written"           contains "$CODEX_HOME/AGENTS.md" "taurus:begin"
codex_teardown

codex_setup
mkdir -p "$CODEX_HOME"
printf 'model = "keep"\n' > "$CODEX_HOME/config.toml"
bash "$REPO/install.sh" --target codex --no-gitignore --no-githooks >/dev/null 2>&1
check "config.toml is not rewritten"                 contains "$CODEX_HOME/config.toml" 'model = "keep"'
codex_teardown

setup
mkdir -p "$WORK/home"
HOME="$WORK/home" bash "$REPO/install.sh" --no-gitignore --no-githooks >/dev/null 2>&1
check_not "claude install does not create codex home" test -d "$WORK/home/.codex"
check_not "claude install does not create agent skills" test -d "$WORK/home/.agents"
teardown

# Codex git hooks must not retarget a Claude install of the same pack.
setup
mkdir -p "$WORK/home"
export HOME="$WORK/home"
export CODEX_HOME="$WORK/codex"
HOME="$HOME" bash "$REPO/install.sh" --githooks --no-gitignore >/dev/null 2>&1
claude_hooks="$(git config --global --get core.hooksPath)"
bash "$REPO/install.sh" --target codex --githooks --no-gitignore >/dev/null 2>&1
check "codex githooks does not retarget claude"     test "$(git config --global --get core.hooksPath)" = "$claude_hooks"
unset CODEX_HOME
teardown

codex_setup
bash "$REPO/install.sh" --target codex --no-githooks >/dev/null 2>&1
ignore="${XDG_CONFIG_HOME:-$HOME/.config}/git/ignore"
check "codex gitignore lists .codex"                 contains "$ignore" ".codex/"
check "codex gitignore lists AGENTS.md"              grep -qxF "AGENTS.md" "$ignore"
codex_teardown

codex_setup
out="$(bash "$REPO/install.sh" --target codex --dry-run --no-githooks 2>&1)"
ignore="${XDG_CONFIG_HOME:-$HOME/.config}/git/ignore"
check "dry run shows the gitignore config write"     grep -q "would: git config --global core.excludesFile" <<<"$out"
check "dry run names the excludes file"              grep -qx "  would: add agent-config entries to $ignore" <<<"$out"
codex_teardown

codex_setup
mkdir -p "$CODEX_HOME"
printf '{ not json\n' > "$CODEX_HOME/hooks.json"
bash "$REPO/install.sh" --target codex --no-gitignore --no-githooks >"$WORK/bad.out" 2>"$WORK/bad.err"
rc=$?
check "broken hooks.json is refused"                 test "$rc" -ne 0
check "broken hooks.json explains the refusal"       contains "$WORK/bad.err" "refusing to change"
check "broken hooks.json is kept"                    contains "$CODEX_HOME/hooks.json" "not json"
codex_teardown

# Uninstalling one target must not drop the shared core.hooksPath while the
# other install of this pack is still present.
setup
mkdir -p "$WORK/home"
export HOME="$WORK/home"
export CODEX_HOME="$WORK/codex"
bash "$REPO/install.sh" --target all --githooks --no-gitignore >/dev/null 2>&1
before="$(git config --global --get core.hooksPath)"
bash "$REPO/install.sh" --target codex --uninstall --no-gitignore >/dev/null 2>&1
check "codex uninstall keeps the claude hooks path" test "$(git config --global --get core.hooksPath)" = "$before"
bash "$REPO/install.sh" --target codex --no-githooks --no-gitignore >/dev/null 2>&1
bash "$REPO/install.sh" --target claude --uninstall --no-gitignore >/dev/null 2>&1
# git on Windows rewrites the stored path. Compare the mixed form.
norm_path() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi; }
check "claude uninstall retargets hooks to codex"   test "$(norm_path "$(git config --global --get core.hooksPath)")" = "$(norm_path "$CODEX_HOME/taurus/githooks")"
bash "$REPO/install.sh" --target codex --uninstall --no-gitignore >/dev/null 2>&1
if [ -e "$CLAUDE_CONFIG_DIR/taurus" ] && [ ! -L "$CLAUDE_CONFIG_DIR/taurus" ]; then
  PASS=$((PASS+1))
  printf 'ok   %s\n' "last uninstall clears hooks (skipped: root is not a symlink)"
else
  check_not "last uninstall clears hooks"            git config --global --get core.hooksPath
fi
unset CODEX_HOME
teardown

# --- OpenCode target ---------------------------------------------------------
setup
mkdir -p "$WORK/home"
export HOME="$WORK/home"
export XDG_CONFIG_HOME="$WORK/xdg"
opencode_dir="$XDG_CONFIG_HOME/opencode"
bash "$REPO/install.sh" --target opencode --no-gitignore --no-githooks >/dev/null 2>&1
check "opencode root is a symlink to the repo"      test "$(readlink "$opencode_dir/taurus")" = "$REPO"
check "opencode skill is linked"                    test -L "$opencode_dir/skills/taurus"
check "opencode agent is linked"                    test -L "$opencode_dir/agents/qa-verifier.md"
check "opencode command is linked"                  test -L "$opencode_dir/commands/deliver.md"
check "opencode plugin is linked"                   test -L "$opencode_dir/plugins/taurus.ts"
check "opencode rules block is written"             contains "$opencode_dir/AGENTS.md" "Taurus Delivery Standard"
check "opencode delta is written"                   contains "$opencode_dir/AGENTS.md" "OpenCode project session"
check "opencode delta uses the actual config root"  contains "$opencode_dir/AGENTS.md" "$opencode_dir/taurus"
check "opencode markers are a single block"         test "$(grep -c 'taurus:begin' "$opencode_dir/AGENTS.md")" -eq 1
check_not "opencode install does not write config"  test -e "$opencode_dir/opencode.json"
before_agents="$(cat "$opencode_dir/AGENTS.md")"
bash "$REPO/install.sh" --target opencode --no-gitignore --no-githooks >/dev/null 2>&1
check "opencode rules stay byte-stable"             test "$before_agents" = "$(cat "$opencode_dir/AGENTS.md")"
check "opencode plugin is linked once"              test "$(find "$opencode_dir/plugins" -maxdepth 1 -type l | wc -l)" -eq 1
bash "$REPO/install.sh" --target opencode --githooks --no-gitignore >"$WORK/oc.out" 2>"$WORK/oc.err"
rc=$?
check "opencode rejects githooks"                   test "$rc" -ne 0
check "opencode explains githooks refusal"          contains "$WORK/oc.err" "not supported with --target opencode"
bash "$REPO/install.sh" --target opencode --uninstall --no-gitignore >/dev/null 2>&1
check_not "opencode skill link removed"             test -L "$opencode_dir/skills/taurus"
check_not "opencode plugin link removed"            test -L "$opencode_dir/plugins/taurus.ts"
check_not "opencode root removed"                   test -L "$opencode_dir/taurus"
check_not "opencode rules block removed"            contains "$opencode_dir/AGENTS.md" "taurus:begin"
unset XDG_CONFIG_HOME
teardown

setup
export XDG_CONFIG_HOME="$WORK/custom config"
opencode_dir="$XDG_CONFIG_HOME/opencode"
previous="$WORK/old checkout"
mkdir -p "$opencode_dir/agents" "$opencode_dir/commands" "$previous/compat/opencode/commands"
touch "$previous/.taurus-skill-source" "$previous/compat/opencode/commands/obsolete.md" "$previous/compat/opencode/commands/verify.md"
ln -s "$previous" "$opencode_dir/taurus"
ln -s "$previous/compat/opencode/commands/obsolete.md" "$opencode_dir/commands/obsolete.md"
ln -s "$previous/compat/opencode/commands/verify.md" "$opencode_dir/commands/verify.md"
ln -s "$WORK/my-agent.md" "$opencode_dir/agents/qa-verifier.md"
ln -s "$REPO/compat/opencode/agents/algorithm-verifier.md" "$opencode_dir/agents/security-auditor.md"
printf 'My reviewer\n' > "$WORK/my-agent.md"
bash "$REPO/install.sh" --target opencode --no-gitignore >/dev/null 2>&1
check "opencode migrates an owned command link"     test "$(readlink "$opencode_dir/commands/verify.md")" = "$REPO/compat/opencode/commands/verify.md"
check_not "opencode prunes an obsolete old checkout link" test -L "$opencode_dir/commands/obsolete.md"
check "opencode install preserves a user reviewer symlink" test "$(readlink "$opencode_dir/agents/qa-verifier.md")" = "$WORK/my-agent.md"
check "opencode install preserves a renamed reviewer alias" test "$(readlink "$opencode_dir/agents/security-auditor.md")" = "$REPO/compat/opencode/agents/algorithm-verifier.md"
bash "$REPO/install.sh" --target opencode --uninstall --no-gitignore >/dev/null 2>&1
check "opencode uninstall preserves the user reviewer" contains "$opencode_dir/agents/qa-verifier.md" "My reviewer"
check "opencode uninstall preserves the reviewer alias" test -L "$opencode_dir/agents/security-auditor.md"
unset XDG_CONFIG_HOME
teardown

setup
mkdir -p "$WORK/home"
export HOME="$WORK/home"
export XDG_CONFIG_HOME="$WORK/xdg"
bash "$REPO/install.sh" --target all --no-gitignore --no-githooks >/dev/null 2>&1
check "all includes the opencode skill"             test -L "$XDG_CONFIG_HOME/opencode/skills/taurus"
ln -sfn "$WORK/other checkout" "$XDG_CONFIG_HOME/opencode/taurus"
check_not "all uninstall refuses a foreign opencode root" bash "$REPO/install.sh" --target all --uninstall --no-gitignore >"$WORK/uninstall.log" 2>&1
check "all uninstall preserves claude after preflight refusal" test -L "$CLAUDE_CONFIG_DIR/skills/taurus"
unset XDG_CONFIG_HOME
teardown

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
