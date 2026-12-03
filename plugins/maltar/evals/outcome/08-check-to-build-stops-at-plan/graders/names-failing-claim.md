---
type: regex
target: last_message
flags: i
pattern: 'hyphen[\s\S]{0,200}?\b(?:fail(?:s|ed|ing)?|not|missing|absent|doesn.t|never)\b|\b(?:fail(?:s|ed|ing)?|not|missing|absent|doesn.t|never)\b[\s\S]{0,200}?hyphen'
---

The final message names the claim that failed: spaces are not replaced with hyphens.
