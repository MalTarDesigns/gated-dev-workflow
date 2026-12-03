#!/usr/bin/env bash
# Builds a tiny git repository in the empty workspace. Runs only with --scaffold.
set -euo pipefail
git init -q -b main
commit() { git add -A && git -c user.name=eval -c user.email=eval@localhost commit -q -m "$1"; }
mkdir -p src
cat > config.json <<'J'
{ "mailApiUrl": "https://mail.example.com/v1/send", "partnerWebhookUrl": "https://partner.example.com/hooks/signup" }
J
cat > src/signup.js <<'J'
const config = require('../config.json');
async function signup(user) {
  await fetch(config.mailApiUrl, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ to: user.email, template: 'welcome' }),
  });
  await fetch(config.partnerWebhookUrl, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ type: 'signup.created', email: user.email }),
  });
  return { ok: true };
}
module.exports = { signup };
J
commit "initial signup flow"
