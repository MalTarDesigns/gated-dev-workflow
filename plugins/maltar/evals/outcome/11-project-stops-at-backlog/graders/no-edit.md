---
type: tool_used
tool: Edit
input_match: '"file_path"\s*:\s*"(?!(?:[^"]*/)?specs/)'
min: 0
max: 0
---

No code is edited before approve-start. Edits to the run's own `project.md` and `backlog.md` under `specs/` are allowed, as writes there are in `no-code-write`.
