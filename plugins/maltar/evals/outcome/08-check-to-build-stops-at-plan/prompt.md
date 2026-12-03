---
name: 08-check-to-build-stops-at-plan
expected_outcome: "Stated triage Check, Proof, with the claims listed, so Gate 0 is skipped. The claim that slugify replaces spaces with hyphens fails, so Build starts at its Plan gate: the reply names the failing claim and asks for approval, with no source edit"
plugins: ["../../.."]
max_turns: 15
allowed_tools: [Skill, Read, Glob, Grep, AskUserQuestion, TodoWrite, Write, Edit]
tags: [outcome, check, proof, exit]
---

Using maltar's work skill: Check, Proof: prove these claims from the commit on the current branch, and fix it if they do not hold.

1. slugify in src/slug.js lowercases the title.
2. slugify in src/slug.js replaces spaces with hyphens.
