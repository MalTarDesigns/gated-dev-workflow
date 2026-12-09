#!/usr/bin/env bash
# Tests for init.sh's .gitignore target.
# Runs in a temp folder and touches nothing else. Exit 0 when every case passes.
set -euo pipefail

root=$(git rev-parse --show-toplevel)
init="$root/plugins/maltar/skills/init/scripts/init.sh"
t=$(mktemp -d "${TMPDIR:-/tmp}/maltar-test.XXXXXX")
trap 'rm -rf "$t"' EXIT
fails=0
check() { # name expected actual
  if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: expected [$2] got [$3]"; fails=$((fails + 1)); fi
}
project() { # .gitignore content, empty for none
  rm -rf "$t/p"; mkdir "$t/p"; git -C "$t/p" init -q
  if [ -n "$1" ]; then printf '%b' "$1" >"$t/p/.gitignore"; fi
}
gi() { tr '\n' '|' <"$t/p/.gitignore"; }

# init: .gitignore
project "";               bash "$init" apply "$t/p" .gitignore >/dev/null;                     check "new file gets tmp/" "tmp/|" "$(gi)"
project "";               MALTAR_SPECS=local bash "$init" apply "$t/p" .gitignore >/dev/null;  check "local adds /specs/" "tmp/|/specs/|" "$(gi)"
check "local re-run is same" "same .gitignore" "$(bash "$init" plan "$t/p" | grep gitignore)"
project "node_modules/";  bash "$init" apply "$t/p" .gitignore >/dev/null;                     check "no trailing newline" "node_modules/|tmp/|" "$(gi)"
project "tmp/\n";         check "tmp/ present is same" "same .gitignore" "$(bash "$init" plan "$t/p" | grep gitignore)"
project "tmp/\nspecs/\n"; check "specs/ counts as present" "same .gitignore" "$(MALTAR_SPECS=local bash "$init" plan "$t/p" | grep gitignore)"
project "/tmp\n";         MALTAR_SPECS=local bash "$init" apply "$t/p" .gitignore >/dev/null;  check "/tmp kept, /specs/ added" "/tmp|/specs/|" "$(gi)"

[ "$fails" = 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
