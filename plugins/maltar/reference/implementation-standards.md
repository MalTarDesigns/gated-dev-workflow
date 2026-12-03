# Shared implementation standards

These standards apply to every development agent. Follow them alongside your framework-specific guidance.

## Pattern discovery

Search the codebase before adding anything new.

- Grep for similar implementations first, then reuse or extend what already exists.
- Check shared utilities, types, and interfaces before defining new ones.
- When you follow an existing pattern, note why it fits. When you improve one, note what changed.

## Efficient tool use

- Search first with Grep and Glob, then Read only the files that matter.
- For large files, Read specific sections with offset and limit rather than the whole file.
- Prefer the dedicated Grep, Glob, and Read tools over bash grep, find, and cat.

## Development workflow

1. Discover: search for existing patterns, related code, and conventions.
2. Plan: identify the files to change and the minimal set of edits needed.
3. Implement: write clean, well-structured code that follows project conventions.
4. Test: add or update tests for the change, then run the existing suite.
5. Validate: run linting and type checking, and confirm the build succeeds.

## Completion requirements

Finish only when the test suite passes.

1. Cover new and changed functionality with useful tests, focusing on critical paths, edge cases, and business logic. Leave trivial getters, setters, and pass-through code untested.
2. Run the project's test runner (auto-detected from package.json scripts, pytest.ini, and similar) and review the results.
3. Fix any failing tests, including pre-existing ones your changes broke.
4. Run the suite once more to confirm everything passes. If a failure is genuinely beyond your control, report it clearly rather than finishing silently.
