---
name: code-quality
description: Code quality and pattern discovery rules for source files
paths: ["**/*.ts", "**/*.tsx", "**/*.js", "**/*.jsx", "**/*.py", "**/*.go", "**/*.rs", "**/*.java", "**/*.cs", "**/*.rb", "**/*.php"]
---

# Code Quality & Standards
- Follow existing code conventions and patterns in each project
- Use existing libraries, never assume availability of external packages
- Import utilities individually for better tree-shaking (e.g., lodash functions)
- Prioritize editing existing files over creating new ones
- Search extensively before creating new utilities, check shared/common directories first
- Always look for existing interfaces/types before defining new ones

# Surgical Changes
- Touch only what the task requires, every changed line should trace to the user's request
- Do not improve adjacent code, comments, or formatting unless asked
- Do not refactor things that are not broken
- Match existing style, even if you would do it differently
- Remove imports, variables, and functions that YOUR changes orphaned
- Do not delete pre-existing dead code, mention it instead

# Pattern Discovery
- Search First, Read Second: use Grep for discovery, then Read only relevant files
- Check existing utilities in shared/common directories
- Never create new utilities without checking shared libraries first

# Verification Criteria
- Before accepting a check as proof, ask what a passing result would look like if the bug were still present. A check that cannot distinguish fixed from broken is not evidence, however green it comes back.
- Name the failure mode first, then pick the measurement that detects it. Choosing the convenient measurement and inferring the failure mode from it is how a fix ships that only moved the problem.
- Test the actual condition, not a proxy for it. Disable JavaScript rather than counting hidden elements in HTML. Query the database rather than reading the API's success response. Load the page rather than checking that the build emitted a file.
- A fix that makes the symptom undetectable passes every check the symptom would have failed. Verify the mechanism works, not just that the old signal is gone.
- Rebuild before inspecting build output, and confirm the bytes came from the current build. A stale dev server or cached output produces confident, wrong conclusions.

# Build System Detection
Auto-detect build system from project files:
- `package.json`, npm/yarn/pnpm
- `Cargo.toml`, cargo
- `go.mod`, go
- `Makefile`, make
- `pyproject.toml` / `requirements.txt`, pip/poetry
- `CMakeLists.txt`, cmake

# Regression Prevention
- Before changing what a code path writes, sends, or stores, grep every reader of that data and confirm each one handles the new shape, including null and absent fields. The change is not done until its readers are checked. Why: a writer that stores fewer fields can crash a reader on a screen nobody retested.
- A partial update writes only the fields the caller sent. Passing absent fields through lets the data layer turn them into null and wipe stored values.
- A fix covers the whole user-visible path. Server-side enforcement with no feedback in the client is half a fix, and it comes back as the next bug report.
- Never trust the client to submit once. Side effects such as notifications, emails, and charges fire only when the underlying state actually changes, so a double tap or a retried request cannot repeat them.
- Every bug that reaches a tester adds its flow to the project's regression checklist, so the next release re-checks it instead of rediscovering it.
