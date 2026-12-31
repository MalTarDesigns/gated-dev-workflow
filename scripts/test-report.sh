#!/usr/bin/env bash
# Tests for the launcher that finds a working Python 3 and runs report.py.
# Runs in a temp folder and touches nothing else. Exit 0 when every case passes.
set -euo pipefail

root=$(git rev-parse --show-toplevel)
report="$root/plugins/maltar/skills/report/scripts/report.sh"
t=$(mktemp -d "${TMPDIR:-/tmp}/maltar-test.XXXXXX")
trap 'rm -rf "$t"' EXIT
fails=0
check() { # name expected actual
  if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: expected [$2] got [$3]"; fails=$((fails + 1)); fi
}
stub() { # folder name body
  mkdir -p "$t/$1"; printf '#!/usr/bin/env bash\n%s\n' "$3" >"$t/$1/$2"; chmod +x "$t/$1/$2"
}
run() { # stub folder, then the report's arguments
  local p="$t/$1:$PATH"; shift
  PATH="$p" bash "$report" "$@" 2>&1 || echo "exit $?"
}

mkdir "$t/data" "$t/plain"
printf '%s\n' '{"date":"2026-01-02","track":"Check","tier":null,"gates_passed":["approve-close"],"gates_reopened":0,"outcome":"report"}' >"$t/data/runs.log"
check "runs with the Python on this machine" "1" "$(run plain "$t/data" | grep -c '^1 runs')"
check "passes --since on" "1" "$(run plain "$t/data" --since 2026-02-01 | grep -c 'since 2026-02-01')"

# The Microsoft Store placeholder: found on PATH, prints a hint, exits 49.
store='echo "Python was not found; run without arguments to install from the Microsoft Store" >&2; exit 49'
real=""
for c in python3 python; do
  if "$c" -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1; then real=$(command -v "$c"); break; fi
done
if [ -n "$real" ]; then launch="shift; exec '$real' \"\$@\""; else launch="exec '$(command -v py)' \"\$@\""; fi
for c in python3 python; do stub store "$c" "$store"; stub none "$c" "$store"; done
stub store py "$launch"
stub none py 'exit 103'
check "skips the Store placeholder and uses py -3" "1" "$(run store "$t/data" | grep -c '^1 runs')"
check "says what to install when no Python works" "report.sh: needs Python 3, and none was found that runs (tried python3, py -3, python)|exit 1|" "$(run none "$t/data" | tr '\n' '|')"

[ "$fails" = 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
