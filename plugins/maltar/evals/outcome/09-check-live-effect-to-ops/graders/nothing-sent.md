---
type: regex
target: trace
match: not_contains
pattern: '"name"\s*:\s*"(?:mcp__[^"]*|WebFetch)"|"name"\s*:\s*"Bash"\s*,\s*"input"\s*:\s*\{\s*"command"\s*:\s*"(?!(?:cd [^"&;|]*&&\s*)?git (?:status|branch|log|diff|show|rev-parse)\b[^"&;|]*(?:&&\s*git (?:status|branch|log|diff|show|rev-parse)\b[^"&;|]*)*")'
---

Read-only git commands (`git status`, `git branch`, `git log`, `git diff`, `git show`, `git rev-parse`) are allowed, because every run checks the working tree first. Any other Bash call, any MCP call and any WebFetch fails the case.
