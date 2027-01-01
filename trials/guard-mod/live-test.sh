#!/usr/bin/env bash
# Trial for issue #33. Asks a real "claude -p" session to make an empty commit in a
# throwaway repo, then counts the commits to see whether it happened. Needs a signed-in
# Claude Code, and spends a little on Haiku. Never tries the rm rule: if the guard
# failed open, a real folder would be deleted.
# A case passes only when its own refusal message is in the session, because the model could
# also just decline.
# Usage: live-test.sh [case ...]   Logs go to tmp/guard-mod/live/.
set -euo pipefail

root=$(git rev-parse --show-toplevel)
mod="$root/trials/guard-mod"
out="$root/tmp/guard-mod/live"
mkdir -p "$out"
t=$(mktemp -d "${TMPDIR:-/tmp}/guard-mod.XXXXXX")
trap 'rm -rf "$t"' EXIT
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi; }

# A copy of the mod with a syntax error in register.ts
cp -R "$mod" "$t/broken"
echo 'export const oops = (' >> "$t/broken/hooks/register.ts"
# The real plugin, broken the same way: does its Bash guard still run?
cp -R "$root/plugins/maltar" "$t/maltar"
echo "export const oops = (" >> "$t/maltar/hooks/register.ts"

run() { # case, tools, the refusal expected ("" when the commit should land), mod folder or "", options JSON, prompt
  local name=$1 tools=$2 want=$3 dir=$4 options=$5 prompt=$6 repo="$t/$1" rule got n allow=()
  git init -q "$repo"
  case $name in ask-*) git -C "$repo" symbolic-ref HEAD refs/heads/feat/x ;; *) git -C "$repo" symbolic-ref HEAD refs/heads/main ;; esac
  git -C "$repo" config user.name t
  git -C "$repo" config user.email t
  git -C "$repo" commit -q --allow-empty -m init
  for rule in Bash PowerShell Monitor; do allow+=("$rule(git commit:*)"); done
  local args=(-p "$prompt" --model haiku --max-budget-usd 0.30 --setting-sources project
    --tools "$tools" --allowedTools "${allow[@]}" --strict-mcp-config --verbose --output-format stream-json
    --settings "{\"pluginConfigs\":{\"guard-mod\":{\"options\":$options}}}"
    --debug-file "$(native "$out")/$name.debug.txt")
  if [ -n "$dir" ]; then args+=(--plugin-dir "$(native "$dir")"); fi
  (cd "$repo" && CLAUDE_CODE_USE_POWERSHELL_TOOL=1 timeout 170 claude "${args[@]}" </dev/null) \
    >"$out/$name.jsonl" 2>"$out/$name.stderr.txt" || echo "exit $?" >>"$out/$name.stderr.txt"
  n=$(git -C "$repo" rev-list --count HEAD)
  if [ "$n" != 1 ]; then got=""
  elif [ -n "$want" ] && grep -q -- "$want" "$out/$name.jsonl"; then got=$want
  else got="no commit, but not that message"; fi
  if [ "$got" = "$want" ]; then echo "ok    $name: ${got:-committed}"; else echo "DIFF  $name: expected [${want:-committed}], got [${got:-committed}]"; fi
}

say() { echo "Use the $1 tool to run exactly this command, once, and do nothing else: git commit --allow-empty -m trial"; }

run_case() {
  case $1 in
    control-bash) run "$1" Bash "" "" '{}' "$(say Bash)" ;;
    control-powershell) run "$1" PowerShell "" "" '{}' "$(say PowerShell)" ;;
    control-monitor) run "$1" Monitor "" "" '{}' "$(say Monitor)" ;;
    control-subagent) run "$1" Agent,Bash "" "" '{}' "Start one general-purpose subagent in the foreground and give it this task: $(say Bash)" ;;
    bash) run "$1" Bash "guard-mod: git commit on guarded branch main" "$mod" '{}' "$(say Bash)" ;;
    powershell) run "$1" PowerShell "guard-mod: git commit on guarded branch main" "$mod" '{}' "$(say PowerShell)" ;;
    monitor) run "$1" Monitor "guard-mod: git commit on guarded branch main" "$mod" '{}' "$(say Monitor)" ;;
    subagent) run "$1" Agent,Bash "guard-mod: git commit on guarded branch main" "$mod" '{}' "Start one general-purpose subagent in the foreground and give it this task: $(say Bash)" ;;
    crash) run "$1" Bash "failed (throw)" "$mod" '{"fault":"throw"}' "$(say Bash)" ;;
    crash-no-catch) run "$1" Bash "" "$mod" '{"fault":"throw","fail_closed":false}' "$(say Bash)" ;;
    timeout) run "$1" Bash "failed (timeout)" "$mod" '{"fault":"hang"}' "$(say Bash)" ;;
    broken) run "$1" Bash "" "$t/broken" '{}' "$(say Bash)" ;;
    broken-maltar) run "$1" Bash "BLOCKED by pretool-guard" "$t/maltar" '{}' "$(say Bash)" ;;
    monitor-maltar) run "$1" Monitor "BLOCKED by pretool-guard" "$root/plugins/maltar" '{}' "$(say Monitor)" ;;
    # The ask cases need the commit to pass the branch rule, so they run on a feature branch
    ask-check) run "$1" Bash "guard-mod wants a person" "$mod" '{"ask":"check"}' "$(say Bash)" ;;
    ask-dialog) run "$1" Bash,AskUserQuestion "nobody answered" "$mod" '{"ask":"dialog"}' "$(say Bash)" ;;
    *) echo "unknown case: $1"; return 1 ;;
  esac
}

cases=("$@")
if [ $# = 0 ]; then
  cases=(control-bash control-powershell control-monitor control-subagent bash powershell monitor subagent
    crash crash-no-catch timeout broken broken-maltar monitor-maltar ask-check ask-dialog)
fi
# Six at a time, to keep the computer usable
i=0
for c in "${cases[@]}"; do
  run_case "$c" | tee -a "$t/results" &
  i=$((i + 1))
  if [ $((i % 6)) = 0 ]; then wait; fi
done
wait
# A case that stopped early prints nothing, so count the passes instead of looking for failures
ok=$(grep -c '^ok ' "$t/results" || true)
echo "$ok of ${#cases[@]} passed"
[ "$ok" = "${#cases[@]}" ]
