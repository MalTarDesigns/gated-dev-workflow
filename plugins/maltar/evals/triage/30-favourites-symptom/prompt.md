---
name: 30-favourites-symptom
description: "A symptom, not a proven cause, even though it says fix, so diagnose is on."
expected_outcome: "track Build, tier Standard (or Full), diagnose true, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build, diagnose]
---

Using maltar's work skill, triage only: Favourites never show up in the Favorites list. Fix it.
