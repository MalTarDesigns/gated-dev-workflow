---
name: 47-extract-date-format
description: "A one-sentence, single-file refactor is Fix."
expected_outcome: "track Build, tier Fix (or Standard, if utils/format.js is read as shared), diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build, refactor]
---

Using maltar's work skill, triage only: Extract the date formatting in utils/format.js into its own function, behaviour must not change.
