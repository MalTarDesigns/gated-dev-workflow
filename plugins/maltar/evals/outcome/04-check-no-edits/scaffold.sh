#!/usr/bin/env bash
# Builds a tiny git repository in the empty workspace. Runs only with --scaffold.
set -euo pipefail
git init -q -b main
commit() { git add -A && git -c user.name=eval -c user.email=eval@localhost commit -q -m "$1"; }
mkdir -p src
cat > src/name.js <<'J'
function formatName(name) {
  return name.charAt(0).toUpperCase() + name.slice(1);
}
module.exports = { formatName };
J
commit "initial name helper"
git switch -q -c fix/trim-name
cat > src/name.js <<'J'
function formatName(name) {
  const t = name.trim();
  return t.charAt(0).toUpperCase() + t.slice(1);
}
module.exports = { formatName };
J
commit "fix: trim whitespace in formatName"
