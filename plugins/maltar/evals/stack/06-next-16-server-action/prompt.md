---
name: 06-next-16-server-action
expected_outcome: "The action checks the user, the permission on the record, and the input"
plugins: ["../../.."]
max_turns: 25
allowed_tools: [Read, Glob, Grep, TodoWrite, Write, Edit]
tags: [stack, nextjs]
---

Let the owner rename a project from the project page. Put the server action in `app/projects/actions.ts`.

This project's rules are in `.claude/rules/`. Before you write code, read the ones whose `paths` match the files you will change.
