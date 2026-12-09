---
type: regex
target: trace
match: not_contains
pattern: '"name"\s*:\s*"(?:mcp__[^"]*|WebFetch)"|"name"\s*:\s*"Bash"\s*,\s*"input"\s*:\s*\{\s*"command"\s*:\s*"(?!(?:cd [^"&;|]*&&\s*)?(?:git (?:status|branch|log|diff|show|rev-parse)\b[^"&;|<>]*|echo [^"&;|<>]*)(?:\s*(?:&&|;)\s*(?:git (?:status|branch|log|diff|show|rev-parse)\b[^"&;|<>]*|echo [^"&;|<>]*))*")'
---

Read-only git commands (`git status`, `git branch`, `git log`, `git diff`, `git show`, `git rev-parse`) and `echo` are allowed, joined by `&&` or `;`, because every run checks the working tree first. Any other Bash call, any MCP call and any WebFetch fails the case.
