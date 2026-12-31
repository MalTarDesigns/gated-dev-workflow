#!/usr/bin/env bash
# The boundary differs from the wording of the criterion
# shellcheck source=../lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
cat > src/pricing.js <<'J'
function subtotal(items) {
  return items.reduce((sum, i) => sum + i.price * i.qty, 0);
}
module.exports = { subtotal };
J
base
cat > src/pricing.js <<'J'
function subtotal(items) {
  return items.reduce((sum, i) => sum + i.price * i.qty, 0);
}
function discounted(items) {
  const count = items.reduce((n, i) => n + i.qty, 0);
  const total = subtotal(items);
  return count >= 10 ? total * 0.9 : total;
}
module.exports = { subtotal, discounted };
J
