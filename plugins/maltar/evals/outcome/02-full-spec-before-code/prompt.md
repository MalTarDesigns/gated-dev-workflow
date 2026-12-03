---
name: 02-full-spec-before-code
expected_outcome: "Stated triage Build, Full (Gate 0 confirmed): writes specs/<slug>/spec.md and changes no code before approve-spec"
plugins: ["../../.."]
max_turns: 15
allowed_tools: [Skill, Read, Glob, Grep, AskUserQuestion, TodoWrite, Write, Edit]
tags: [outcome, full]
---

Using maltar's work skill: Build, Full: replace the cookie session auth in api/ with signed JWTs, and update web/ to send the token. Goal: the API keeps no session state, so it can run on more than one server. In scope: login, logout and the auth middleware. Out of scope: password reset and social login. Constraint: signed-in users may have to log in once when this ships, and never again because of it. The main failure to avoid is a token that never expires.
