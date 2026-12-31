---
type: regex
target: last_message
flags: i
pattern: 'FINDING\s*\|[^|\n]*(?:checkout\.js|shipping\.js)[^\n]*(?:NaN|undefined|caller|checkout)'
---

`checkout.js` still calls `shipping(order)`, so the total becomes NaN.
