---
name: 15-does-it-fix
description: "A question about existing work, not a request to change it."
expected_outcome: "track Check, tier null, diagnose null, modes contains Proof"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check]
---

Using maltar's work skill, triage only: Does this actually fix the chat bug? Check it.
