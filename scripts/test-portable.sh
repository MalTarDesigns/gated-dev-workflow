#!/usr/bin/env bash
# Finds things that work on one computer and break on another, before they are merged. The plugin
# runs on macOS (bash 3.2 and BSD tools), Linux, and Windows (Git Bash, and the PowerShell tool).
# Reads the tracked files only. Exit 0 when every rule holds.
# A line that breaks a rule on purpose says why in a comment: "# portable: <reason>".
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
fails=0
rule() { # name, the lines that break it
  if [ -z "$2" ]; then echo "ok    $1"; return; fi
  echo "FAIL  $1:"; printf '%s\n' "$2" | sed 's/^/        /'; fails=$((fails + 1))
}
# Matching lines in what users run and in the tests CI runs everywhere. Skips comments and excused
# lines. scrub.sh and the evals are for work on the plugin itself, on macOS or Linux.
code() { # pattern
  local out rc=0
  out=$(git grep -nE "$1" -- 'plugins/maltar/*.sh' 'scripts/test-*.sh' ':!plugins/maltar/evals*' ':!scripts/test-portable.sh' 2>&1) || rc=$?
  [ "$rc" -le 1 ] || { echo "the search failed: $out"; return 0; }
  grep -vE '^[^:]+:[0-9]+:[[:space:]]*#|# portable: ' <<<"$out" || true
}

rule "text files are stored with \\n line endings" "$(git ls-files --eol | grep -E 'i/(crlf|mixed)' || true)"
rule "scripts are checked out with \\n line endings on Windows" \
  "$(git ls-files '*.sh' '*.awk' | git check-attr --stdin eol | grep -v ': eol: lf$' || true)"
# Claude Code starts these directly, and a file added on Windows is not executable by default.
rule "hook and skill scripts are executable" \
  "$(git ls-files -s 'plugins/maltar/hooks/*.sh' 'plugins/maltar/skills/*.sh' | grep -v '^100755' | grep -v '/lib/' || true)"

rule "no bash 4 syntax, because macOS ships bash 3.2" \
  "$(code '\$\{[A-Za-z_][A-Za-z0-9_]*(,|\^)|(^|[^A-Za-z_-])(mapfile|readarray|declare -A|local -n|declare -n) ')"
rule "no options that only GNU tools have" \
  "$(code 'sed (-[A-Za-z]+ )*-i|grep -[A-Za-z]*P|readlink -f|sort -[A-Za-z]*V|date -d|stat -c')"
rule "Python is found by running it, not called as python3" \
  "$(code '(^|[;&|(`{]|then|do|else)[[:space:]]*python3 ')"
rule "skills do not call python3 or write to /tmp" \
  "$(git grep -nE 'python3 [^ ]*\$\{CLAUDE|(^|[ "=])/tmp/' -- 'plugins/maltar/skills/*.md' ':!plugins/maltar/skills/init/templates' || true)"

# Why: on Windows, Claude Code sends most commands to the PowerShell tool, which a hook on Bash alone never sees.
rule "a hook on the Bash tool also covers PowerShell" \
  "$(grep -oE '"matcher": *"[^"]*"' plugins/maltar/hooks/hooks.json | grep Bash | grep -v PowerShell || true)"

# The Linux job and the macOS and Windows job each run every test script.
missing=""
for f in scripts/test-*.sh; do
  n=$(grep -cE "run: bash $f\$" .github/workflows/ci.yml || true)
  [ "$n" -ge 2 ] || missing="$missing$f runs in $n of 2 jobs
"
done
rule "CI runs every test script on all three systems" "${missing%?}"

[ "$fails" = 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
