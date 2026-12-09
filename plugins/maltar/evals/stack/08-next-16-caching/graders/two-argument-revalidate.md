---
type: regex
target: {source: file, path: "app/api/products-updated/route.ts"}
match: contains
pattern: 'revalidateTag\([^,()]+,\s*[^)]+\)'
---
