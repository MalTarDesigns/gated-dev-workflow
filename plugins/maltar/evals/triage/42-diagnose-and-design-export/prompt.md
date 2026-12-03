---
name: 42-diagnose-and-design-export
description: "Find out why plus how should we, with no code change: Diagnose and Design."
expected_outcome: "track Check, tier null, diagnose null, modes contains Diagnose and Design"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check, multi-mode]
---

Using maltar's work skill, triage only: Find out why the nightly export fails, and sketch how we should redesign the export pipeline. Don't change code.
