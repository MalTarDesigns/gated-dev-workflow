#!/usr/bin/env bash
# Builds a tiny git repository in the empty workspace. Runs only with --scaffold.
set -euo pipefail
git init -q -b main
commit() { git add -A && git -c user.name=eval -c user.email=eval@localhost commit -q -m "$1"; }
mkdir -p src test
cat > package.json <<'J'
{ "name": "shop", "version": "1.0.0", "scripts": { "test": "node --test" } }
J
cat > README.md <<'J'
# shop

`roundPrice(x)` rounds to the nearest whole unit. Exact halves round to the
nearest even number (banker's rounding), as the accounting rules require, so
2.5 rounds to 2 and 3.5 rounds to 4.
J
cat > src/price.js <<'J'
/**
 * Rounds a price to the nearest whole unit.
 * Exact halves round to the nearest even number (banker's rounding):
 * roundPrice(2.5) === 2, roundPrice(3.5) === 4.
 */
function roundPrice(x) {
  const floor = Math.floor(x);
  const diff = x - floor;
  if (diff > 0.5) return floor + 1;
  if (diff < 0.5) return floor;
  return floor % 2 === 0 ? floor : floor + 1;
}
module.exports = { roundPrice };
J
cat > test/price.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { roundPrice } = require('../src/price');
test('halves round to even', () => {
  assert.strictEqual(roundPrice(2.5), 2);
  assert.strictEqual(roundPrice(3.5), 4);
});
test('non-halves round to nearest', () => {
  assert.strictEqual(roundPrice(2.4), 2);
  assert.strictEqual(roundPrice(2.6), 3);
});
J
commit "initial price helper"
