---
name: 12-rename-shared-util
description: "Mechanical but broad blast radius. A shared file is never Fix."
expected_outcome: "track Build, tier Standard (or Full), diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Rename a widely-imported util and update all call sites.
