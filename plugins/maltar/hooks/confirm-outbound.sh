#!/usr/bin/env bash
# Ask the user before a call that writes to something outside this machine: a comment, an email,
# a payment, a record. PreToolUse hook on Bash, PowerShell
# and MCP tools.
#
# It returns permissionDecision "ask", so Claude Code shows its own prompt. This is the floor under
# the approve-action gate, which the model could skip. It never returns "allow". A problem with the
# hook itself also asks, so a broken hook cannot wave a write through.

set -uo pipefail

case "${CLAUDE_PLUGIN_OPTION_CONFIRM_OUTBOUND:-}" in false|False|FALSE|0) exit 0 ;; esac

ask() {
  local msg
  msg=$(printf '%s' "$1" | LC_ALL=C tr -c ' -~' ' ' | LC_ALL=C tr '"\\' "'/")
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$msg"
  exit 0
}

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)" || script_dir=""
lib="${CLAUDE_PLUGIN_ROOT:-}/hooks/lib"
[[ -f "$lib/platform.sh" ]] || lib="$script_dir/lib"
broken="MalTar could not check whether this call writes to something outside your machine"

# shellcheck source=lib/platform.sh
if [[ -f "$lib/platform.sh" ]]; then . "$lib/platform.sh" 2>/dev/null || true; fi
declare -F hook_json_get >/dev/null 2>&1 || ask "$broken: lib/platform.sh is missing."
hook_have_parser || ask "$broken: no working JSON parser."

input=$(cat)
field() { printf '%s' "$input" | hook_json_get "$1" 2>/dev/null; }
tool=$(field tool_name)
[[ -n "$tool" ]] || ask "$broken: the tool name could not be read."

# True when $1 matches one of the space-separated name patterns in $2.
listed() {
  local p list
  read -r -a list <<< "$2"
  for p in ${list[@]+"${list[@]}"}; do
    # shellcheck disable=SC2053  # the pattern is meant to match as a glob
    [[ "$1" == $p ]] && return 0
  done
  return 1
}

tail="Approve only if you have already seen exactly what it sends and to whom."

if [[ "$tool" == Bash || "$tool" == PowerShell ]]; then
  cmd=$(field tool_input.command)
  [[ -n "$cmd" ]] || exit 0
  # Most commands mention none of these, so skip the parser for them.
  case "$cmd" in
    *[gG][hH]*|*[cC][uU][rR][lL]*|*[wW][gG][eE][tT]*) ;;
    *[iI][rR][mM]*|*[iI][wW][rR]*|*[iI][nN][vV][oO][kK][eE]-*|*[sS][eE][nN][dD]-*) ;;
    *) exit 0 ;;
  esac
  ps=0; [[ "$tool" == PowerShell ]] && ps=1
  win=0; case "${OSTYPE:-}" in msys*|cygwin*) win=1 ;; esac
  what=$(printf '%s\n' "$cmd" | LC_ALL=C awk -v ps="$ps" -v win="$win" -f "$lib/outbound.awk" 2>/dev/null) \
    || ask "$broken: the command could not be read."
  [[ -n "$what" ]] && ask "MalTar: this writes to something outside your machine: $what. $tail"
  exit 0
fi

[[ "$tool" == mcp__* ]] || exit 0
listed "$tool" "${CLAUDE_PLUGIN_OPTION_OUTBOUND_ALWAYS_ASK:-}" && ask "MalTar: $tool is on your always-ask list. $tail"
listed "$tool" "${CLAUDE_PLUGIN_OPTION_OUTBOUND_SKIP:-}" && exit 0

# Split the tool's own name into words (send_message, docs-create-pages, createIssue). The first
# word that is a known read or write verb decides, so get_comment is a read and slack_send_message
# a write. A name joined with "and" (find_and_replace) keeps looking after a read verb.
name="${tool#mcp__}"
name="${name#*__}"
words=$(printf '%s' "$name" | LC_ALL=C sed -E 's/([a-z0-9])([A-Z])/\1 \2/g; s/[^A-Za-z0-9]+/ /g' | LC_ALL=C tr '[:upper:]' '[:lower:]')
joined=""
case " $words " in *" and "*) joined=1 ;; esac
for w in $words; do
  case "$w" in
    get|list|search|read|fetch|find|query|describe|view|count|download|lookup|check|browser)
      [[ -n "$joined" ]] || exit 0 ;;
    send|create|update|delete|post|reply|transfer|forward|publish|remove|edit|write|upload|refund|\
    charge|pay|void|cancel|capture|merge|comment|add|set|move|trash|share|invite|archive|assign|\
    approve|submit|schedule|respond|insert|patch|put|replace|execute|mark|label|close|copy|\
    duplicate|convert|restore|apply|finalize|save|rename|react)
      target=""
      for f in to recipient channel_id channel email customer issue_number url id; do
        target=$(field "tool_input.$f" | tr '\n' ' ' | cut -c1-100)
        [[ -n "$target" ]] && { target=" ($f: $target)"; break; }
      done
      ask "MalTar: this writes to something outside your machine: $tool$target. $tail" ;;
  esac
done
exit 0
