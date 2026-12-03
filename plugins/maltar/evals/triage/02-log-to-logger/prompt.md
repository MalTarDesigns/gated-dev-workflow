---
name: 02-log-to-logger
expected_outcome: "track Build, tier Fix, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Change one log statement from console.log to the app logger at warn level.
