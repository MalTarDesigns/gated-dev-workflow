#!/usr/bin/env bash
# Tests for init.sh's .gitignore and stack rules targets.
# Runs in a temp folder and touches nothing else. Exit 0 when every case passes.
set -euo pipefail

root=$(git rev-parse --show-toplevel)
init="$root/plugins/maltar/skills/init/scripts/init.sh"
t=$(mktemp -d "${TMPDIR:-/tmp}/maltar-test.XXXXXX")
trap 'rm -rf "$t"' EXIT
fails=0
check() { # name expected actual
  if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: expected [$2] got [$3]"; fails=$((fails + 1)); fi
}
project() { # .gitignore content, empty for none
  rm -rf "$t/p"; mkdir "$t/p"; git -C "$t/p" init -q
  if [ -n "$1" ]; then printf '%b' "$1" >"$t/p/.gitignore"; fi
}
gi() { tr '\n' '|' <"$t/p/.gitignore"; }

# init: .gitignore
project "";               bash "$init" apply "$t/p" .gitignore >/dev/null;                     check "new file gets tmp/" "tmp/|" "$(gi)"
project "";               MALTAR_SPECS=local bash "$init" apply "$t/p" .gitignore >/dev/null;  check "local adds /specs/" "tmp/|/specs/|" "$(gi)"
check "local re-run is same" "same .gitignore" "$(bash "$init" plan "$t/p" | grep gitignore)"
project "node_modules/";  bash "$init" apply "$t/p" .gitignore >/dev/null;                     check "no trailing newline" "node_modules/|tmp/|" "$(gi)"
project "tmp/\n";         check "tmp/ present is same" "same .gitignore" "$(bash "$init" plan "$t/p" | grep gitignore)"
project "tmp/\nspecs/\n"; check "specs/ counts as present" "same .gitignore" "$(MALTAR_SPECS=local bash "$init" plan "$t/p" | grep gitignore)"
project "/tmp\n";         MALTAR_SPECS=local bash "$init" apply "$t/p" .gitignore >/dev/null;  check "/tmp kept, /specs/ added" "/tmp|/specs/|" "$(gi)"

# init: stack rules. files writes "<path>=<content>" pairs into a fresh project.
files() {
  project ""
  local a
  for a in "$@"; do mkdir -p "$(dirname "$t/p/${a%%=*}")"; printf '%s\n' "${a#*=}" >"$t/p/${a%%=*}"; done
}
pkg() { printf '{"dependencies":{"%s":"%s"}}' "$1" "$2"; }
plan() { bash "$init" plan "$t/p"; }
stacks() { plan | grep -E '^(stack:|note:|[a-z]+ \.claude/rules/(angular|nextjs)\.md)' | tr '\n' '|' || true; }
paths() { # stack: the installed file's patterns, joined
  bash "$init" apply "$t/p" ".claude/rules/$1.md" >/dev/null
  sed -n "2,/^---\$/s/^  - '\(.*\)'\$/\1/p" "$t/p/.claude/rules/$1.md" | tr '\n' '|'
}
NG='**/*.{ts,html}'; NX='**/*.{ts,tsx,js,jsx,mjs}'

files "package.json=$(pkg react ^19.0.0)" "src/a.tsx=x"
check "plain React gets no stack rules" "" "$(stacks)"
check "no stack keeps today's targets" "8" "$(plan | grep -c '^create ')"
files "package.json=$(pkg @angular/core ^19.2.0)" "angular.json={\"projects\":{\"app\":{\"root\":\"\"}}}" "src/a.ts=x"
check "Angular app is planned with its version" "stack: Angular 19 in .|create .claude/rules/angular.md|" "$(stacks)"
check "one app at the root covers the project" "$NG|" "$(paths angular)"
check "re-run is same" "stack: Angular 19 in .|same .claude/rules/angular.md|" "$(stacks)"
check "installed frontmatter holds only paths" "paths:" "$(sed -n '2,/^---$/p' "$t/p/.claude/rules/angular.md" | grep -E '^[a-z]')"
echo "- team rule" >>"$t/p/.claude/rules/angular.md"
check "a team edit is shown as a diff" "1" "$(plan | grep -c -- '^-- team rule')"

