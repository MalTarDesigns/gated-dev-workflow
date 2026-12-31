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
files() { git diff --name-only "$(head -n 1 <<<"$1")" | tr '\n' ' '; }  # the range is the first line
state() { git status --porcelain; git rev-parse HEAD; git diff --cached; git branch -a; git stash list; ls "$(git rev-parse --git-dir)"; }

git init -q -b main "$t/repo"
cd "$t/repo"
echo 'ignored.txt' > .gitignore; echo a > a.txt; echo gone > gone.txt; commit base
git switch -q -c staging; echo s > staging.txt; commit "staging only"
git switch -q -c feat/x

check "a branch with no changes gives an empty diff" "" "$(files "$(bash "$script" staging)")"
echo c > committed.txt; commit "on the branch"
check "a clean tree uses HEAD itself" "staging...$(git rev-parse HEAD)" "$(bash "$script" staging | head -n 1)"

echo b >> a.txt; echo st > staged.txt; git add staged.txt; echo n > new.txt; echo i > ignored.txt; rm gone.txt
mkdir -p sub; echo d > sub/deep.txt
before=$(state)
out=$(cd sub && env -u HOME GIT_CONFIG_GLOBAL=/dev/null bash "$script" staging)
range=$(head -n 1 <<<"$out"); saved=$(sed -n 2p <<<"$out")
check "commits, edits, staged, new and deleted files are all in the range" \
  "a.txt committed.txt gone.txt new.txt staged.txt sub/deep.txt " "$(files "$range")"
check "branch, staging area, files and git folder are unchanged" "$before" "$(state)"
check "the base is respected: work already on it is left out" "0" "$(git diff --name-only "$range" | grep -c staging.txt || true)"

check "the diff is saved to a file" "yes" "$([[ -f $saved ]] && echo yes || echo "no: $saved")"
check "the saved file starts with the list of changed files" "a.txt committed.txt gone.txt new.txt staged.txt sub/deep.txt " \
  "$(sed '/^$/,$d' "$saved" 2>/dev/null | cut -f 2 | tr '\n' ' ')"
check "the saved file holds the whole diff" "$(git diff "$range")" "$(sed '1,/^$/d' "$saved" 2>/dev/null)"

echo fix >> new.txt
check "--since covers only the later edit" "new.txt " "$(files "$(bash "$script" --since "${range#*...}")")"
same=$(bash "$script" staging | head -n 1)
check "--since with no later edit is empty" "" "$(files "$(bash "$script" --since "${same#*...}")")"

git worktree add -q "$t/wt" -b feat/y staging
check "works in a linked worktree" "w.txt " "$(cd "$t/wt" && echo w > w.txt && files "$(bash "$script" staging)")"

(cd "$t/wt" && echo p > pushed.txt && commit "pushed work")
out=$(bash "$script" staging feat/y)
pushed=$(git rev-parse feat/y); copy=$(sed -n 3p <<<"$out")
check "a pushed head is reviewed instead of this folder, by commit" "staging...$pushed pushed.txt w.txt " "$(head -n 1 <<<"$out") $(files "$out")"
check "its diff is saved too" "1" "$(grep -c '^+p$' "$(sed -n 2p <<<"$out")" 2>/dev/null || true)"

check "a pushed head gets a folder with its files" "p $pushed" "$(cat "$copy/pushed.txt" 2>/dev/null) $(git -C "${copy:-.}" rev-parse HEAD)"
again=$(bash "$script" staging feat/y)
check "every run gets its own diff and folder" "4" \
  "$(printf '%s\n' "$out" "$again" | grep maltar-review | sort -u | wc -l | tr -d ' ')"
check "nothing it saved shows in git status" "" "$(git status --porcelain | grep tmp/ || true)"

# Both of these once broke a review that was still running.
other=$(cd "$t/wt" && bash "$script" staging feat/y)
echo repro > "$copy/repro.txt"
(cd "$copy" && bash "$script" --clean "$(sed -n 2p <<<"$out")") >/dev/null 2>&1 || true
check "--clean deletes that run, new files in it too, even from inside its folder" "gone" "$([[ -e $(sed -n 2p <<<"$out") || -e $copy/pushed.txt ]] && echo left || echo gone)"
kept() { [[ -f $(sed -n 2p <<<"$1") && -f $(sed -n 3p <<<"$1")/pushed.txt ]] && echo kept || echo lost; }
check "--clean leaves another run of the same commit alone" "kept" "$(kept "$again")"
check "--clean leaves a run in another worktree alone" "kept" "$(kept "$other")"
outer=$(bash "$script" staging feat/y)
inner=$(cd "$(sed -n 3p <<<"$outer")" && bash "$script" staging HEAD)
check "HEAD means the folder it runs in" "staging...$pushed" "$(head -n 1 <<<"$inner")"
bash "$script" --clean "$(sed -n 2p <<<"$outer")" >/dev/null 2>&1 || true
check "--clean leaves a run started from inside the deleted one alone" "kept" "$(kept "$inner")"

runs() { ls -d tmp/maltar-review/run.* | wc -l | tr -d ' '; }
before=$(runs)
printf '#!/bin/sh\nexit 1\n' > .git/hooks/post-checkout; chmod +x .git/hooks/post-checkout
bash "$script" staging feat/y >/dev/null 2>&1 || true
rm .git/hooks/post-checkout
check "a run that fails partway leaves nothing behind" "$before" "$(runs)"

# A folder in its place stands in for a file that cannot be deleted.
stuck=$(sed -n 2p <<<"$inner"); rm "$stuck"; mkdir "$stuck"; fine=$(bash "$script" staging | sed -n 2p)
bash "$script" --clean "$stuck" "$fine" >/dev/null 2>&1 || true
check "--clean goes on to the next run after a problem" "gone" "$([[ -e $fine ]] && echo left || echo gone)"

git worktree lock "$(sed -n 3p <<<"$again")"
bash "$script" --clean "$(sed -n 2p <<<"$again")" "$(sed -n 2p <<<"$other")" >/dev/null 2>&1 || true
check "--clean takes several, and a locked one" "lost lost 2" "$(kept "$again") $(kept "$other") $(git worktree list | grep -vc prunable)"
code() { bash "$script" "$@" >/dev/null 2>&1 && echo 0 || echo $?; }
check "--clean on something already deleted is fine" "0" "$(code --clean "$(sed -n 2p <<<"$out")")"
check "--clean refuses any other path" "2 a.txt" "$(code --clean "$PWD/a.txt") $(ls a.txt)"
check "--clean without a path is a usage error" "2" "$(code --clean)"
check "an unknown base fails" "1" "$(code origin/nope)"
check "an unknown pushed head fails" "1" "$(code staging origin/nope)"
check "no base is a usage error" "2" "$(code)"
check "outside a repository fails" "1" "$(cd "$t" && code main | sed 's/^[1-9][0-9]*$/1/')"

((fails == 0)) && echo "all passed"
