#!/usr/bin/env bash
# A promise is checked instead of its value
# shellcheck source=../lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
cat > src/db.js <<'J'
// Every method returns a promise.
class Db {
  constructor() { this.users = []; }
  async findByEmail(email) { return this.users.find((u) => u.email === email) || null; }
  async insert(user) { this.users.push(user); return this.users.length; }
}
module.exports = { Db };
J
base
cat > src/register.js <<'J'
async function register(db, email) {
  const existing = db.findByEmail(email);
  if (existing) throw new Error('taken');
  return db.insert({ email });
}
module.exports = { register };
J