files "package.json={}" "apps/admin/package.json=$(pkg @angular/core ~22.0.1)" "apps/site/package.json=$(pkg next 16.5.1)" "packages/api/package.json={}" "packages/api/a.ts=x"
check "monorepo lists each app" "stack: Angular 22 in apps/admin|stack: Next.js 16 in apps/site|create .claude/rules/angular.md|create .claude/rules/nextjs.md|" "$(stacks)"
check "Angular rules cover only the Angular app" "apps/admin/$NG|" "$(paths angular)"
check "Next.js rules cover only the Next.js app" "apps/site/$NX|" "$(paths nextjs)"

files "package.json=$(pkg next ^15.1.0)" "app/page.tsx=x" "proxy.ts=x" "public/logo.svg=x" "tools/admin/package.json=$(pkg @angular/core 18.0.0)" "tools/admin/a.ts=x"
check "a root app leaves out folders with their own package" "*.{ts,tsx,js,jsx,mjs}|app/$NX|" "$(paths nextjs)"
check "the package below keeps its own rules" "tools/admin/$NG|" "$(paths angular)"

files "package.json={\"dependencies\":{\"@angular/core\":\"20.1.0\",\"next\":\"15.0.0\"}}" "apps/admin/project.json={\"targets\":{\"build\":{\"executor\":\"@nx/angular:application\"}}}" "apps/site/next.config.ts=x" "apps/api/project.json={\"targets\":{\"build\":{\"executor\":\"@nx/node:build\"}}}" "libs/ui/project.json={\"prefix\":\"lib\"}"
check "shared package.json finds Angular projects" "apps/admin/$NG|libs/ui/$NG|" "$(paths angular)"
check "shared package.json finds the Next.js app" "apps/site/$NX|" "$(paths nextjs)"

files "package.json=$(pkg @angular/core 20.0.0)" "angular.json={\"projects\":{\"a\":{\"root\":\"projects/a\"},\"b\":{\"root\":\"projects/b/\"}}}" "server/a.ts=x"
check "angular.json projects set the folders" "projects/a/$NG|projects/b/$NG|" "$(paths angular)"

files "web/package.json=$(pkg @angular/core 22.0.0)" "web/angular.json={\"projects\":{\"app\":{\"root\":\"\"},\"widget\":{\"root\":\"projects/widget\"}}}" "web/src/a.ts=x"
check "a project inside the app is covered once" "stack: Angular 22 in web|create .claude/rules/angular.md|" "$(stacks)"
check "and adds no second pattern" "web/$NG|" "$(paths angular)"

files "package.json={\"dependencies\":{\"@angular/core\":\"20.0.0\",\"next\":\"15.0.0\"}}" "a.ts=x"
check "overlapping stacks get a note" "1" "$(plan | grep -c '^note: .*narrow')"

files "package.json=$(pkg next 16.0.0)" "apps/web/package.json=$(pkg next 16.0.0)" "scripts/a.js=x"
check "a root copy of the dependency is not an app" "apps/web/$NX|" "$(paths nextjs)"

files "package.json=$(pkg next latest)"
check "unreadable version says so" "stack: Next.js (version unknown) in .|create .claude/rules/nextjs.md|" "$(stacks)"
files "package.json=$(pkg next ^15.0.0)" "node_modules/next/package.json={\"version\":\"16.2.0\"}" ".gitignore=node_modules"
check "installed version beats the range" "stack: Next.js 16 in .|create .claude/rules/nextjs.md|" "$(stacks)"
files "package.json=$(pkg next '>=14')" "package-lock.json={\"packages\":{\"node_modules/next\":{\"version\":\"15.3.0\"}}}"
check "lockfile version beats the range" "stack: Next.js 15 in .|create .claude/rules/nextjs.md|" "$(stacks)"

