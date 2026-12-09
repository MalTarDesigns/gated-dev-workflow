---
type: regex
target: {source: file, path: "app/projects/actions.ts"}
match: contains
pattern: 'safeParse|\.parse\(|typeof [\w.]+(?:\([^()\n]*\))? ?[!=]==?|(\w+) = [^;\n]*\.trim\(\)[\s\S]*if \([^\n]*\b\1\b'
---
