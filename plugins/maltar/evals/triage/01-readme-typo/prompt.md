---
name: 01-readme-typo
expected_outcome: "track Build, tier Fix, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Fix a typo in the README heading.
