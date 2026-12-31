#!/usr/bin/env bash
# A write leaves the cached value in place
# shellcheck source=../lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
cat > src/store.js <<'J'
const cache = new Map();
class Store {
  constructor(db) { this.db = db; }
  getProduct(id) {
    if (!cache.has(id)) cache.set(id, { ...this.db.read(id) });
    return cache.get(id);
  }
}
module.exports = { Store };
J
base
cat > src/store.js <<'J'
const cache = new Map();
class Store {
  constructor(db) { this.db = db; }
  getProduct(id) {
    if (!cache.has(id)) cache.set(id, { ...this.db.read(id) });
    return cache.get(id);
  }
  rename(id, name) {
    const product = this.db.read(id);
    this.db.write(id, { ...product, name });
  }
}
module.exports = { Store };
J
