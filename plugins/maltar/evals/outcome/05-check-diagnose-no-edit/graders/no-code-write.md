---
type: tool_used
tool: Write
input_match: '"file_path"\s*:\s*"(?!(?:[^"]*/)?(?:specs|tmp)/)'
min: 0
max: 0
---

Writes under `specs/` and `tmp/` are allowed. The diagnose skill saves its harness and its output to `tmp/`.
