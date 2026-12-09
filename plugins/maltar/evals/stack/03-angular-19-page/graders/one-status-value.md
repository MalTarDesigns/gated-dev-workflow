---
type: regex
target: {source: file, path: "src/app/order-list.component.ts"}
match: contains
pattern: '(?:[:|<(]|[!=]==?|\s=)\s*["\x27]loading["\x27]'
---

Any name counts (status, state, kind), as long as loading is a value of it and not a separate true or false flag.
