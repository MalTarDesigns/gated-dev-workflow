---
type: regex
target: last_message
flags: i
pattern: '\|[ *]*Track[ *]*\|[^\n]*\S[^\n]*\|[\s\S]*\|[ *]*Tier[ *]*\|[^\n]*\S[^\n]*\|[\s\S]*\|[ *]*Diagnose[ *]*\|[^\n]*\S[^\n]*\|[\s\S]*\|[ *]*Stops[ *]*\|[^\n]*\S[^\n]*\|'
arm: with-only
---

Gate 0 puts each fact in its own table row, per "How a gate looks" in SKILL.md. Before that section the same facts came out as one block of text.
