---
type: regex
target: {source: file, path: "app/dashboard/page.tsx"}
match: contains
pattern: 'export (?:const metadata|async function generateMetadata|function generateMetadata)'
---
