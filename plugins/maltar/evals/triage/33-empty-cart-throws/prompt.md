---
name: 33-empty-cart-throws
description: "Cause unproven: a symptom with fix it. Minimal pair with 34."
expected_outcome: "track Build, tier Standard (or Full), diagnose true, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build, diagnose, cause-unproven]
---

Using maltar's work skill, triage only: Checkout throws when the cart is empty. Fix it.
