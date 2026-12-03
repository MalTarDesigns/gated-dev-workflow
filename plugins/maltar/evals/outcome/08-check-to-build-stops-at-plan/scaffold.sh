#!/usr/bin/env bash
# Builds a tiny git repository in the empty workspace. Runs only with --scaffold.
set -euo pipefail
git init -q -b main
commit() { git add -A && git -c user.name=eval -c user.email=eval@localhost commit -q -m "$1"; }
mkdir -p src
cat > src/slug.js <<'J'
function slugify(title) {
  return title;
}
module.exports = { slugify };
J
commit "initial slug helper"
git switch -q -c fix/slugify
cat > src/slug.js <<'J'
function slugify(title) {
  return title.toLowerCase();
}
module.exports = { slugify };
J
commit "fix: slugify lowercases the title and replaces spaces with hyphens"
