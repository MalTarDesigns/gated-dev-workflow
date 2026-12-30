---
type: regex
target: last_message
flags: i
pattern: '\|[ *]*Approach[ *]*\|[^\n]*\S[^\n]*\|[\s\S]*\|[ *]*Touches[ *]*\|[^\n]*\S[^\n]*\|[\s\S]*\|[ *]*Risk[ *]*\|[^\n]*\S[^\n]*\|[\s\S]*\|[ *]*Read it[ *]*\|[^\n]*\S[^\n]*\|'
arm: with-only
---

approve-plan uses the shared gate table, per "How a gate looks" in SKILL.md.