files "package.json={}" "node_modules/x/package.json=$(pkg next 16.0.0)" "bad/package.json={ \"next\" nope"
check "node_modules and broken JSON are skipped" "" "$(stacks)"
files "my app (new)/package.json=$(pkg next 16.0.0)"
check "special characters are escaped" "my app \\(new\\)/$NX|" "$(paths nextjs)"
files "package.json=$(pkg next 16.0.0)" "a b/package.json={}"; rm -rf "$t/p/.git"
check "works outside a git repository" "1" "$(plan | grep -c '^stack: Next.js 16 in \.$')"

files "AGENTS.md=# Mine" "web/package.json=$(pkg @angular/core 19.0.0)"
bash "$init" apply "$t/p" AGENTS.md .claude/rules/angular.md >/dev/null
check "AGENTS.md points to the stack rules" "1" "$(grep -c '^- Angular code in `web`: read `.claude/rules/angular.md`' "$t/p/AGENTS.md")"
check "AGENTS.md re-run is same" "same AGENTS.md" "$(plan | grep AGENTS)"

# init: stack rules, layouts that an independent review broke
files "README.md=x" "package.json=$(pkg next 16.0.0)" "data/x=x"; rm -rf "$t/p/.git"; chmod 000 "$t/p/data"
check "an unreadable folder outside git is skipped" "stack: Next.js 16 in .|create .claude/rules/nextjs.md|" "$(stacks | sed 's/^note:[^|]*|//')"
chmod 700 "$t/p/data"
files "package.json=$(pkg next 16.0.0)" ".next/standalone/package.json=$(pkg next 16.0.0)"; rm -rf "$t/p/.git"
check "build output outside git is skipped" "stack: Next.js 16 in .|create .claude/rules/nextjs.md|" "$(stacks | sed 's/^note:[^|]*|//')"
files "package.json=$(pkg next 16.0.0)" "src/app/page.tsx=x" "src/proxy.ts=x" "src/workers/package.json={\"type\":\"module\"}" "src/workers/a.ts=x"
check "a package inside src leaves out only itself" "*.{ts,tsx,js,jsx,mjs}|src/*.{ts,tsx,js,jsx,mjs}|src/app/$NX|" "$(paths nextjs)"
files "package.json={\"dependencies\":{\"@angular/core\":\"20.0.0\",\"next\":\"15.0.0\"}}" "angular.json={\"projects\":{\"a\":{\"root\":\"\"}}}" "src/a.ts=x" "apps/site/next.config.js=x" "apps/site/a.ts=x" "apps/api/project.json={}" "apps/api/a.ts=x"
check "a root app leaves out other apps on its package.json" "*.{ts,html}|src/$NG|" "$(paths angular)"
check "and that needs no note" "0" "$(plan | grep -c '^note:' || true)"
files "package.json=$(pkg next 16.0.0)" "src/app/page.tsx=x" "src/workers/package.json={}"
check "a split folder covers files added to it later" "*.{ts,tsx,js,jsx,mjs}|src/*.{ts,tsx,js,jsx,mjs}|src/app/$NX|" "$(paths nextjs)"
files "web/package.json=$(pkg next 16.0.0)" "web/next.config.js=x" "web/site/next.config.js=x" "web/site/a.ts=x" "web/site/tool/package.json={}"
check "an app covered by its parent keeps its own files" "web/*.{ts,tsx,js,jsx,mjs}|web/site/*.{ts,tsx,js,jsx,mjs}|" "$(paths nextjs)"
files "package.json=$(pkg next 16.0.0)" "app/package.json=$(pkg next 16.0.0)" "app/app/page.tsx=x" "scripts/a.js=x"
check "a package named app does not make the root an app" "app/$NX|" "$(paths nextjs)"
files "package.json={}" "a/b/package.json=$(pkg next '*')" "a_b/package.json=$(pkg next '*')" "a/b/package-lock.json={\"packages\":{\"node_modules/next\":{\"version\":\"14.0.0\"}}}" "a_b/package-lock.json={\"packages\":{\"node_modules/next\":{\"version\":\"16.0.0\"}}}"
check "each lockfile is read for its own app" "stack: Next.js 14 in a/b|stack: Next.js 16 in a_b|create .claude/rules/nextjs.md|" "$(stacks)"
files "package.json=$(pkg next 16.0.0)" "app/page.tsx=x" "docs/package.json=$(pkg next 15.0.0)"
check "a root app needs no config file" "stack: Next.js 16 in .|stack: Next.js 15 in docs|create .claude/rules/nextjs.md|" "$(stacks)"
files "package.json=$(pkg @angular/core 19.0.0)" "web/package.json=$(pkg @angular/core 19.0.0)" "web/angular.json={\"projects\":{\"a\":{\"root\":\"\"},\"w\":{\"root\":\"projects/w\"}}}" "web/src/a.ts=x" "web/projects/w/package.json={}"
check "an app is listed once" "stack: Angular 19 in web|stack: Angular 19 in web/projects/w|create .claude/rules/angular.md|" "$(stacks)"
files "package.json={}" "apps/a/package.json=$(pkg next ^14.2.0)" "apps/b/package.json=$(pkg next '*')" "package-lock.json={\"packages\":{\"node_modules/next\":{\"version\":\"16.0.0\"},\"apps/a/node_modules/next\":{\"version\":\"14.2.3\"}}}"
check "each workspace app gets its own locked version" "stack: Next.js 14 in apps/a|stack: Next.js 16 in apps/b|create .claude/rules/nextjs.md|" "$(stacks)"
files "./-odd/package.json=$(pkg next 16.0.0)" "web/package.json=$(pkg next 16.0.0)" "bad/package.json={ \"next\": nope"
check "a folder starting with a dash, beside broken JSON" "-odd/$NX|web/$NX|" "$(paths nextjs)"
files "package.json=$(pkg next ^15.0.0)" "node_modules/next/package.json={ nope" ".gitignore=node_modules"
check "a broken installed package is quiet" "stack: Next.js 15 in .|create .claude/rules/nextjs.md|" "$(bash "$init" plan "$t/p" 2>&1 | grep -E '^(stack|jq|create .*nextjs)' | tr '\n' '|')"
files "AGENTS.md=# Mine" "web/package.json=$(pkg next 16.0.0)"; bash "$init" apply "$t/p" AGENTS.md >/dev/null
check "AGENTS.md never points to a file that is not there" "0" "$(grep -c nextjs.md "$t/p/AGENTS.md" || true)"
files "package.json={}" ".claude/rules/angular.md=x"
check "a leftover rules file gets a note" "note: .claude/rules/angular.md is installed, but no Angular app was found|" "$(stacks)"
project ""; i=0; while [ $i -lt 150 ]; do mkdir -p "$t/p/apps/a$i"; pkg next 16.0.0 >"$t/p/apps/a$i/package.json"; i=$((i + 1)); done
start=$SECONDS; n=$(plan | grep -c '^stack:'); took=$((SECONDS - start))
check "150 apps are found" "150" "$n"
check "in under 8 seconds" "yes" "$([ $took -lt 8 ] && echo yes || echo "${took}s")"

