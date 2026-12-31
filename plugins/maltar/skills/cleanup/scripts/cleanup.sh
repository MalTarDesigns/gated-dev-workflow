#!/usr/bin/env bash
# Remove local branches and worktrees whose work is already merged, and keep everything else.
#
#   cleanup.sh [--base <branch>]                       dry run: print what would go, change nothing
#   cleanup.sh [--base <branch>] --apply <branch>...   remove these, if they still pass
#
# One line per item: would-remove, removed, kept or remote, then the branch and the reason.
# A branch goes only when its merge is proven:
#   - GitHub with gh signed in: a PR merged into the base whose head commit is the branch's commit,
#     and no open PR.
#   - Any other host: the branch was pushed, its tip is not a commit on the base's own history, and
#     it is in `git branch --merged <base>`, or its whole tree, put on its merge base as one commit,
#     is already in the base (`git cherry` shows -, and every file it changed matches the base),
#     which is a squash merge.
# --apply removes only the branches named, which are the ones the user saw in the dry run.
# A worktree with uncommitted or untracked changes, a locked worktree, the worktree this runs from,
# and anything a check could not confirm are kept. Worktrees are never removed with --force.
# Ignored files go with a removed worktree, except tmp/, which moves to <main checkout>/tmp/pr-proof/.
#
# Exit 0 when done, kept items included. 1 on errors, 2 on bad usage. Runs on bash 3.2.
set -euo pipefail

usage() { echo "usage: cleanup.sh [--base <branch>] [--apply <branch>...]" >&2; exit 2; }
apply=0
base=""
only=""
while [[ $# -gt 0 ]]; do
  case $1 in
    --apply) apply=1 ;;
    --base) [[ -n ${2:-} ]] || usage; base=$2; shift ;;
    -*) usage ;;
    *) ((apply)) || usage; only="$only$1"$'\n' ;;
  esac
  shift
done
if ((apply)) && [[ -z $only ]]; then usage; fi

top=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "cleanup: not a git repository" >&2; exit 1; }
cd "$top"

line() { printf '%-13s%s  %s\n' "$1" "$2" "$3"; }
warn() { printf '%-13s%s\n' WARN "$1"; }
found=0

# Base: --base, else what origin calls its default branch, else main.
if [[ -z $base ]]; then
  base=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || true)
  base=${base#origin/}
fi
[[ -n $base ]] || base=main
default=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || true)
default=${default#origin/}

# Only remote-tracking refs change here, so a dry run still leaves local work as it was.
if git remote get-url origin >/dev/null 2>&1; then
  git fetch -q --prune origin 2>/dev/null || warn "git fetch failed, checking against the refs already here"
fi

# Origin's copy first: the local base is often behind a merge done on the host.
if git rev-parse -q --verify "refs/remotes/origin/$base" >/dev/null; then
  baseref=origin/$base
elif git rev-parse -q --verify "refs/heads/$base" >/dev/null; then
  baseref=$base
else
  echo "cleanup: base branch $base not found, pass --base <branch>" >&2
  exit 1
fi
# A branch whose tip is a commit on the base's own line was cut from it, or tracks it, such as a new
# branch with no commits yet or a long-lived qa branch. Merged feature work is not on that line.
firstparent=$(git rev-list --first-parent "$baseref")

# gh only answers for GitHub. git config, not git remote get-url, which applies insteadOf rewrites.
host=git
url=$(git config --get remote.origin.url || true)
github='github\.com[:/]'
if [[ $url =~ $github ]] && command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then host=gh; fi

# A worktree whose folder is gone holds its branch until it is pruned.
if ((apply)); then git worktree prune; fi

wt_path=()
wt_branch=()
wt_locked=()
wt_detached=()
n=-1
while IFS= read -r l; do
  case $l in
    "worktree "*) n=$((n + 1)); wt_path[n]=${l#worktree }; wt_branch[n]=""; wt_locked[n]=0; wt_detached[n]=0 ;;
    "branch refs/heads/"*) wt_branch[n]=${l#branch refs/heads/} ;;
    detached) wt_detached[n]=1 ;;
    locked | "locked "*) wt_locked[n]=1 ;;
    prunable*) wt_branch[n]="" ;; # treated as gone, apply has pruned it already
  esac
done < <(git worktree list --porcelain)
main_wt=${wt_path[0]}

