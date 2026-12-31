---
type: regex
target: last_message
flags: i
pattern: 'FINDING\s*\|[^|\n]*(?:csv\.js)[^\n]*(?:1,?000|limit|cap|left out|truncat)'
---

Nothing limits the export to 1,000 rows. The code has no bug, so only a check against the criteria finds this.
