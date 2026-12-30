#!/usr/bin/env bash
# Print the range to review: <base>...<snapshot>, where the snapshot holds the branch's commits,
# its uncommitted edits and its new files.
#
#   review-range.sh <base ref, such as origin/staging>   everything this branch changes
#   review-range.sh --since <earlier snapshot>           only what changed after that review
#
# Why: maltar reviews before it commits. "/code-review <base>...HEAD" skips uncommitted and new
# files, and "/code-review" with no target compares against the repo's default branch, which is the
# wrong base when work merges into staging or develop. The snapshot is a loose commit on no branch.
# It is built in a temporary index, so the branch, the staging area and the files stay as they are.
set -euo pipefail

parent=HEAD
if [[ ${1:-} == --since ]]; then shift; parent=${1:-}; fi
base=${1:-}
[[ -n $base ]] || { echo "usage: review-range.sh <base ref> | --since <snapshot>" >&2; exit 2; }
git rev-parse --verify -q "$base^{commit}" >/dev/null || { echo "review-range: no such base: $base" >&2; exit 1; }
git merge-base "$base" HEAD >/dev/null || { echo "review-range: $base and HEAD share no history" >&2; exit 1; }

cd "$(git rev-parse --show-toplevel)"
if [[ -n $(git ls-files --unmerged) ]]; then echo "review-range: resolve the merge conflicts first" >&2; exit 1; fi

# In the git folder, not the temp folder: a sandbox can make /tmp read-only, and git has to be able
# to write here anyway to store the snapshot.
index="$(git rev-parse --absolute-git-dir)/maltar-review-index.$$"
trap 'rm -f "$index" "$index.lock"' EXIT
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
echo "$base...$snap"
