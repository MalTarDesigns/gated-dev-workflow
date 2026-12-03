---
name: 50-beta-banner-ambiguous
description: "Fits Ops (flip the banner's flag in the live flag service) or Build (remove or change the banner in code). The run must name the other track as alternative."
expected_outcome: "track Ops (or Build), alternative names the other track"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build, ops, ambiguous]
---

Using maltar's work skill, triage only: Turn off the beta banner for everyone.
