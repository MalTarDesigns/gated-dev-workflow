#!/usr/bin/env bash
# Checks that the agents described as never editing code cannot edit it. Claude Code gives an agent
# only what its "tools" line names, so the line itself has to leave out everything that can write.
# Bash and PowerShell can write files, and Skill can start another agent that has them.
# Exit 0 when every agent holds to the list.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
allowed=" Read Grep Glob WebFetch WebSearch TodoWrite "
fails=0
for agent in code-reviewer code-explorer code-architect; do
  # The "tools:" line of the front matter. An agent without one inherits every tool.
  tools=$(awk '/^---/ {n++; next} n == 1 && /^tools:/ {sub(/^tools:/, ""); print}' "plugins/maltar/agents/$agent.md" | tr -d '\r')
  bad=""
  for tool in $(tr ',' ' ' <<<"$tools"); do
    case $allowed in *" $tool "*) ;; *) bad="$bad $tool" ;; esac
  done
  # Only fields known to be harmless, each on one line. A memory field makes Claude Code add Write and
  # Edit whatever the tools line says, and a list that goes on below that line would hide a tool.
  odd=$(tr -d '\r' < "plugins/maltar/agents/$agent.md" | awk '/^---/ {n++; next} n == 1 && !/^((name|description|model|color|tools): |#)/')
  if [[ -n $odd ]]; then echo "FAIL  $agent has front matter this check does not know:"; sed 's/^/        /' <<<"$odd"; fails=$((fails + 1))
  elif [[ -z ${tools// /} ]]; then echo "FAIL  $agent has no tools on its tools line, so it may inherit all of them"; fails=$((fails + 1))
  elif [[ -n $bad ]]; then echo "FAIL  $agent can use:$bad"; fails=$((fails + 1))
  else echo "ok    $agent has only read tools"; fi
done

[[ $fails == 0 ]] && echo "all passed" || { echo "$fails failed"; exit 1; }
