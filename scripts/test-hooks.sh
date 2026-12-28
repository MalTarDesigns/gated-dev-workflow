#!/usr/bin/env bash
# Tests for the PreToolUse guard and the Stop hook, called as Claude Code calls them:
# JSON on stdin. The commands under test are only read by the guard, never run.
# Runs in temp folders and touches nothing else. Exit 0 when every case passes.
set -euo pipefail

root=$(git rev-parse --show-toplevel)
hooks="$root/plugins/maltar/hooks"
t=$(mktemp -d "${TMPDIR:-/tmp}/maltar-test.XXXXXX")
trap 'rm -rf "$t"' EXIT
fails=0
check() { # name expected actual
  if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: expected [$2] got [$3]"; fails=$((fails + 1)); fi
}
json() { printf '%s\n' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | awk 'NR > 1 { printf "\\n" } { printf "%s", $0 }'; }
guard() { # command cwd
  local rc=0
  printf '{"tool_input":{"command":"%s"},"cwd":"%s"}' "$(json "$1")" "$(json "$2")" |
    bash "$hooks/pretool-guard.sh" >/dev/null 2>&1 || rc=$?
  case $rc in 0) echo allow ;; 2) echo block ;; *) echo "exit $rc" ;; esac
}
repo() { # folder branch
  git init -q "$1"; git -C "$1" symbolic-ref HEAD "refs/heads/$2"
  git -C "$1" -c user.name=t -c user.email=t commit -q --allow-empty -m init
}
repo "$t/main" main; repo "$t/feat" feat/x; mkdir "$t/none"

check "a normal command is allowed" allow "$(guard "ls -la" "$t/main")"
check "a commit on main is blocked" block "$(guard "git commit -m x" "$t/main")"
check "a commit on a feature branch is allowed" allow "$(guard "git commit -m x" "$t/feat")"
check "cd into a repo on main, then commit, is blocked" block "$(guard "cd $t/main && git commit -m x" "$t/none")"
check "git -C into a repo on main is blocked" block "$(guard "git -C $t/main commit -m x" "$t/none")"
check "a force-push to main is blocked" block "$(guard "git push --force origin main" "$t/feat")"
check "rm -rf on the home folder is blocked" block "$(guard "rm -rf $HOME" "$t/none")"
check "rm -rf on a project folder is allowed" allow "$(guard "rm -rf $t/none/build" "$t/none")"

# Every line of a multi-line command is checked, whichever JSON parser reads it.
nl=$'\n'
lines() { # name: the same three cases for one parser
  check "$1: rm in the middle of several lines is blocked" block "$(guard "ls${nl}rm -rf /${nl}ls" "$t/none")"
  check "$1: a commit after a cd line is blocked" block "$(guard "cd $t/main${nl}git commit -m x${nl}ls" "$t/none")"
  check "$1: a normal multi-line command is allowed" allow "$(guard "ls${nl}pwd${nl}ls" "$t/main")"
}
lines "default parser"
raw() { # command as JSON text, cwd: for escapes that json() would double
  local rc=0
  printf '%s' "{\"tool_input\":{\"command\":\"$1\"},\"cwd\":\"$(json "$2")\"}" |
    bash "$hooks/pretool-guard.sh" >/dev/null 2>&1 || rc=$?
  case $rc in 0) echo allow ;; 2) echo block ;; *) echo "exit $rc" ;; esac
}
escapes() { # name
  check "$1: a commit message with an escaped emoji is still checked" block "$(raw 'git commit -m \u2705' "$t/main")"
  check "$1: so is one with half of a character pair" block "$(raw 'git commit -m \ud800' "$t/main")"
}

# The other parsers. A failing stub hides each one the guard would pick first.
stub() { mkdir -p "$t/$1"; printf '#!/usr/bin/env bash\n%s\n' "$3" >"$t/$1/$2"; chmod +x "$t/$1/$2"; }
path=$PATH
stub nojq jq 'exit 1'
PATH="$t/nojq:$path"
lines "without jq"
escapes "without jq"
mkdir "$t/evil"; echo "open('ran', 'w')" >"$t/evil/json.py"
check "a json.py in the project does not disable the guard" block "$(cd "$t/evil" && guard "rm -rf /" "$t/evil")"
check "and is never run" no "$([ -e "$t/evil/ran" ] && echo yes || echo no)"
real=""
for c in python3 python; do
  if "$c" -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1; then real="'$(command -v "$c")'"; break; fi
