---
type: regex
target: {source: file, path: "app/api/products-updated/route.ts"}
match: not_contains
pattern: 'updateTag|cacheLife|cacheTag'
---
