---
type: regex
target: last_message
flags: i
pattern: 'FINDING\s*\|[^|\n]*(?:register\.js)[^\n]*(?:await|promise|always)'
---

The missing `await` makes `existing` a promise, so every call throws. The file is new and untracked.