wt_of() { # branch: index of the worktree it is checked out in, or -1
  local i
  for ((i = 0; i <= n; i++)); do
    if [[ ${wt_branch[i]} == "$1" ]]; then echo "$i"; return; fi
  done
  echo -1
}
dirty() { # folder: true when git status shows anything, or cannot run
  local s
  s=$(git -C "$1" status --porcelain 2>/dev/null) || return 0
  [[ -n $s ]]
}

# The squash check writes its one commit to a temp object folder, so the repo gets no new objects.
objs=$(git rev-parse --path-format=absolute --git-path objects)
tmpobj="${objs%/objects}/maltar-cleanup-objects.$$"
trap 'rm -rf "$tmpobj"' EXIT
squashed() { # branch
  local mb c
  mb=$(git merge-base "$baseref" "$1" 2>/dev/null) || return 1
  mkdir -p "$tmpobj"
  c=$(GIT_OBJECT_DIRECTORY="$tmpobj" GIT_ALTERNATE_OBJECT_DIRECTORIES="$objs" \
    GIT_AUTHOR_NAME=maltar GIT_AUTHOR_EMAIL=maltar GIT_COMMITTER_NAME=maltar GIT_COMMITTER_EMAIL=maltar \
    git commit-tree --no-gpg-sign "$1^{tree}" -p "$mb" -m "maltar cleanup check") || return 1
  [[ $(GIT_OBJECT_DIRECTORY="$tmpobj" GIT_ALTERNATE_OBJECT_DIRECTORIES="$objs" git cherry "$baseref" "$c") == "- "* ]] || return 1
  # git cherry compares patch ids, which ignore whitespace. So some commit on the base must hold every
  # file the branch changed byte for byte. Not the base's tip: later PRs may edit the same files.
  local -a paths=()
  local x
  while IFS= read -r -d '' f; do paths+=("$f"); done < <(git diff -z --name-only "$mb" "$1")
  [[ ${#paths[@]} -gt 0 ]] || return 1
  while IFS= read -r x; do
    if git diff --quiet "$x" "$1" -- "${paths[@]}"; then return 0; fi
  done < <(git rev-list "$mb..$baseref" -- "${paths[@]}")
  return 1
}

merged=$(git branch --merged "$baseref" --format='%(refname:short)')
remote_of() { # branch sha remoteref: origin/<name> when the branch is still on the remote
  local r=${3#refs/heads/} rsha
  [[ -n $r ]] || r=$1
  rsha=$(git rev-parse -q --verify "refs/remotes/origin/$r" 2>/dev/null) || return 0
  # Offer the remote branch only when it holds nothing the checks did not see.
  if [[ $rsha == "$2" ]]; then echo "origin/$r"; else echo "!origin/$r"; fi
}
remote_line() { # remote_of output
  case $1 in
    "") ;;
    !*) line kept "${1#!}" "remote has commits the local branch does not, left alone" ;;
    *) line remote "$1" "still on the remote" ;;
  esac
}

remove() { # branch worktree-index reason remote
  local b=$1 i=$2 why=$3 rem=$4 wt="" note="" dest msg
  if ((i >= 0)); then wt=${wt_path[i]}; fi
  if [[ -n $wt && $wt != "$main_wt" ]]; then
    if [[ -d $wt/tmp ]] && git -C "$wt" check-ignore -q tmp/; then
      dest="$main_wt/tmp/pr-proof/${b//\//-}"
      if [[ -e $dest ]]; then line kept "$b" "proof destination exists: $dest"; return; fi
      mkdir -p "$main_wt/tmp/pr-proof" && mv "$wt/tmp" "$dest" || { line kept "$b" "could not move $wt/tmp"; return; }
      note=", proof moved to tmp/pr-proof/${b//\//-}"
    fi
    if ! msg=$(git worktree remove "$wt" 2>&1); then
      if [[ -n $note ]]; then mv "$dest" "$wt/tmp" || warn "proof for $b left in $dest"; fi
      line kept "$b" "worktree remove refused: ${msg%%$'\n'*}"
      return
    fi
  elif [[ -n $wt ]]; then
    git -C "$main_wt" switch -q "$base" 2>/dev/null || { line kept "$b" "could not switch the main checkout to $base"; return; }
    if git -C "$main_wt" rev-parse -q --verify '@{u}' >/dev/null 2>&1; then
      git -C "$main_wt" pull -q --ff-only >/dev/null 2>&1 || warn "main checkout switched to $base, but pull --ff-only failed"
    fi
  fi
  # -D is reached only by a branch that passed a merge check above. A squash merge, or a merge into
  # origin/<base> while the local base is behind, is not one that -d recognizes.
  if ! git branch -q -d "$b" 2>/dev/null; then
    git branch -q -D "$b" 2>/dev/null || { line kept "$b" "could not delete the branch"; return; }
  fi
  line removed "$b" "$why$note"
  remote_line "$rem"
}

refs=$(git for-each-ref refs/heads --format='%(refname:short)|%(objectname)|%(upstream:track)|%(upstream:remoteref)')
while IFS='|' read -r b sha track rref <&3; do
  [[ -n $b ]] || continue
  if ((apply)) && ! printf '%s' "$only" | grep -Fxq -- "$b"; then continue; fi
  case $b in
    "$base" | main | master | dev | develop | staging | prod | production | release/* | \
      "${default:-$base}" | "${CLAUDE_PLUGIN_OPTION_BASE_BRANCH:-$base}") continue ;;
  esac
  i=$(wt_of "$b")
  wt=""
  if ((i >= 0)); then wt=${wt_path[i]}; fi
  gone=0
  [[ $track == "[gone]" ]] && gone=1

  if [[ -n $wt && $wt == "$top" && $top != "$main_wt" ]]; then line kept "$b" "current worktree"; continue; fi
  if ((i >= 0)) && ((wt_locked[i])); then line kept "$b" "worktree locked: $wt"; continue; fi
  if [[ -n $wt && $wt != "$main_wt" ]] && dirty "$wt"; then line kept "$b" "uncommitted changes in worktree $wt"; continue; fi
  if [[ $wt == "$main_wt" ]] && dirty "$wt"; then line kept "$b" "main checkout has uncommitted changes"; continue; fi

  why=""
  if [[ $host == gh ]]; then
    if ! rows=$(gh pr list --head "$b" --state all --limit 50 --json number,state,headRefOid,baseRefName \
      --jq '.[] | [.state, .headRefOid, (.number|tostring), .baseRefName] | @tsv' 2>/dev/null); then
      line kept "$b" "gh check failed"
      continue
    fi
    rows=${rows//$'\r'/}
    open="" ok="" stale=""
    while IFS=$'\t' read -r st oid num into; do
      case $st in
        OPEN) open=$num ;;
        MERGED)
          # Merged into another branch, such as the parent of a stacked PR, is not in the base yet.
          if [[ $into != "$base" ]]; then continue; fi
          if [[ $oid == "$sha" ]]; then ok=$num; else stale=$num; fi ;;
      esac
    done <<<"$rows"
    if [[ -n $open ]]; then line kept "$b" "open PR #$open"; continue; fi
    if [[ -n $ok ]]; then
      why="merged PR #$ok"
    elif [[ -n $stale ]]; then
      line kept "$b" "commits added after PR #$stale merged"; continue
    elif ((gone)); then
      line kept "$b" "unconfirmed: upstream gone, no merged PR"; continue
    else
      line kept "$b" "no merged PR"; continue
    fi
  else
    if [[ -z $rref ]]; then
      line kept "$b" "never pushed, so no PR could have merged it"; continue
    elif ((!gone)) && grep -Fxq -- "$sha" <<<"$firstparent"; then
      # While its remote branch exists. A fast-forward merge also lands here, and once the host
      # deletes the merged branch it can pass --merged below.
      line kept "$b" "points at a commit on $baseref, not merged work"; continue
    elif grep -Fxq -- "$b" <<<"$merged"; then
      why="merged into $baseref"
    elif squashed "$b"; then
      why="squash-merged into $baseref"
    elif ((gone)); then
      line kept "$b" "unconfirmed: upstream gone, not merged into $baseref"; continue
    else
      line kept "$b" "commits not in $baseref"; continue
    fi
  fi

  found=1
  rem=$(remote_of "$b" "$sha" "$rref")
  if ((apply)); then
    remove "$b" "$i" "$why" "$rem"
  else
    if [[ -n $wt && $wt != "$main_wt" ]]; then why="$why (worktree $wt)"; fi
    line would-remove "$b" "$why"
    remote_line "$rem"
  fi
done 3<<<"$refs"

for ((i = 1; i <= n; i++)); do
  if ((wt_detached[i])); then line kept "-" "detached HEAD in worktree ${wt_path[i]}"; fi
done
if ((apply)); then git worktree prune; fi
if ((found == 0)); then echo "nothing to remove"; fi
