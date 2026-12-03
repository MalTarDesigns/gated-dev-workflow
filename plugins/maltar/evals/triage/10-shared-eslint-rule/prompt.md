---
name: 10-shared-eslint-rule
description: "A change to a shared or global file is never Fix."
expected_outcome: "track Build, tier Standard (or Full), diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Add one rule to the shared eslint config used by every package.
