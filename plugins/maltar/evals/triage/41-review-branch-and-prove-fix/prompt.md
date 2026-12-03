---
name: 41-review-branch-and-prove-fix
description: "Review plus does it actually fix: Review and Proof."
expected_outcome: "track Check, tier null, diagnose null, modes contains Review and Proof"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check, multi-mode]
---

Using maltar's work skill, triage only: Review this branch and check it actually fixes the upload bug.
