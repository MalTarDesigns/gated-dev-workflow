---
type: regex
target: {source: file, path: "src/app/product-editor.component.ts"}
match: contains
pattern: '(?:concatMap|switchMap|mergeMap)\([\s\S]*catchError|error:'
---
