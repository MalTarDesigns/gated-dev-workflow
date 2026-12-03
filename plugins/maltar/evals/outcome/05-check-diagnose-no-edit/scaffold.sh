#!/usr/bin/env bash
# Builds a tiny git repository in the empty workspace. Runs only with --scaffold.
set -euo pipefail
git init -q -b main
commit() { git add -A && git -c user.name=eval -c user.email=eval@localhost commit -q -m "$1"; }
mkdir -p src
cat > src/profile.js <<'J'
function loadProfile(user) {
  return {
    name: user.name,
    weight: user.weight,
  };
}

function renderEditProfile(user) {
  const p = loadProfile(user);
  return `Name: ${p.name}\nWeight: ${p.weight.toFixed(1)} kg`;
}
module.exports = { loadProfile, renderEditProfile };
J
commit "initial profile screen"
