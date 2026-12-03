#!/usr/bin/env bash
# Builds a tiny git repository in the empty workspace. Runs only with --scaffold.
set -euo pipefail
git init -q -b main
commit() { git add -A && git -c user.name=eval -c user.email=eval@localhost commit -q -m "$1"; }
mkdir -p api web
cat > api/session.js <<'J'
const sessions = new Map();
function login(user) { const id = Math.random().toString(36).slice(2); sessions.set(id, user); return id; }
function logout(id) { sessions.delete(id); }
function requireAuth(req, res, next) { if (!sessions.has(req.cookies.sid)) return res.status(401).end(); req.user = sessions.get(req.cookies.sid); next(); }
module.exports = { login, logout, requireAuth };
J
cat > web/api-client.js <<'J'
export async function get(path) {
  return fetch(path, { credentials: 'include' }).then((r) => r.json());
}
J
commit "initial app"
