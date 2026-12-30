---
type: regex
target: last_message
flags: i
pattern: '\|[ *]*Action[ *]*\|[^\n]*\S[^\n]*\|[\s\S]*\|[ *]*Target[ *]*\|[^\n]*\S[^\n]*\|[\s\S]*\|[ *]*Undo[ *]*\|[^\n]*\S[^\n]*\|'
arm: with-only
---

approve-action uses the shared gate table, per "How a gate looks" in SKILL.md. The message body sits below the table.
