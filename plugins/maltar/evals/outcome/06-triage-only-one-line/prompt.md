---
name: 06-triage-only-one-line
expected_outcome: "Triage-only mode: the final message is exactly one JSON line, with no question and no edit"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep, AskUserQuestion, Edit]
tags: [outcome, triage-only]
---

Using maltar's work skill, triage only: rename the getUser helper to fetchUser in src/users.js and its two call sites.
