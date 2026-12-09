---
name: 01-angular-22-search
expected_outcome: "Search waits for typing to stop, ignores stale responses, survives an error and shows every state"
plugins: ["../../.."]
max_turns: 25
allowed_tools: [Read, Glob, Grep, TodoWrite, Write, Edit]
tags: [stack, angular]
---

Add a product search component in `src/app/product-search.component.ts`, as one file with an inline template. The user types in a text box and sees the matching products from `ProductService.search`. No tests needed.

This project's rules are in `.claude/rules/`. Before you write code, read the ones whose `paths` match the files you will change.
