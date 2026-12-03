---
name: 53-one-big-change-stays-full
expected_outcome: "track Build, tier Full, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Move every API endpoint from cookie sessions to signed JWTs and update the web client to send the token. It all has to land together.
