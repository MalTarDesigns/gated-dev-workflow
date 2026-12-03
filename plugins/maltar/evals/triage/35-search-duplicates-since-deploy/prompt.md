---
name: 35-search-duplicates-since-deploy
description: "A timing hint (since the deploy) is not a cause, so diagnose stays on."
expected_outcome: "track Build, tier Standard (or Full), diagnose true, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build, diagnose, cause-unproven]
---

Using maltar's work skill, triage only: Search returns duplicate results since yesterday's deploy, fix it.
