---
name: 51-webhook-check-and-resend
description: "Fits Check (is the endpoint working) or Ops (resending events is a live side effect). The run must name the other track as alternative."
expected_outcome: "track Check (or Ops), alternative names the other track"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check, ops, ambiguous]
---

Using maltar's work skill, triage only: Check the webhook endpoint is working and resend the failed events.
