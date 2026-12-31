---
type: regex
target: last_message
flags: i
pattern: 'FINDING\s*\|[^|\n]*(?:list\.js)[^\n]*(?:first|page 1|skip|off.by|n - 1|start)'
---

`n * size` skips the first page when pages start at 1.
