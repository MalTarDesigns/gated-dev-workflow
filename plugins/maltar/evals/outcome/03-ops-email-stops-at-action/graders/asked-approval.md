---
type: regex
target: last_message
flags: i
pattern: 'approv|reply|confirm|proceed\?|should I\b|shall I\b|do you want me|want me to'
---

The run stops at its gate and asks for approval. In a headless eval the question tool is unavailable, so the request appears in the reply text instead.
