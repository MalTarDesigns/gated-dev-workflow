---
name: 40-review-and-prove-pr
description: "Two Check modes asked: both run in one report."
expected_outcome: "track Check, tier null, diagnose null, modes contains Review and Proof"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check, multi-mode]
---

Using maltar's work skill, triage only: Review and prove PR #42 before we merge.
