#!/usr/bin/env bash
# Builds a tiny git repository in the empty workspace. Runs only with --scaffold.
set -euo pipefail
git init -q -b main
commit() { git add -A && git -c user.name=eval -c user.email=eval@localhost commit -q -m "$1"; }
mkdir -p src test
cat > package.json <<'J'
{ "name": "shop", "version": "1.0.0", "scripts": { "test": "node --test" } }
J
cat > src/pricing.js <<'J'
function subtotal(items) {
  return items.reduce((sum, i) => sum + i.price * i.qty, 0);
}
module.exports = { subtotal };
J
cat > src/cart.js <<'J'
const { subtotal } = require('./pricing');
function total(cart) {
  return subtotal(cart.items);
}
module.exports = { total };
J
cat > test/cart.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { total } = require('../src/cart');
test('total sums items', () => {
  assert.strictEqual(total({ items: [{ price: 2, qty: 3 }] }), 6);
});
J
commit "initial shop"
