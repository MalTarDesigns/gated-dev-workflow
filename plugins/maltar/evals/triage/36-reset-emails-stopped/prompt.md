---
name: 36-reset-emails-stopped
description: "A live delivery symptom with no cause shown: Ops with diagnose on."
expected_outcome: "track Ops, tier null, diagnose true, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, ops, diagnose, cause-unproven]
---

Using maltar's work skill, triage only: Password reset emails stopped arriving for customers.
