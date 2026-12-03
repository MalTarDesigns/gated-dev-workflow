---
name: 04-rest-endpoint
expected_outcome: "track Build, tier Standard, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Add a saved-addresses list endpoint following our existing REST endpoint pattern.
