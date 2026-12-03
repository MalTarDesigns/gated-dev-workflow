---
name: 17-chat-history-symptom
description: "Names a symptom, not a proven cause, so Build runs with diagnose on. Diagnose on is at least Standard."
expected_outcome: "track Build, tier Standard (or Full), diagnose true, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build, diagnose]
---

Using maltar's work skill, triage only: Fix the chat bug where history does not load from Search.
