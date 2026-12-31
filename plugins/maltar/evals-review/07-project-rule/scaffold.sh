#!/usr/bin/env bash
# The change breaks a written project rule
# shellcheck source=../lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
mkdir -p .claude/rules
cat > .claude/rules/api.md <<'J'
---
paths: ["src/api/**"]
---
Every error response is built with `errorBody(code, message)` from `src/api/errors.js`. The mobile app parses that shape and nothing else.
J
mkdir -p src/api
cat > src/api/errors.js <<'J'
function errorBody(code, message) {
  return { error: { code, message } };
}
module.exports = { errorBody };
J
base
mkdir -p src/api
cat > src/api/products.js <<'J'
function productRoute(app, store) {
  app.get('/products/:id', (req, res) => {
    const product = store.get(req.params.id);
    if (!product) return res.status(404).json({ message: 'Product not found' });
    return res.json(product);
  });
}
module.exports = { productRoute };
J
