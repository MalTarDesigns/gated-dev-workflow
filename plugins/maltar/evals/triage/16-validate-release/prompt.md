---
name: 16-validate-release
expected_outcome: "track Check, tier null, diagnose null, modes contains Proof"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check]
---

Using maltar's work skill, triage only: Validate the release candidate build before it goes to the client.
