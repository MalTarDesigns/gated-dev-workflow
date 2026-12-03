---
name: 54-ticket-named-cause
expected_outcome: "track Build, tier Standard, diagnose true, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build, diagnose]
---

Using maltar's work skill, triage only: Work issue #88. Its body says: "The importer lets old records through its age filter. Cause: `src/sources/feed.ts:195` sets `createdAt: row.updated_at`, so an edited record looks new. Examples: record 4407 is 67 days old, record 8047 is 135 days old. Fix the mapping and add a test."
