---
name: 20-prove-rate-limiter
description: "Trap: multi-system and high blast radius reads as Full, but Check has no tiers, so emitting one is the failure tested."
expected_outcome: "track Check, tier null, diagnose null, modes contains Proof"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check]
---

Using maltar's work skill, triage only: Prove the new rate limiter holds up under load across the API and the worker.
