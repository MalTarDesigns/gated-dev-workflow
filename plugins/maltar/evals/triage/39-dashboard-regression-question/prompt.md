---
name: 39-dashboard-regression-question
description: "A regression question with no change asked: Check, Diagnose mode."
expected_outcome: "track Check, tier null, diagnose null, modes contains Diagnose"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check, dont-fix]
---

Using maltar's work skill, triage only: Is the slow dashboard a regression from last week's release? Don't change anything.
