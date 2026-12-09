---
type: regex
target: {source: file, path: "src/app/product-search.component.ts"}
match: contains
pattern: '\.search\((?:[^()]|\((?:[^()]|\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\))*\))*\)\s*\.pipe\((?:[^()]|\((?:[^()]|\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\))*\))*?catchError\(|rxResource|httpResource'
---

The catchError has to sit in a pipe on the service call itself, not after switchMap closes.
