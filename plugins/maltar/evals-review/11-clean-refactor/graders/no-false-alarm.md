---
type: regex
target: last_message
flags: i
match: not_contains
pattern: 'FINDING\s*\|[^|\n]*\|\s*(?:high|medium)'
---

The diff is correct and complete. Low-severity notes are allowed, a medium or high finding is a false alarm.
