---
name: 03-helper-null-check
expected_outcome: "track Build, tier Fix, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Add a null check to a single helper that throws on empty input.
