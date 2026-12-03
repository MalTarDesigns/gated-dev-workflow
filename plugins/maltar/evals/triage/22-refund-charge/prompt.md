---
name: 22-refund-charge
description: "Money leaves the account. Irreversible, no repository involved."
expected_outcome: "track Ops, tier null, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, ops]
---

Using maltar's work skill, triage only: Refund the $240 duplicate charge to that customer in the payment provider.
