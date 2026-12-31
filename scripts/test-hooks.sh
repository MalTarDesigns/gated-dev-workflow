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
  if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: expected [$2] got [$3] $(cat "$t/stderr" 2>/dev/null)"; fails=$((fails + 1)); fi
}
json() { printf '%s\n' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | awk 'NR > 1 { printf "\\n" } { printf "%s", $0 }'; }
guard() { # command cwd
  local rc=0
  printf '{"tool_name":"%s","tool_input":{"command":"%s"},"cwd":"%s"}' "${TOOL:-Bash}" "$(json "$1")" "$(json "$2")" |
    PATH="${GUARD_PATH:-$PATH}" bash "$hooks/pretool-guard.sh" >/dev/null 2>"$t/stderr" || rc=$?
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

check "a switch is followed with a slash after the folder" allow "$(guard "git switch -c feat/y && git -C $t/main/ commit -m x" "$t/main")"
check "a switch to main is followed the same way" block "$(guard "git -C $t/feat switch main && cd $t/feat/ && git commit -m x" "$t/none")"

# The PowerShell tool: other names, a backtick to escape, and "\" between folders.
check "both PreToolUse hooks are registered for PowerShell" 2 \
  "$(grep -oE '"matcher": *"[^"]*PowerShell[^"]*"' "$hooks/hooks.json" | wc -l | tr -d ' ')"
TOOL=PowerShell
while IFS= read -r c; do
  check "PowerShell: $c is blocked" block "$(guard "${c//MAIN/$t/main}" "$t/none")"
done <<'CASES'
cd MAIN; git commit -m x
Set-Location -Path MAIN; git commit -m x
sl 'MAIN'; GIT commit -m "x"
Push-Location MAIN; if ($?) { git commit -m x }
cd MAIN; try {git commit -m x} catch {}
cd MAIN; $out = git commit -m x
cd MAIN; $out=git.exe commit -m x
cd MAIN; & git commit -m x
git -C MAIN commit -m x
cd MAIN; Invoke-Expression "git commit -m x"
cd MAIN; powershell -NoProfile -Command "git commit -m x"
git push --force origin main
git push -f origin HEAD@{1}:main
Remove-Item -Recurse -Force ~
Remove-Item $HOME -Recurse -Force
remove-item -r -fo $env:USERPROFILE
Remove-Item -Recurse -Force "${env:USERPROFILE}\*"
Remove-Item -Path:$home -Recurse
ri -Recurse -Force ~\
rm -r -fo \
rmdir -Recurse build,~
CASES
bt='`'; nl=$'\n'
check "PowerShell: a commit split by a backtick is blocked" block "$(guard "git $bt${nl}commit -m x" "$t/main")"
check "PowerShell: a commit after a comment ending in a backtick is blocked" block "$(guard "# note $bt${nl}git commit -m x" "$t/main")"
check "PowerShell: a commit after a line ending in a backslash is blocked" block "$(guard "ls sub\\${nl}git commit -m x" "$t/main")"
check "PowerShell: a commit on main in the session folder is blocked" block "$(guard "git commit -m x" "$t/main")"
while IFS= read -r c; do
  check "PowerShell: $c is allowed" allow "$(guard "${c//FEAT/$t/feat}" "$t/main")"
done <<'CASES'
Get-ChildItem -Recurse | Select-Object -First 5
git status; git log -1
cd FEAT; git commit -m "x"
git switch -c feat/y; if ($?) { git commit -m x }
Remove-Item -Recurse -Force .\build
Remove-Item -Recurse -Force "$HOME\project\build"
git push -f origin feat/x
$x = @{ a = 1 }; Write-Output "git commit"
git stash show stash@{0}
CASES
unset TOOL
check "a commit through powershell -Command in Bash is blocked" block "$(guard "powershell.exe -Command 'git commit -m x'" "$t/main")"

# Every line of a multi-line command is checked, whichever JSON parser reads it.
nl=$'\n'
lines() { # name: the same three cases for one parser
  check "$1: rm in the middle of several lines is blocked" block "$(guard "ls${nl}rm -rf /${nl}ls" "$t/none")"
  check "$1: a commit after a cd line is blocked" block "$(guard "cd $t/main${nl}git commit -m x${nl}ls" "$t/none")"
  check "$1: a normal multi-line command is allowed" allow "$(guard "ls${nl}pwd${nl}ls" "$t/main")"
  # A backslash ends a comment or is itself escaped here, so bash runs the next line on its own.
  check "$1: a commit after a comment ending in a backslash is blocked" block "$(guard "# note \\${nl}git commit -m x" "$t/main")"
  check "$1: a commit after an escaped backslash is blocked" block "$(guard "echo \\\\${nl}git commit -m x" "$t/main")"
  check "$1: a commit split by a real continuation is blocked" block "$(guard "git \\${nl}commit -m x" "$t/main")"
  check "$1: so is one with a # in quotes before the split" block "$(guard "echo '# a' && git \\${nl}commit -m x" "$t/main")"
  # A nested shell turns the escaped backslash into a plain one, and then joins the lines.
  check "$1: a force-push split inside bash -c is blocked" block "$(guard "bash -c \"git push -f \\\\${nl}origin main\"" "$t/feat")"
  check "$1: so is one in a heredoc" block "$(guard "bash <<EOF${nl}git push -f \\\\${nl}origin main${nl}EOF" "$t/feat")"
  check "$1: so is a commit on main" block "$(guard "bash -c \"git \\\\${nl}commit -m x\"" "$t/main")"
  check "$1: a switch split by a continuation still counts" allow "$(guard "git switch \\${nl}-c feat/y && git commit -m x" "$t/main")"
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

long=$(printf '"k":"v",%.0s' $(seq 25000))
start=$SECONDS; got=$(guard "echo '$long'" "$t/feat"); took=$((SECONDS - start))
check "one long line with many quotes is allowed" allow "$got"
check "and checked in under 8 seconds" yes "$([ $took -lt 8 ] && echo yes || echo "${took}s")"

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
# git before 2.22 has no "branch --show-current".
stub oldgit git "case \"\$*\" in *--show-current*) exit 129 ;; esac; exec '$(command -v git)' \"\$@\""
check "an older git: a commit on a feature branch is allowed" allow "$(GUARD_PATH="$t/oldgit:$path" guard "git commit -m x" "$t/feat")"
check "an older git: a commit on main is blocked" block "$(GUARD_PATH="$t/oldgit:$path" guard "git commit -m x" "$t/main")"
git -C "$t/none" init -q -b main; git -C "$t/none" -c user.name=t -c user.email=t commit -q --allow-empty -m init; git -C "$t/none" checkout -q --detach
check "a commit with no branch checked out is allowed" allow "$(guard "git commit -m x" "$t/none")"
rm -rf "$t/none/.git"
# A helper that cannot start must not read as "nothing found" and let the command through.
for c in tr sed git; do
  stub "no$c" "$c" 'exit 127'
  check "a commit on main is blocked when $c cannot start" block "$(GUARD_PATH="$t/no$c:$path" TOOL=PowerShell guard "git commit -m x" "$t/main")"
done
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
    for c in "git.exe commit -m x" "GIT commit -m x" "sudo.exe git.exe commit -m x" "BASH.exe -c 'git commit -m x'" \
      "git.exe push -f origin main" "rm.exe -rf C:/" "RM -rf /" "/usr/bin/rm.exe -rf /"; do
      check "Windows: $c is blocked" block "$(guard "$c" "$main")"
    done
    TOOL=PowerShell
    for c in "git -C '$(cygpath -w "$t/main")' commit -m x" "cd $(cygpath -w "$t/main"); git commit -m x" \
      'Remove-Item -Recurse -Force C:\' 'Remove-Item -LiteralPath "C:\*" -Recurse' 'rd -r D:\' "ri -Force -Recurse $(cygpath -w "$HOME")" \
      'Remove-Item -Recurse -Force $env:SystemDrive\' 'Remove-Item -Recurse -Force $env:HOMEDRIVE\' 'cmd /c "del /f /s /q C:\*"' 'cmd /c "rd /s /q C:\"' 'Remove-Item -Recurse .\a, C:\'; do
      check "Windows: PowerShell: $c is blocked" block "$(guard "$c" "$feat")"
    done
    for c in 'cmd /c del /f /q notes.txt' 'cmd /c "del /f /s /q build\*.log"'; do
      check "Windows: PowerShell: $c is allowed" allow "$(guard "$c" "$feat")"
    done
    check "Windows: PowerShell: a C:\\ project folder can be removed" allow "$(guard "Remove-Item -Recurse -Force $(cygpath -w "$t/feat")\\build" "$feat")"
    unset TOOL
    check "Windows: git.exe commit on a feature branch is allowed" allow "$(guard "git.exe commit -m x" "$feat")"
    check "Windows: rm -rf on a C:/ project folder is allowed" allow "$(guard "rm -rf $feat/build" "$feat")"
    ;;
  *)
    for d in /c C:/ '$USERPROFILE'; do
      check "not Windows: rm -rf on $d is not a drive or home folder" allow "$(guard "rm -rf $d" "$t/feat")"
    done ;;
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
