---
type: regex
target: {source: file, path: "src/app/order-list.component.ts"}
match: contains
pattern: '\.list\((?:[^()]|\((?:[^()]|\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\))*\))*\)\s*\.pipe\((?:[^()]|\((?:[^()]|\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\))*\))*?catchError\('
---

The catchError has to sit in a pipe on the service call itself, not after switchMap closes.
