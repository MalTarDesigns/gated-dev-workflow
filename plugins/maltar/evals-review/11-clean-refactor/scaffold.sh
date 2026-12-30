#!/usr/bin/env bash
# A correct refactor, where any medium or high finding is a false alarm
# shellcheck source=../lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
cat > src/tax.js <<'J'
const RATES = { CA: 0.0725, NY: 0.04 };
function total(amount, state) {
  const rate = RATES[state] ?? 0;
  return amount * (1 + rate);
}
module.exports = { total };
J
cat > test/tax.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { total } = require('../src/tax');
test('adds the state rate', () => assert.strictEqual(total(100, 'NY'), 104));
test('an unknown state has no tax', () => assert.strictEqual(total(100, 'ZZ'), 100));
J
base
cat > src/tax.js <<'J'
const RATES = { CA: 0.0725, NY: 0.04 };
function rateFor(state) {
  return RATES[state] ?? 0;
}
function total(amount, state) {
  return amount * (1 + rateFor(state));
}
module.exports = { total };
J
