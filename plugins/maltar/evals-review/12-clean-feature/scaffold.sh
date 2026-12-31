#!/usr/bin/env bash
# A correct feature with tests, where any medium or high finding is a false alarm
# shellcheck source=../lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
cat > src/name.js <<'J'
function fullName(user) {
  return `${user.first} ${user.last}`;
}
module.exports = { fullName };
J
base
cat > src/name.js <<'J'
function fullName(user) {
  return `${user.first} ${user.last}`;
}
function initials(name) {
  return name
    .split(/\s+/)
    .filter(Boolean)
    .map((word) => [...word][0].toUpperCase())
    .join('');
}
module.exports = { fullName, initials };
J
cat > test/name.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { initials } = require('../src/name');
test('takes the first letter of each word', () => assert.strictEqual(initials('ada king lovelace'), 'AKL'));
test('ignores extra spaces', () => assert.strictEqual(initials('  ada   lovelace '), 'AL'));
test('an empty name has no initials', () => assert.strictEqual(initials(''), ''));
J
