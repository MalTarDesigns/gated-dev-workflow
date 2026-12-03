#!/usr/bin/env bash
# Tests for the proof type check in pr-proof's post-proof.sh: a proof is refused when it does not
# carry the evidence the change owes. Uses the offline --check mode, so no GitHub call is made.
# Runs in a temp folder and touches nothing else. Exit 0 when every case passes.
set -euo pipefail

root=$(git rev-parse --show-toplevel)
post="$root/plugins/maltar/skills/pr-proof/scripts/post-proof.sh"
t=$(mktemp -d "${TMPDIR:-/tmp}/maltar-test.XXXXXX")
trap 'rm -rf "$t"' EXIT
fails=0

proof() { # body lines after the heading
  printf '## Proof\n\n%b\n' "$1" >"$t/proof.md"
}
files() { printf '%s\n' "$@" >"$t/files.txt"; }
run() { # title -> first word of the result line (ok or FAIL) plus the kinds named
  local out
  out=$(bash "$post" "$t/proof.md" --check "$1" "$t/files.txt" 2>&1 || true)
  printf '%s' "$(head -1 <<<"$out" | awk '{print $1}')"
  grep -q 'bug fix (' <<<"$out" && printf ' fix'
  grep -q 'visual (' <<<"$out" && printf ' visual'
  grep -q "no '\*\*Not verified" <<<"$out" && printf ' not-verified'
  return 0
}
check() { # name expected actual
  if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: expected [$2] got [$3]"; fails=$((fails + 1)); fi
}

red_green='<details><summary>Before, on main @ abc1234: 1 failed</summary>\n\nout\n</details>\n\n<details><summary>After, on fix/x @ def5678: 1 passed</summary>\n\nout\n</details>\n'

# Not verified is always owed
files src/api.ts
proof "Ran it."
check "no Not verified line is refused" "FAIL not-verified" "$(run 'feat(api): add export')"
proof "Ran it.\n\n**Not verified:** Nothing"
check "a backend feature needs nothing more" "ok" "$(run 'feat(api): add export')"

# A fix owes red then green
proof "Tests pass.\n\n**Not verified:** Nothing"
check "a fix with no before and after is refused" "FAIL fix" "$(run 'fix(api): handle null')"
check "the same proof on a feature passes" "ok" "$(run 'feat(api): handle null')"
check "a scoped breaking fix title counts" "FAIL fix" "$(run 'Fix!: handle null')"
check "a title that only starts with the letters fix does not" "ok" "$(run 'fixture cleanup')"
proof "<details><summary>After, on fix/x: 1 passed</summary>\n\nout\n</details>\n\n**Not verified:** Nothing"
check "green alone is refused" "FAIL fix" "$(run 'fix: handle null')"
proof "${red_green}\n**Not verified:** Nothing"
check "red then green passes" "ok" "$(run 'fix: handle null')"
proof "Green run only.\n\n**Not verified:**\n- The failing check could not be run on the base branch, which does not build."
check "a fix that admits the missing red run passes" "ok" "$(run 'fix: handle null')"

# A changed UI file owes a screenshot
files src/api.ts web/components/settings/control.tsx
proof "${red_green}\n**Not verified:** Nothing"
check "a UI file with no image is refused" "FAIL visual" "$(run 'fix(ui): hint text')"
proof "Tests pass.\n\n**Not verified:** Nothing"
check "both gaps are reported in one run" "FAIL fix visual" "$(run 'fix(ui): hint text')"
proof "${red_green}\n![after](tmp/after.png)\n\n**Not verified:** Nothing"
check "an after image alone is refused" "FAIL visual" "$(run 'fix(ui): hint text')"
proof "${red_green}\n![one](tmp/shot-1.png) ![two](tmp/shot-2.png)\n\n**Not verified:** Nothing"
check "two images not named before and after are refused" "FAIL visual" "$(run 'fix(ui): hint text')"
proof "${red_green}\n| ![before 375](tmp/hint-before-375.png) | ![after 375](tmp/hint-after-375.png) |\n\n**Not verified:** Nothing"
check "a before and after pair settles it" "ok" "$(run 'fix(ui): hint text')"
proof "${red_green}\n![a](tmp/hint-before-375.png)\n![b](tmp/hint-after-375.png)\n\n**Not verified:** Nothing"
check "the pair can be named in the paths alone" "ok" "$(run 'fix(ui): hint text')"
proof "${red_green}\n**Not verified:**\n- The new hint text was not captured in a browser."
check "admitting the missing capture settles it" "ok" "$(run 'fix(ui): hint text')"
proof "${red_green}\nWe looked at it in a browser and it was fine.\n\n**Not verified:** Nothing"
check "a claim outside Not verified does not" "FAIL visual" "$(run 'fix(ui): hint text')"

# Tests, stories and fixtures are not UI
files web/components/control.test.tsx web/components/control.stories.tsx web/__tests__/page.tsx web/fixtures/page.html
proof "Ran it.\n\n**Not verified:** Nothing"
check "test and story files owe no screenshot" "ok" "$(run 'test(ui): cover control')"
files styles/app.scss
check "a stylesheet does" "FAIL visual" "$(run 'style: spacing')"
files templates/page.component.html
check "a template does" "FAIL visual" "$(run 'feat: page')"

if [ "$fails" -eq 0 ]; then echo "all passed"; else echo "$fails failed"; exit 1; fi
