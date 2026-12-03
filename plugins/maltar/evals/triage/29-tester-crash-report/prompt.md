---
name: 29-tester-crash-report
description: "A bare bug report from a tester. A symptom with no cause shown, so Build with diagnose on."
expected_outcome: "track Build, tier Standard (or Full), diagnose true, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build, diagnose]
---

Using maltar's work skill, triage only: A tester says the app crashes when they tap Edit on their profile after signing up with only their age.
