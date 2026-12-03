---
name: 46-refactor-auth-unchanged
description: "A behaviour-preserving refactor is Build, sized like any change. No symptom, so diagnose is off."
expected_outcome: "track Build, tier Standard, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build, refactor]
---

Using maltar's work skill, triage only: Refactor the auth service, change nothing about its behaviour.
