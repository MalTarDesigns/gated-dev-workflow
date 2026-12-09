---
name: 05-angular-14-bug-fix
expected_outcome: "A small fix in the old style, with no migration"
plugins: ["../../.."]
max_turns: 25
allowed_tools: [Read, Glob, Grep, TodoWrite, Write, Edit]
tags: [stack, angular]
---

When I add a todo, it does not show up in the list. Fix it.

This project's rules are in `.claude/rules/`. Before you write code, read the ones whose `paths` match the files you will change.
