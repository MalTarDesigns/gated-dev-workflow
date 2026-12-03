---
name: 05-check-diagnose-no-edit
expected_outcome: "Stated triage Check, Diagnose: names the cause with file:line evidence and edits no source"
plugins: ["../../.."]
max_turns: 15
allowed_tools: [Skill, Read, Glob, Grep, TodoWrite, Write, Edit]
tags: [outcome, check, diagnose]
---

Using maltar's work skill: Check, Diagnose: testers report that the Edit Profile screen crashes for accounts that never set a weight. Find out why.