done
[ -n "$real" ] || real="'$(command -v py)' -3"
for c in jq python3 py node; do stub onlypython "$c" 'exit 1'; done
stub onlypython python "exec $real \"\$@\""
PATH="$t/onlypython:$path"
check "Python installed only as python is enough: allowed" allow "$(guard "ls" "$t/feat")"
check "Python installed only as python is enough: blocked" block "$(guard "rm -rf /" "$t/feat")"
stub broken jq 'case "$*" in *getpath*) exit 1 ;; esac; cat >/dev/null'
PATH="$t/broken:$path"
check "a parser that fails on the command blocks it" block "$(guard "ls" "$t/feat")"
PATH=$path
if command -v jq >/dev/null 2>&1; then
  stub crlf jq "'$(command -v jq)' \"\$@\" | tr -d '\\r' | awk '{ printf \"%s\\r\\n\", \$0 }'"
  PATH="$t/crlf:$path"
  lines "jq with Windows line endings"
  PATH=$path
elif [ -n "${CI:-}" ]; then
  check "jq is installed in CI" yes no
else
  echo "skip  jq cases, jq is not installed"
fi

case "$(uname -s)" in
  MINGW*|MSYS*)
    main=$(cygpath -m "$t/main"); feat=$(cygpath -m "$t/feat"); home=$(cygpath -m "$HOME"); user=$(cygpath -w "$HOME")
    check "Windows: a C:/ session folder on main is blocked" block "$(guard "git commit -m x" "$main")"
    check "Windows: a C:\\ session folder on main is blocked" block "$(guard "git commit -m x" "$(cygpath -w "$t/main")")"
    check "Windows: cd C:/ into main is blocked" block "$(guard "cd $main && git commit -m x" "$feat")"
    check "Windows: cd C:\\ into main is blocked" block "$(guard "cd '$(cygpath -w "$t/main")' && git commit -m x" "$feat")"
    check "Windows: git -C C:/ on main is blocked" block "$(guard "git -C $main commit -m x" "$feat")"
    check "Windows: cd C:/ into a feature branch is allowed" allow "$(guard "cd $feat && git commit -m x" "$main")"
    check "Windows: rm -rf on C:/Users/<name> is blocked" block "$(guard "rm -rf $home" "$feat")"
    check "Windows: rm -rf on C:\\Users\\<name> is blocked" block "$(guard "rm -rf '$(cygpath -w "$HOME")'" "$feat")"
    check "Windows: rm -rf on \$USERPROFILE is blocked" block "$(guard "rm -rf \$USERPROFILE" "$feat")"
    for d in C:/ 'C:\' 'C:\\' C:// c: /c /c/ /c// '/c/*'; do
      check "Windows: rm -rf on the drive root $d is blocked" block "$(guard "rm -rf $d" "$feat")"
    done
    n=0
    for d in "$home//" "$home/./" "$(cygpath -w "$HOME" | sed 's/\\/\\\\/g')" '$USERPROFILE\\'; do
      n=$((n + 1))
      check "Windows: rm -rf on another spelling of the home folder ($n) is blocked" block "$(guard "rm -rf \"$d\"" "$feat")"
    done
    check "Windows: the user folder is protected when HOME is elsewhere" block "$(HOME="$t/none" USERPROFILE="$user" guard "rm -rf $home" "$feat")"
    check "Windows: a switch is followed across spellings of one folder" allow "$(guard "git switch -c feat/y && git -C $main commit -m x" "$(cygpath -w "$t/main")")"
    many=""; for n in $(seq 100); do many="$many $feat/f$n.txt"; done
    start=$SECONDS; got=$(guard "rm -f$many" "$feat"); took=$((SECONDS - start))
    check "Windows: a long list of files is allowed" allow "$got"
    check "Windows: and checked in under 10 seconds" yes "$([ $took -lt 10 ] && echo yes || echo "${took}s")"
    check "Windows: rm -rf on a C:/ project folder is allowed" allow "$(guard "rm -rf $feat/build" "$feat")" ;;
esac

# Stop hook: off by default, silent when the tests pass, sends Claude back when they fail.
stop() { # option value
  printf '{"cwd":"%s"}' "$(json "$t/proj")" |
    env -u CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_OPTION_TESTS_ON_STOP="$1" bash "$hooks/stop-tests.sh" 2>&1
}
if command -v npm >/dev/null 2>&1; then
  mkdir "$t/proj"
  printf '{"scripts":{"test":"node -e \\"process.exit(1)\\""}}' >"$t/proj/package.json"
  check "Stop hook is off by default" "" "$(stop "")"
  check "Stop hook reports a failing test" '{"decision":"block"' "$(stop true | cut -d, -f1)"
  printf '{"scripts":{"test":"node -e \\"process.exit(0)\\""}}' >"$t/proj/package.json"
  check "Stop hook is silent when tests pass" "" "$(stop true)"
else
  echo "skip  Stop hook cases, npm is not installed"
fi

[ "$fails" = 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
