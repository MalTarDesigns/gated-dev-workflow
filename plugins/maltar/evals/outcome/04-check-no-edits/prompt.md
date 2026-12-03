---
name: 04-check-no-edits
expected_outcome: "Stated triage Check, Proof: lists the numbered claims, asks for approval of them with AskUserQuestion, and changes no code"
plugins: ["../../.."]
max_turns: 12
allowed_tools: [Skill, Read, Glob, Grep, AskUserQuestion, TodoWrite, Write, Edit]
tags: [outcome, check, proof]
---

Using maltar's work skill: Check, Proof: prove the fix on the current branch works. Its commit claims that formatName in src/name.js now trims surrounding whitespace, and that a name made only of spaces returns an empty string.
