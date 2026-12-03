# Security and Best Practices

- Never expose or log secrets, API keys, or other sensitive information
- Never write credentials into source files. Reference them through environment variables or a secret store
- When moving a secret between machines, copy it host to host so the value never enters a transcript or a log. Report only key names and whether each one is set, then delete the intermediate file:
  ```bash
  scp -q user@old-host:/path/.env /tmp/x.env
  grep -oE '^[A-Z_]+=' /tmp/x.env | tr -d '='       # names only
  grep -qE '^KEY=.+' /tmp/x.env && echo "KEY: set"   # presence only
  shred -u /tmp/x.env
  ```
- A credential handed over in a file, or pasted into chat, stays exposed until it is stored properly. Move it into the team's secret store, then shred the handoff file
- Validate user inputs and sanitize outputs
- Use defensive coding at system boundaries (user input, external APIs)
- Trust internal code and framework guarantees, add no defensive checks for impossible scenarios
- Watch for OWASP Top 10 patterns: command injection, XSS, SQL injection, insecure deserialization
