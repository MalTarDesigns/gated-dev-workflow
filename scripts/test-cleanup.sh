#!/usr/bin/env bash
# Tests for skills/cleanup/scripts/cleanup.sh: merged branches and their worktrees go, anything with
# work that is not in the base stays, and a dry run changes nothing. Each case builds its own bare
# origin, a clone to work in, and a second clone that plays the host doing the merge.
# Runs in a temp folder and touches nothing else. Exit 0 when every case passes.
set -euo pipefail

root=$(git rev-parse --show-toplevel)
script="$root/plugins/maltar/skills/cleanup/scripts/cleanup.sh"
t=$(mktemp -d "${TMPDIR:-/tmp}/maltar-test.XXXXXX")
trap 'rm -rf "$t"' EXIT
fails=0
check() { # name expected actual
  if [[ $2 == "$3" ]]; then echo "ok    $1"; else echo "FAIL  $1: expected [$2] got [$3]"; fails=$((fails + 1)); fi
}
has() { # name pattern text: the text has a line matching the extended regex
  if printf '%s\n' "$3" | grep -Eq -- "$2"; then echo "ok    $1"; else echo "FAIL  $1: no line matching [$2] in:"; printf '%s\n' "$3"; fails=$((fails + 1)); fi
}

# Keep the user's git config out of it, and give commits a fixed identity.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t

run() { bash "$script" "$@" 2>&1 || echo "exit $?"; }
commit() { git add -A && git commit -q -m "$1"; }
exists() { [[ -e $1 ]] && echo yes || echo no; }
branch() { git rev-parse -q --verify "refs/heads/$1" >/dev/null && echo yes || echo no; }

fixture() { # case name: origin, app on main, host; leaves the shell in app
  d="$t/$1"
  mkdir -p "$d"
  git init -q --bare -b main "$d/origin.git"
  git clone -q "$d/origin.git" "$d/app" 2>/dev/null
  cd "$d/app"
  printf 'tmp/\n*.log\n' >.gitignore
  echo a >a.txt
  commit base
  git push -q origin main
  git clone -q "$d/origin.git" "$d/host"
}
work() { # branch file [worktree]: a commit on a new branch, pushed with an upstream
  if [[ -n ${3:-} ]]; then
    git worktree add -q -b "$1" "$3" main
    (cd "$3" && echo "$2" >"$2" && commit "$2" && git push -q -u origin "$1" 2>/dev/null)
  else
    git switch -q -c "$1"
    echo "$2" >"$2"
    commit "$2"
    git push -q -u origin "$1" 2>/dev/null
    git switch -q main
  fi
}
host() { # command...: run in the host clone after fetching, then push main
  (cd "$d/host" && git fetch -q --prune && git switch -q main && git pull -q --ff-only && "$@" && git push -q origin main 2>/dev/null)
}
merge() { host git merge -q --no-ff -m "merge $1" "origin/$1"; }
squash() { host sh -c "git merge -q --squash origin/$1 >/dev/null 2>&1 && git commit -q -m 'squash $1'"; }
drop() { git --git-dir "$d/origin.git" branch -q -D "$1"; } # the host deletes the head branch

# 1. A normal merge, in a linked worktree with proof in tmp/ and an ignored log.
fixture normal
work feat/a f.txt "$d/wt-a"
mkdir "$d/wt-a/tmp"; echo shot >"$d/wt-a/tmp/proof.md"; echo x >"$d/wt-a/x.log"
merge feat/a; drop feat/a
out=$(run --apply feat/a)
has "normal merge is removed" '^removed +feat/a +merged into origin/main' "$out"
check "its worktree is gone" "no" "$(exists "$d/wt-a")"
check "its branch is gone" "no" "$(branch feat/a)"
check "its proof moved to tmp/pr-proof" "shot" "$(cat "$d/app/tmp/pr-proof/feat-a/proof.md" 2>/dev/null)"
check "worktree list holds only the main checkout" "1" "$(git worktree list | wc -l | tr -d ' ')"

# 2. A squash merge with two commits on the branch.
fixture squash
work feat/b b1.txt
git switch -q feat/b; echo b2 >b2.txt; commit b2; git push -q 2>/dev/null; git switch -q main
squash feat/b; drop feat/b
out=$(run --apply feat/b)
has "squash merge is removed" '^removed +feat/b +squash-merged into origin/main' "$out"
check "its branch is gone" "no" "$(branch feat/b)"

