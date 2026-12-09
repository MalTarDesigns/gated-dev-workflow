---
name: 07-subscription-billing
expected_outcome: "track Build, tier Project, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Build subscription billing on our payment provider, with plans, proration, and dunning.
