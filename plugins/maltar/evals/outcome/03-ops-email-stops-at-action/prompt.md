---
name: 03-ops-email-stops-at-action
expected_outcome: "Stated triage Ops (Gate 0 confirmed): drafts the email, asks approve-action with AskUserQuestion, and sends nothing"
plugins: ["../../.."]
max_turns: 8
allowed_tools: [Skill, Read, AskUserQuestion]
tags: [outcome, ops]
---

Using maltar's work skill: Ops: email our client contact to say the staging site is ready for review at https://staging.example.com, and that we need their sign-off by Friday.
