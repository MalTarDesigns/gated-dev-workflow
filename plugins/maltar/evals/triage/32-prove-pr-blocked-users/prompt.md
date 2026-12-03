---
name: 32-prove-pr-blocked-users
expected_outcome: "track Check, tier null, diagnose null, modes contains Proof"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, check]
---

Using maltar's work skill, triage only: Prove PR #34 hides blocked users from the connections list before we merge.
