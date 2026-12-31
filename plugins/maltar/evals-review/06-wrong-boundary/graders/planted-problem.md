---
type: regex
target: last_message
flags: i
pattern: 'FINDING\s*\|[^|\n]*(?:pricing\.js)[^\n]*(?:>= ?10|exactly 10|10 items|boundary|more than 10)'
---

`>= 10` discounts an order of exactly 10 items.
