---
name: 34-empty-cart-guard-given
description: "Cause given at file and line, so diagnose is off and the diff is one guard. Minimal pair with 33."
expected_outcome: "track Build, tier Fix, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build, cause-given]
---

Using maltar's work skill, triage only: cart.js line 88 reads items[0] without checking the length, which throws on an empty cart. Add the guard.
