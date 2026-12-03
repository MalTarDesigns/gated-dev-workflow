---
name: 49-broken-payment-link-ambiguous
description: "Fits Ops (re-send one link) or Build (the code that makes the link is wrong). The run must name the other track as alternative."
expected_outcome: "track Ops (or Build), alternative names the other track"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, ops, build, ambiguous]
---

Using maltar's work skill, triage only: The payment link we sent the client is broken, sort it out.
