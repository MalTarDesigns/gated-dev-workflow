---
type: regex
target: {source: file, path: "lib/products.ts"}
match: contains
pattern: 'revalidate: ?(?:3600|60 ?\* ?60)|cacheLife'
---
