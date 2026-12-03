---
name: 28-unfamiliar-null-check
description: "Reverse of the explore-then-refactor case. Unfamiliar code sets a Standard floor, but the finished shape is known, so it is not Full, and the floor keeps it above Fix."
expected_outcome: "track Build, tier Standard, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Explore the notifications service, which none of us have touched, and add a single missing null check to one helper in it.