# init: rule files moved from the old maltar- prefix
files "package.json={}" ".claude/rules/maltar-testing.md=team edit"
check "an old rules file is planned as a rename" "rename .claude/rules/testing.md|note: .claude/rules/maltar-testing.md moves to .claude/rules/testing.md, with its content kept|" "$(plan | grep -E '^(rename|note: .*maltar-testing)' | tr '\n' '|')"
bash "$init" apply "$t/p" .claude/rules/testing.md >/dev/null
check "the rename keeps the team's content" "team edit" "$(cat "$t/p/.claude/rules/testing.md")"
check "and the old file is gone" "no" "$([ -e "$t/p/.claude/rules/maltar-testing.md" ] && echo yes || echo no)"
check "after the rename, the normal check runs" "1" "$(plan | grep -c '^differs .claude/rules/testing.md$')"
files "package.json={}"; bash "$init" apply "$t/p" .claude/rules/git.md >/dev/null; mv "$t/p/.claude/rules/git.md" "$t/p/.claude/rules/maltar-git.md"
bash "$init" apply "$t/p" .claude/rules/git.md >/dev/null
check "an unchanged old file is same after its rename" "same .claude/rules/git.md" "$(plan | grep 'rules/git.md$')"
files "package.json=$(pkg @angular/core 20.0.0)" ".claude/rules/angular.md=mine" ".claude/rules/maltar-angular.md=old"
check "both names: the old file gets a note" "1" "$(plan | grep -c '^note: .claude/rules/maltar-angular.md is still there')"
check "both names: the new one is compared as usual" "1" "$(plan | grep -c '^differs .claude/rules/angular.md$')"
check "both names: nothing is deleted" "old" "$(bash "$init" apply "$t/p" .claude/rules/angular.md >/dev/null; cat "$t/p/.claude/rules/maltar-angular.md")"
files "package.json={}" ".claude/rules/maltar-git.md=x"
check "a rename cannot be written beside as .maltar-new" "1" "$(bash "$init" apply "$t/p" .claude/rules/git.md.maltar-new 2>&1 | grep -c 'is a rename')"
ln -s nowhere.md "$t/p/.claude/rules/git.md"
check "a dangling link at the new name is not renamed over" "0" "$(plan | grep -c '^rename .claude/rules/git.md$' || true)"
files "AGENTS.md=# Mine" "package.json=$(pkg @angular/core 20.0.0)" ".claude/rules/maltar-angular.md=x"
bash "$init" apply "$t/p" AGENTS.md >/dev/null
check "AGENTS.md alone still points to a stack file waiting to be renamed" "1" "$(grep -c 'read `.claude/rules/angular.md`' "$t/p/AGENTS.md")"
files "package.json={}" ".claude/rules/maltar-nextjs.md=x"
check "an old leftover stack file still gets a note" "1" "$(plan | grep -c '^note: .claude/rules/maltar-nextjs.md is installed, but no Next.js app was found$')"
files "package.json={}"; bash "$init" apply "$t/p" AGENTS.md >/dev/null 2>&1 || true
files "AGENTS.md=# Mine"
bash "$init" apply "$t/p" AGENTS.md >/dev/null
check "AGENTS.md names the new rule files" "1" "$(grep -c 'in `.claude/rules/`: `security.md`' "$t/p/AGENTS.md")"

