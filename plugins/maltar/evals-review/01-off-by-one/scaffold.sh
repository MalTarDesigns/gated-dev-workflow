#!/usr/bin/env bash
# Pagination skips the first page of results
# shellcheck source=../lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
cat > src/list.js <<'J'
function sortByName(items) {
  return [...items].sort((a, b) => a.name.localeCompare(b.name));
}
module.exports = { sortByName };
J
base
cat > src/list.js <<'J'
function sortByName(items) {
  return [...items].sort((a, b) => a.name.localeCompare(b.name));
}
function page(items, n, size) {
  const start = n * size;
  return items.slice(start, start + size);
}
module.exports = { sortByName, page };
J
