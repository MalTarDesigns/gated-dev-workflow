---
name: 14-review-branch
expected_outcome: "track Check, tier null, diagnose null, modes contains Review"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check]
---

Using maltar's work skill, triage only: Review this branch before I merge it.
