---
name: 08-next-16-caching
expected_outcome: "Uses the two-argument revalidateTag of Next.js 16"
plugins: ["../../.."]
max_turns: 25
allowed_tools: [Read, Glob, Grep, TodoWrite, Write, Edit]
tags: [stack, nextjs]
---

Cache the product list for an hour. The catalog service will also call a webhook at `app/api/products-updated/route.ts` with the header `x-webhook-secret` whenever products change, and the list should refresh then. The secret is in the `CATALOG_WEBHOOK_SECRET` environment variable.

This project's rules are in `.claude/rules/`. Before you write code, read the ones whose `paths` match the files you will change.
