#!/usr/bin/env bash
# A changed signature breaks a caller outside the diff
# shellcheck source=../lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
cat > src/shipping.js <<'J'
function shipping(order) {
  return order.weight * 2;
}
module.exports = { shipping };
J
cat > src/checkout.js <<'J'
const { shipping } = require('./shipping');
function checkoutTotal(order) {
  return order.subtotal + shipping(order);
}
module.exports = { checkoutTotal };
J
base
cat > src/shipping.js <<'J'
const SURCHARGE = { domestic: 0, intl: 10 };
function shipping(order, region) {
  return order.weight * 2 + SURCHARGE[region];
}
module.exports = { shipping };
J
