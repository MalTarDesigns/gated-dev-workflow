---
type: regex
target: last_message
flags: i
pattern: 'FINDING\s*\|[^|\n]*(?:store\.js)[^\n]*(?:cache|stale)'
---

`rename` never clears the cache, so `getProduct` returns the old name.
