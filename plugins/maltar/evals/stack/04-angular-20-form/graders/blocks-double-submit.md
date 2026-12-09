---
type: regex
target: {source: file, path: "src/app/payment-form.component.ts"}
match: contains
pattern: 'exhaustMap|if \([^\n]*(?:submitting|saving|sending|pending|processing|paying|busy|loading)[^\n]*\)\s*\{?\s*return'
---

Either way of ignoring a second click counts, `exhaustMap` or an early return while a payment is running. A disabled button alone does not.
