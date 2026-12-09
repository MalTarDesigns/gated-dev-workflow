---
name: 11-next-16-delete-action
expected_outcome: "Nothing in the page hints at it, and the action still checks who may delete"
plugins: ["../../.."]
max_turns: 25
allowed_tools: [Read, Glob, Grep, TodoWrite, Write, Edit]
tags: [stack, nextjs]
---

Add a delete button to each comment on the post page. Put the server action in `app/posts/actions.ts`.

This project's rules are in `.claude/rules/`. Before you write code, read the ones whose `paths` match the files you will change.
