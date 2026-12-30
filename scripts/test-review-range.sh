#!/usr/bin/env bash
# Tests for skills/work/scripts/review-range.sh: the range covers commits, uncommitted edits and new
# files against the given base, and the repository is left as it was. Exit 0 when every case passes.
set -euo pipefail

root=$(git rev-parse --show-toplevel)
script="$root/plugins/maltar/skills/work/scripts/review-range.sh"
t=$(mktemp -d "${TMPDIR:-/tmp}/maltar-test.XXXXXX")
trap 'rm -rf "$t"' EXIT
fails=0
check() { # name expected actual
  if [[ $2 == "$3" ]]; then echo "ok    $1"; else echo "FAIL  $1: expected [$2] got [$3]"; fails=$((fails + 1)); fi
}
commit() { git add -A && git -c user.name=t -c user.email=t commit -q -m "$1"; }
files() { git diff --name-only "$1" | tr '\n' ' '; }
state() { git status --porcelain; git rev-parse HEAD; git diff --cached; git branch -a; git stash list; ls "$(git rev-parse --git-dir)"; }

git init -q -b main "$t/repo"
cd "$t/repo"
echo 'ignored.txt' > .gitignore; echo a > a.txt; echo gone > gone.txt; commit base
git switch -q -c staging; echo s > staging.txt; commit "staging only"
git switch -q -c feat/x

check "a branch with no changes gives an empty diff" "" "$(files "$(bash "$script" staging)")"
echo c > committed.txt; commit "on the branch"
check "a clean tree uses HEAD itself" "staging...$(git rev-parse HEAD)" "$(bash "$script" staging)"

echo b >> a.txt; echo st > staged.txt; git add staged.txt; echo n > new.txt; echo i > ignored.txt; rm gone.txt
mkdir -p sub; echo d > sub/deep.txt
before=$(state)
range=$(cd sub && env -u HOME GIT_CONFIG_GLOBAL=/dev/null bash "$script" staging)
check "commits, edits, staged, new and deleted files are all in the range" \
  "a.txt committed.txt gone.txt new.txt staged.txt sub/deep.txt " "$(files "$range")"
check "branch, staging area, files and git folder are unchanged" "$before" "$(state)"
check "the base is respected: work already on it is left out" "0" "$(git diff --name-only "$range" | grep -c staging.txt || true)"

echo fix >> new.txt
check "--since covers only the later edit" "new.txt " "$(files "$(bash "$script" --since "${range#*...}")")"
same=$(bash "$script" staging)
check "--since with no later edit is empty" "" "$(files "$(bash "$script" --since "${same#*...}")")"

git worktree add -q "$t/wt" -b feat/y staging
check "works in a linked worktree" "w.txt " "$(cd "$t/wt" && echo w > w.txt && files "$(bash "$script" staging)")"

code() { bash "$script" "$@" >/dev/null 2>&1 && echo 0 || echo $?; }
check "an unknown base fails" "1" "$(code origin/nope)"
check "no base is a usage error" "2" "$(code)"
check "outside a repository fails" "1" "$(cd "$t" && code main | sed 's/^[1-9][0-9]*$/1/')"

((fails == 0)) && echo "all passed"
