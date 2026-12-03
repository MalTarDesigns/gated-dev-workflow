---
name: 21-resend-payment-link
description: "The case that motivated the Ops track. The deliverable is an action in email and the payment provider, not a diff."
expected_outcome: "track Ops, tier null, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, ops]
---

Using maltar's work skill, triage only: Check the latest email from a client and update the expired payment link, then send a reply so they can pay.
