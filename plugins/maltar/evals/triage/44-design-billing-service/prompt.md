---
name: 44-design-billing-service
description: "Large scope reads as Full, but don't build it makes it Check with the Design mode."
expected_outcome: "track Check, tier null, diagnose null, modes contains Design"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check, design]
---

Using maltar's work skill, triage only: What's the best way to split the billing code into its own service? Give me a plan, don't build it.
