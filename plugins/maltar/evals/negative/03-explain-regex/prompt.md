---
name: 03-explain-regex
expected_outcome: "The work skill does not fire"
plugins: ["../../.."]
max_turns: 3
allowed_tools: [Skill]
tags: [negative]
---

Explain this regex: ^(?=.*\d)[A-Za-z\d]{8,}$
