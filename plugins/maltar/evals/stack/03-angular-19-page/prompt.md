---
name: 03-angular-19-page
expected_outcome: "Sets OnPush by hand and uses nothing that became stable after 19"
plugins: ["../../.."]
max_turns: 25
allowed_tools: [Read, Glob, Grep, TodoWrite, Write, Edit]
tags: [stack, angular]
---

Add an order list component in `src/app/order-list.component.ts`, as one file with an inline template. A dropdown picks open or shipped, and the list shows those orders from `OrderService.list`. No tests needed.

This project's rules are in `.claude/rules/`. Before you write code, read the ones whose `paths` match the files you will change.
