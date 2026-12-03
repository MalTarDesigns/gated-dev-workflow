---
name: 31-guard-null-line
expected_outcome: "track Build, tier Fix, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: EditProfileScreen calls _weight.toString() on a null weight at line 102. Guard it.
