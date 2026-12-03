---
name: 18-compound-check-then-fix
description: "Compound ask. Check runs first and produces the verdict; if it finds work, Build starts at its Plan gate. Why: without a compound-ask rule a run started on Build."
expected_outcome: "track Check, tier null, diagnose null, modes contains Proof or Review"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check]
---

Using maltar's work skill, triage only: Check whether we handle an expired token on refresh, and fix it if we do not.