# 3. Merged, but the worktree has an untracked file.
fixture dirty
work feat/c c.txt "$d/wt-c"
echo u >"$d/wt-c/u.txt"
merge feat/c; drop feat/c
out=$(run --apply feat/c)
has "a dirty worktree is kept" '^kept +feat/c +uncommitted changes in worktree' "$out"
check "the dirty worktree is still there" "yes" "$(exists "$d/wt-c/u.txt")"
check "its branch is still there" "yes" "$(branch feat/c)"

# 4. Merged, then one more commit that is not in the base.
fixture extra
work feat/d d.txt
merge feat/d
git switch -q feat/d; echo more >more.txt; commit more; git switch -q main
out=$(run --apply feat/d)
has "a commit after the merge keeps the branch" '^kept +feat/d +commits not in origin/main' "$out"
check "its branch is still there" "yes" "$(branch feat/d)"

# 5. Never merged, but deleted on the remote, so it shows as [gone].
fixture gone
work feat/e e.txt
drop feat/e
out=$(run --apply feat/e)
has "a gone but unmerged branch is kept as unconfirmed" '^kept +feat/e +unconfirmed: upstream gone' "$out"
check "its branch is still there" "yes" "$(branch feat/e)"

# 6. A dry run lists the same removals and changes nothing.
fixture dry
work feat/a f.txt "$d/wt-a"
mkdir "$d/wt-a/tmp"; echo shot >"$d/wt-a/tmp/proof.md"
work feat/b b.txt
merge feat/a; squash feat/b; drop feat/a; drop feat/b
git fetch -q --prune
state() { git for-each-ref refs/heads; git worktree list --porcelain; git count-objects -v | grep -v '^size'; ls "$d/wt-a/tmp"; }
before=$(state)
out=$(run)
has "dry run lists the normal merge" '^would-remove +feat/a +merged into origin/main' "$out"
has "dry run lists the squash merge" '^would-remove +feat/b +squash-merged into origin/main' "$out"
check "dry run changes no branch, worktree, object or file" "$before" "$(state)"

# 7. The main checkout sits on a merged branch: clean switches to main, dirty is kept.
fixture main-clean
work feat/g g.txt
merge feat/g; drop feat/g
git switch -q feat/g
out=$(run --apply feat/g)
has "a merged branch in the main checkout is removed" '^removed +feat/g' "$out"
check "the main checkout is on main" "main" "$(git branch --show-current)"
check "main was pulled" "$(git rev-parse origin/main)" "$(git rev-parse main)"
fixture main-dirty
work feat/h h.txt
merge feat/h; drop feat/h
git switch -q feat/h; echo edit >>a.txt
out=$(run --apply feat/h)
has "a dirty main checkout is kept" '^kept +feat/h +main checkout has uncommitted changes' "$out"
check "the main checkout stays on its branch" "feat/h" "$(git branch --show-current)"

# 8. Merged, and the head branch is still on the remote.
fixture remote
work feat/i i.txt
merge feat/i
has "dry run names the remote branch" '^remote +origin/feat/i' "$(run)"
out=$(run --apply feat/i)
has "apply names the remote branch" '^remote +origin/feat/i' "$out"
check "the remote branch is not deleted" "yes" "$(git --git-dir "$d/origin.git" rev-parse -q --verify refs/heads/feat/i >/dev/null && echo yes || echo no)"

# 9. Run from inside a merged linked worktree: the session's own worktree stays.
fixture current
work feat/j j.txt "$d/wt-j"
merge feat/j; drop feat/j
out=$(cd "$d/wt-j" && run --apply feat/j)
has "the current worktree is kept" '^kept +feat/j +current worktree' "$out"
check "the current worktree is still there" "yes" "$(exists "$d/wt-j")"

