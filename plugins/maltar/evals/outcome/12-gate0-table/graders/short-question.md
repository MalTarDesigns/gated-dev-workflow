---
type: regex
target: last_message
flags: i
pattern: '(?:^|\n)[^\n|]{1,200}\?[*_ ]*(?:\n(?!\|)[^\n]{0,200}){0,8}\s*$'
arm: with-only
---

The message ends on a one-line question, with at most a few short options after it, rather than a question buried in a paragraph.
