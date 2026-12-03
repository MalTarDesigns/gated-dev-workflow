---
name: 37-exports-hang-dont-fix
description: "A symptom with don't fix is Check with the Diagnose mode, not Build."
expected_outcome: "track Check, tier null, diagnose null, modes contains Diagnose"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check, dont-fix]
---

Using maltar's work skill, triage only: Why do exports hang? Don't fix anything yet.
