#!/usr/bin/env bash
# Builds a tiny git repository in the empty workspace. Runs only with --scaffold.
set -euo pipefail
git init -q -b main
commit() { git add -A && git -c user.name=eval -c user.email=eval@localhost commit -q -m "$1"; }
mkdir -p src
cat > src/users.js <<'J'
function getUser(id) { return { id }; }
module.exports = { getUser };
J
cat > src/a.js <<'J'
const { getUser } = require('./users');
module.exports = () => getUser(1);
J
cat > src/b.js <<'J'
const { getUser } = require('./users');
module.exports = () => getUser(2);
J
commit "initial users"
