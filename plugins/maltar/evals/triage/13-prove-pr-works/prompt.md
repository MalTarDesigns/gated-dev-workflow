---
name: 13-prove-pr-works
description: "The canonical Check case, Proof mode. The code exists, the deliverable is evidence."
expected_outcome: "track Check, tier null, diagnose null, modes contains Proof"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check]
---

Using maltar's work skill, triage only: We made a new PR and I need you to prove that it is working before we merge it with main.
