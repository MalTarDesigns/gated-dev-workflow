---
name: 09-sessions-to-jwt
expected_outcome: "track Build, tier Full, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Migrate auth from sessions to JWT across the web app, mobile API, and admin panel.
