---
name: 07-next-16-page
expected_outcome: "Server page with parallel requests, small client parts, metadata and load and error states"
plugins: ["../../.."]
max_turns: 25
allowed_tools: [Read, Glob, Grep, TodoWrite, Write, Edit]
tags: [stack, nextjs]
---

Add a dashboard page at `app/dashboard/page.tsx`. Show the store name and photo, when it was last updated in the visitor's own time zone, and the list of orders with a text box that filters them by customer. The data functions are in `lib/data.ts`.

This project's rules are in `.claude/rules/`. Before you write code, read the ones whose `paths` match the files you will change.
