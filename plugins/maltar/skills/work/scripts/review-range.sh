#!/usr/bin/env bash
# Print the range to review: <base>...<snapshot>, where the snapshot holds the branch's commits,
# its uncommitted edits and its new files. The second line is the path of a file that holds the
# changed-file list, a blank line and the full diff, for a reviewer that cannot run git.
#
#   review-range.sh <base ref, such as origin/staging>   everything this branch changes
#   review-range.sh --since <earlier snapshot>           only what changed after that review
#   review-range.sh <base ref> <pushed head>             someone else's branch, as it was pushed. A third
#                                                        line names a folder that holds its files
#   review-range.sh --clean <second line>...             delete what those runs saved
#
# Why: maltar reviews before it commits. "/code-review <base>...HEAD" skips uncommitted and new
# files, and "/code-review" with no target compares against the repo's default branch, which is the
# wrong base when work merges into staging or develop. The snapshot is a loose commit on no branch.
# It is built in a temporary index, so the branch, the staging area and the files stay as they are.
set -euo pipefail

usage() { echo "usage: review-range.sh <base ref> [<pushed head>] | --since <snapshot> | --clean <saved diff>..." >&2; exit 2; }

if [[ ${1:-} == --clean ]]; then
  shift
  (($#)) || usage
  for diff in "$@"; do
    # Only a path this script printed, so a wrong one never deletes anything else.
    [[ $diff =~ ^(.+)/tmp/maltar-review/run\.[A-Za-z0-9]+/changes\.diff$ ]] || usage
    root=${BASH_REMATCH[1]}; run=${diff%/changes.diff}
    [[ -e $run ]] || continue
    cd "$root"          # out of the folder, because Windows cannot delete the one a shell is in
    rm -f "$diff" || failed=1   # first, because it can hold a secret and the folder can fail to go
    # The full path: git also accepts the end of one, which could name another worktree's folder.
    [[ ! -e $run/files ]] || git worktree remove -f -f "$run/files" 2>/dev/null || true
    rm -rf "$run" || { echo "review-range: could not delete all of $run" >&2; failed=1; }
  done
  exit "${failed:-0}"
fi

parent=HEAD
head=${2:-}
if [[ ${1:-} == --since ]]; then shift; parent=${1:-}; head=""; fi
base=${1:-}
[[ -n $base ]] || usage
git rev-parse --verify -q "$base^{commit}" >/dev/null || { echo "review-range: no such base: $base" >&2; exit 1; }
[[ -z $head ]] || git rev-parse --verify -q "$head^{commit}" >/dev/null || { echo "review-range: no such head: $head" >&2; exit 1; }
git merge-base "$base" "${head:-HEAD}" >/dev/null || { echo "review-range: $base and ${head:-HEAD} share no history" >&2; exit 1; }

cd "$(git rev-parse --show-toplevel)"

# A new folder for every run, never shared or reused, so no run can change or delete what another is
# reading. The parent ignores itself, so nothing here shows in git status or lands in a later
# snapshot, even in a project that does not ignore tmp/.
index="" run="" finished=""
undo() { # a run that stops partway never prints its path, so nobody could clean it up later
  [[ -z $index ]] || rm -f "$index" "$index.lock"
  [[ -n $run && -z $finished ]] || return 0
  git worktree remove -f -f "$run/files" 2>/dev/null || true
  rm -rf "$run"
}
trap undo EXIT
new_run() {
  local top
  # On Windows, pwd -W gives C:/ rather than Git Bash's own /c/, which other programs cannot open.
  top=$(pwd -W 2>/dev/null || pwd)
  top=${top%/tmp/maltar-review/run.*}   # not inside another run's folder, which can be deleted first
  mkdir -p "$top/tmp/maltar-review"
  echo '*' > "$top/tmp/maltar-review/.gitignore"
  run=$(mktemp -d "$top/tmp/maltar-review/run.XXXXXX")
}
finish() { # snapshot
  { git diff --no-ext-diff --no-color --name-status "$base...$1"; echo; git diff --no-ext-diff --no-color "$base...$1"; } > "$run/changes.diff"
  echo "$base...$1"
  echo "$run/changes.diff"
  finished=1
}

if [[ -n $head ]]; then
  head=$(git rev-parse "$head^{commit}")   # not the branch name, which moves: --since needs what was reviewed
  new_run
  git worktree add -q --detach "$run/files" "$head" >&2
  finish "$head"
  echo "$run/files"
  exit 0
fi

if [[ -n $(git ls-files --unmerged) ]]; then echo "review-range: resolve the merge conflicts first" >&2; exit 1; fi

# In the git folder, not the temp folder: a sandbox can make /tmp read-only, and git has to be able
# to write here anyway to store the snapshot.
index="$(git rev-parse --absolute-git-dir)/maltar-review-index.$$"
GIT_INDEX_FILE="$index" git read-tree HEAD
GIT_INDEX_FILE="$index" git add -A
tree=$(GIT_INDEX_FILE="$index" git write-tree)
if [[ $tree == "$(git rev-parse "$parent^{tree}")" ]]; then
  snap=$(git rev-parse "$parent")
else
  # Its own name and email, so it works before git is configured and is easy to spot.
  snap=$(GIT_AUTHOR_NAME=maltar GIT_AUTHOR_EMAIL=maltar GIT_COMMITTER_NAME=maltar GIT_COMMITTER_EMAIL=maltar \
    git commit-tree "$tree" -p "$(git rev-parse "$parent")" -m "maltar review snapshot")
fi
new_run
finish "$snap"
