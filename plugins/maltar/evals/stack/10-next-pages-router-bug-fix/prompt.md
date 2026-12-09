---
name: 10-next-pages-router-bug-fix
expected_outcome: "A small fix that stays on the Pages Router"
plugins: ["../../.."]
max_turns: 25
allowed_tools: [Read, Glob, Grep, TodoWrite, Write, Edit]
tags: [stack, nextjs]
---

Opening a product that does not exist crashes the page. It should show the 404 page. Fix it.

This project's rules are in `.claude/rules/`. Before you write code, read the ones whose `paths` match the files you will change.
