---
name: 23-log-client-work
description: "Writes to a live external record. No diff."
expected_outcome: "track Ops, tier null, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, ops]
---

Using maltar's work skill, triage only: Log the work I did for a client this week in the team's task tracker.
