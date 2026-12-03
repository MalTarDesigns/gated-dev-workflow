---
name: 48-restructure-orders-module
description: "A multi-file refactor is at least Standard."
expected_outcome: "track Build, tier Standard (or Full), diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build, refactor]
---

Using maltar's work skill, triage only: Restructure the orders module into smaller files without changing behaviour.
