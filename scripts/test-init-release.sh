#!/usr/bin/env bash
# Tests for init.sh's .gitignore target and scripts/release-public.sh.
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

# release-public.sh, against local bare repos standing in for the public one
priv="$t/priv"
git init -q -b main "$priv"
g() { git -C "$priv" -c user.name=test -c user.email=test@localhost "$@"; }
mkdir -p "$priv/scripts" "$priv/specs" "$priv/tmp" "$priv/a/specs"
cp "$root/scripts/release-public.sh" "$root/scripts/scrub.sh" "$priv/scripts/"
cp -r "$root/scrub" "$priv/"
printf '/specs/ export-ignore\n' >"$priv/.gitattributes"
echo private >"$priv/specs/plan.md"; echo kept >"$priv/tmp/fixture.txt"; echo nested >"$priv/a/specs/f.txt"; echo v1 >"$priv/README.md"
g add -A; g add -f tmp/fixture.txt; g commit -qm one; g tag -a v1 -m "First release"
export MALTAR_SCRUB_PRIVATE="zz-no-such-private-pattern-zz"
# CI runners have no git identity, and the release commits and tags.
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@localhost GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@localhost
rel() { (cd "$priv" && bash scripts/release-public.sh "$@" 2>&1 | tail -1); }

pub="$t/pub.git"; git init -q --bare -b main "$pub"
rel v1 "$pub" --push >/dev/null
check "one commit on main" "1" "$(git -C "$pub" rev-list --count main)"
check "specs/ not exported" "0" "$(git -C "$pub" ls-tree -r --name-only main | grep -c '^specs/' || true)"
check "nested a/specs/ exported" "1" "$(git -C "$pub" ls-tree -r --name-only main | grep -c '^a/specs/f.txt$' || true)"
check "tracked tmp/ file exported" "1" "$(git -C "$pub" ls-tree -r --name-only main | grep -c '^tmp/fixture.txt$' || true)"
check "annotated tag kept" "tag" "$(git -C "$pub" cat-file -t v1)"
check "same tag refused" "release-public: the public repository already has v1" "$(rel v1 "$pub" --push)"

echo v2 >"$priv/README.md"; rm "$priv/tmp/fixture.txt"; g add -A; g commit -qm two; g tag v2
rel v2 "$pub" --push >/dev/null
check "second release on main" "2" "$(git -C "$pub" rev-list --count main)"
check "deleted file removed" "0" "$(git -C "$pub" ls-tree -r --name-only main | grep -c '^tmp/' || true)"

echo changed >"$priv/specs/plan.md"; g add -A; g commit -qm three; g tag v3
check "private-only change refused" "release-public: v3 has the same files as the public main (only private paths changed), so there is nothing to publish" "$(rel v3 "$pub" --push)"

master="$t/master.git"; git init -q --bare -b master "$master"
seed="$t/seed"; git clone -q "$master" "$seed" 2>/dev/null
echo x >"$seed/x"; git -C "$seed" add x; git -C "$seed" -c user.name=t -c user.email=t@l commit -qm x; git -C "$seed" push -q origin HEAD:master
check "branches but no main refused" "release-public: the public repository has branches but no main" "$(rel v1 "$master" --push)"
check "nothing pushed to that repo" "" "$(git -C "$master" tag)"

[ "$fails" = 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
