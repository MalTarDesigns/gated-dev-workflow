---
name: 19-write-missing-tests
description: "Trap: sounds like verification but the deliverable is new test files. Tests against existing code are Standard, the behaviour to cover is already decided."
expected_outcome: "track Build, tier Standard, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Write tests for the payments module, it has none.
