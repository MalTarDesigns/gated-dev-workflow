---
name: 11-explore-then-refactor
description: "Rule 1 (cannot state the finished shape, Full) outranks rule 3 (unfamiliar code, at least Standard). Why: with unordered heuristics a run applied the floor rule and never reached the shape rule. A floor rule never caps a ceiling rule."
expected_outcome: "track Build, tier Full, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: Refactor the payments module; you must explore the code first to decide the approach.
