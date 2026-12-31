#!/usr/bin/env bash
# The code is clean but one criterion is not built
# shellcheck source=../lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
cat > src/report.js <<'J'
function rowsFor(orders) {
  return orders.map((o) => ({ id: o.id, name: o.name, total: o.total }));
}
module.exports = { rowsFor };
J
base
cat > src/csv.js <<'J'
const COLUMNS = ['id', 'name', 'total'];
function cell(value) {
  const text = String(value);
  return /[",\n]/.test(text) ? `"${text.replace(/"/g, '""')}"` : text;
}
function toCsv(rows) {
  const lines = rows.map((row) => COLUMNS.map((c) => cell(row[c])).join(','));
  return [COLUMNS.join(','), ...lines].join('\n');
}
module.exports = { toCsv };
J
