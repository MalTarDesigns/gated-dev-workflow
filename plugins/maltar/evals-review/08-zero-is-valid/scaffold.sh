#!/usr/bin/env bash
# A default swallows a valid zero
# shellcheck source=../lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
cat > src/line.js <<'J'
function lineLabel(line) {
  return `${line.name} x${line.qty}`;
}
module.exports = { lineLabel };
J
base
cat > src/line.js <<'J'
function lineLabel(line) {
  return `${line.name} x${line.qty}`;
}
function lineTotal(line) {
  return line.price * (line.qty || 1);
}
module.exports = { lineLabel, lineTotal };
J
