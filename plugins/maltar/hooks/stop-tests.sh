#!/usr/bin/env bash
# Opt-in Stop hook: run the project's test command when Claude stops, and send
# Claude back to work when it fails. Off unless the tests_on_stop option is true.
#
# This hook only reports, so every problem with the hook itself exits 0 and lets
# Claude stop. A failing test run prints a {"decision":"block"} object on stdout.

set -uo pipefail

# Why: the docs do not say how a boolean option is spelled in the environment.
case "${CLAUDE_PLUGIN_OPTION_TESTS_ON_STOP:-}" in true|True|TRUE|1) ;; *) exit 0 ;; esac

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)" || exit 0
# shellcheck source=lib/platform.sh
if [[ -f "$script_dir/lib/platform.sh" ]]; then . "$script_dir/lib/platform.sh" 2>/dev/null || true; fi
declare -F hook_json_get >/dev/null 2>&1 || exit 0

input=$(cat)

# Why: once a Stop hook has sent Claude back, blocking again on the same failure
# can loop. The second stop in a row is always let through.
active=$(printf '%s' "$input" | hook_json_get stop_hook_active 2>/dev/null || true)
[[ "$active" == [Tt]rue ]] && exit 0

dir="${CLAUDE_PROJECT_DIR:-}"
[[ -n "$dir" ]] || dir=$(printf '%s' "$input" | hook_json_get cwd 2>/dev/null || true)
[[ -n "$dir" ]] && cd "$dir" 2>/dev/null || exit 0

# Detect the test command the same way the run-tests skill does, first match wins.
cmd=()
if [[ -f package.json ]]; then
  script=$(hook_json_get scripts.test < package.json 2>/dev/null || true)
  # Why: the npm init placeholder always fails, so it is not a test suite.
  if [[ -n "$script" && "$script" != *"no test specified"* ]]; then
    pm=npm
    if [[ -f pnpm-lock.yaml ]]; then pm=pnpm
    elif [[ -f yarn.lock ]]; then pm=yarn
    elif [[ -f bun.lockb || -f bun.lock ]]; then pm=bun
    fi
    # "run test" everywhere, because "bun test" is bun's own runner, not the script.
    cmd=("$pm" run test)
  fi
elif [[ -f Makefile ]] && grep -qE '^test[[:space:]]*:' Makefile; then
  cmd=(make test)
elif [[ -f pyproject.toml || -f pytest.ini ]] && command -v pytest >/dev/null 2>&1; then
  cmd=(pytest -q)
fi
(( ${#cmd[@]} > 0 )) || exit 0

limit=300
if command -v timeout >/dev/null 2>&1; then
  cmd=(timeout "$limit" "${cmd[@]}")
elif command -v gtimeout >/dev/null 2>&1; then
  cmd=(gtimeout "$limit" "${cmd[@]}")
fi

out=$(mktemp "${TMPDIR:-/tmp}/stop-tests.XXXXXX") || exit 0
trap 'rm -f "$out"' EXIT
CI=true "${cmd[@]}" </dev/null >"$out" 2>&1
rc=$?

# pytest exits 5 when it collects no tests, which is not a failure.
[[ $rc -eq 0 ]] && exit 0
[[ $rc -eq 5 && "${cmd[*]}" == *pytest* ]] && exit 0

if [[ $rc -eq 124 ]]; then
  why="timed out after ${limit}s"
else
  why="exited $rc"
fi
# Colour codes and other control characters would only garble the JSON.
esc=$'\033'
tail_out=$(tail -n 40 "$out" | sed "s/${esc}\[[0-9;]*[A-Za-z]//g" | tr '\t' ' ' | tr -d '\000-\010\013-\037')
reason="Tests failed on stop: '${cmd[*]}' ${why}. Fix the failures, or say why they are expected, before finishing. Last 40 lines:
$tail_out"

# JSON-escape by hand, so no interpreter is needed to report the result.
nl=$'\n'
reason=${reason//\\/\\\\}
reason=${reason//\"/\\\"}
reason=${reason//$nl/\\n}
printf '{"decision":"block","reason":"%s"}\n' "$reason"
exit 0
