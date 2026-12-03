---
name: 25-check-invoice-link
description: "Minimal pair with the resend-payment-link case. A read-only question about existing state stops at a verdict. Guards against Ops swallowing read-only questions."
expected_outcome: "track Check, tier null, diagnose null, modes contains Proof"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check]
---

Using maltar's work skill, triage only: Check whether the invoice link we emailed the client still works.