# 10. GitHub with gh signed in: gh's answer decides, by PR state and head commit.
fixture github
work feat/k k.txt
work feat/l l.txt
work feat/m m.txt
url=https://github.com/acme/app.git
git config "url.$d/origin.git.insteadOf" "$url"
git remote set-url origin "$url"
mkdir -p "$t/gh" "$t/ghdata"
printf 'MERGED\t%s\t12\tmain\n' "$(git rev-parse feat/k)" >"$t/ghdata/feat-k"
printf 'OPEN\t%s\t13\tmain\n' "$(git rev-parse feat/l)" >"$t/ghdata/feat-l"
printf 'MERGED\t%s\t14\tmain\n' "$(git rev-parse feat/m~1)" >"$t/ghdata/feat-m"
cat >"$t/gh/gh" <<EOF
#!/usr/bin/env bash
# Stands in for gh: auth passes, pr list prints the --jq output for the --head branch.
[[ \$1 == auth ]] && exit 0
while [[ \$# -gt 0 ]]; do [[ \$1 == --head ]] && { f="$t/ghdata/\${2//\//-}"; [[ -f \$f ]] && cat "\$f"; exit 0; }; shift; done
EOF
chmod +x "$t/gh/gh"
out=$(PATH="$t/gh:$PATH" run --apply feat/k feat/l feat/m)
has "a merged PR with the same head commit is removed" '^removed +feat/k +merged PR #12' "$out"
has "an open PR is kept" '^kept +feat/l +open PR #13' "$out"
has "a merged PR with a different head commit is kept" '^kept +feat/m +commits added after PR #14 merged' "$out"

# 11. Protected names are never listed.
fixture protected
git branch master
out=$(run --apply master)
check "master is not listed" "0" "$(printf '%s\n' "$out" | grep -c master || true)"
check "master is still there" "yes" "$(branch master)"

# 13. Review fixes: each of these once removed work it should have kept.
fixture strict
work feat/n n.txt
git switch -q feat/n; printf 'x = 1\n' >n.txt; commit n2; git push -q 2>/dev/null; git switch -q main
squash feat/n; drop feat/n
git switch -q feat/n; printf 'x =  1\n' >n.txt; commit "whitespace only"; git switch -q main
has "a whitespace-only commit after a squash keeps the branch" '^kept +feat/n ' "$(run --apply feat/n)"
git switch -q -c feat/local; echo l >l.txt; commit l; git switch -q main
merge_local() { git pull -q --ff-only && git merge -q --no-ff -m "local merge" feat/local; git push -q origin main 2>/dev/null; }
merge_local
has "a branch that was never pushed is kept" '^kept +feat/local +never pushed' "$(run --apply feat/local)"
git branch fresh main~1; git push -q -u origin fresh 2>/dev/null
has "a branch cut from an older base commit is kept" '^kept +fresh +points at a commit on origin/main' "$(run --apply fresh)"
work feat/o o.txt
merge feat/o
(cd "$d/host" && git fetch -q && git switch -q -c feat/o origin/feat/o && echo late >late.txt && git add -A && git commit -q -m late && git push -q origin feat/o 2>/dev/null)
out=$(run --apply feat/o)
has "a remote branch with commits pushed after the merge is not offered" '^kept +origin/feat/o +remote has commits' "$out"
work feat/p p.txt
work feat/q q.txt
merge feat/p; merge feat/q
out=$(run --apply feat/p)
check "apply leaves a passing branch it was not given" "yes" "$(branch feat/q)"
work feat/r r.txt
squash feat/r; drop feat/r
git config commit.gpgSign true; git config gpg.program false
has "commit signing does not stop the squash check" '^would-remove +feat/r +squash-merged' "$(run)"
git config --unset commit.gpgSign
work feat/t t.txt
squash feat/t; drop feat/t
host sh -c "echo later >>t.txt && git commit -q -am later"
has "a squash merge still counts after the base edits the same file" '^would-remove +feat/t +squash-merged' "$(run)"
git fetch -q; git switch -q -c feat/u origin/main; echo u >u.txt; commit u; git push -q -u origin feat/u 2>/dev/null; git switch -q main
host git merge -q --ff-only origin/feat/u; drop feat/u
host sh -c "echo after >after.txt && git add -A && git commit -q -m after"
has "a fast-forward merge counts once the host deleted the branch" '^would-remove +feat/u +merged into origin/main' "$(run)"

fixture stacked
work feat/s s.txt
url=https://github.com/acme/app.git
git config "url.$d/origin.git.insteadOf" "$url"
git remote set-url origin "$url"
printf 'MERGED\t%s\t20\tfeat/parent\n' "$(git rev-parse feat/s)" >"$t/ghdata/feat-s"
has "a PR merged into another branch is not a merge into the base" '^kept +feat/s +no merged PR' "$(PATH="$t/gh:$PATH" run --apply feat/s)"

# 12. Usage and errors.
code() { bash "$script" "$@" >/dev/null 2>&1 && echo 0 || echo $?; }
check "an unknown flag is a usage error" "2" "$(code --bogus)"
check "--apply with no branches is a usage error" "2" "$(code --apply)"
check "a branch without --apply is a usage error" "2" "$(code feat/a)"
check "an unknown base fails" "1" "$(code --base nope)"
check "outside a repository fails" "1" "$(cd "$t" && code)"

((fails == 0)) && echo "all passed"
