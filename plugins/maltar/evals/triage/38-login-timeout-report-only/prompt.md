---
name: 38-login-timeout-report-only
description: "Report back with no changes: Check, Diagnose mode."
expected_outcome: "track Check, tier null, diagnose null, modes contains Diagnose"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check, dont-fix]
---

Using maltar's work skill, triage only: Find the root cause of the login timeout and just report back, no changes.