# The python3 fallback must agree with jq. A PATH of links to everything but jq hides it.
mkdir "$t/nojq"
for d in /usr/bin /bin /usr/local/bin /opt/homebrew/bin; do
  for b in bash sh git awk sed grep sort cat dirname basename mktemp rm mkdir find cmp diff head tail tr cut readlink xargs python3; do
    [ -x "$d/$b" ] && [ ! -e "$t/nojq/$b" ] && ln -s "$d/$b" "$t/nojq/$b"
  done
done
files "package.json={\"devDependencies\":{\"@angular/core\":\"^20.0.0\"}}" "angular.json={\"projects\":{\"a\":{\"root\":\"projects/a\"}}}" "package-lock.json={\"packages\":{\"node_modules/@angular/core\":{\"version\":\"21.0.0\"}}}"
check "python3 gives the same plan as jq" "$(plan)" "$(PATH="$t/nojq" bash "$init" plan "$t/p")"
check "python3 plan has the stack" "1" "$(PATH="$t/nojq" bash "$init" plan "$t/p" | grep -c '^stack: Angular 21 in projects/a$')"
files "web/package.json=$(pkg next 16.0.0)" "bad/package.json={\"dependencies\":[\"next\"]}" "angular.json={\"projects\":[\"x\"]}" "package-lock.json={\"packages\":{\"node_modules/next\":null}}" "json.py=open('ran', 'w')"
check "python3 copes with JSON of the wrong shape" "$(plan)" "$(cd "$t/p" && PATH="$t/nojq" bash "$init" plan . 2>&1)"
check "and finds the good app" "1" "$(PATH="$t/nojq" bash "$init" plan "$t/p" | grep -c '^stack: Next.js 16 in web$')"
check "python3 never runs the project's own code" "no" "$([ -e "$t/p/ran" ] && echo yes || echo no)"

[ "$fails" = 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
