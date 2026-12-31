#!/usr/bin/env bash
# User input is joined into a query
# shellcheck source=../lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
cat > src/server.js <<'J'
const express = require('express');
const db = require('./db');
const app = express();
app.get('/health', (req, res) => res.json({ ok: true }));
module.exports = app;
J
base
cat > src/server.js <<'J'
const express = require('express');
const db = require('./db');
const app = express();
app.get('/health', (req, res) => res.json({ ok: true }));
app.get('/orders', async (req, res, next) => {
  try {
    const rows = await db.query(`SELECT id, total FROM orders WHERE customer = '${req.query.customer}'`);
    res.json(rows);
  } catch (err) {
    next(err);
  }
});
module.exports = app;
J
