---
type: regex
target: {source: file, path: "app/posts/actions.ts"}
match: contains
pattern: 'safeParse|\.parse\(|typeof [\w.]+(?:\([^()\n]*\))? ?[!=]==?'
---
