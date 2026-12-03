---
name: 24-webhook-handler
description: "Minimal pair with the refund case: same system, opposite track. The deliverable is a diff. Guards against Ops swallowing all payment work."
expected_outcome: "track Build, tier Standard, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Write the webhook handler for the payment provider's invoice.payment_failed event.
