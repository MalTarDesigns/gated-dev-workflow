---
name: run-lint
description: Run linting for the current project using auto-detected tools (eslint, clippy, golangci-lint, ruff, etc.). Use when the user says "lint", "run lint", "check code style", "lint the project", "fix linting issues", or wants to verify code quality with the project's linter.
allowed-tools: Bash, Agent
---

# Run Lint

Execute linting process with focused or comprehensive scope and report results.

## Variables

LINT_SCOPE: $ARGUMENTS (optional: target name, 'all', or empty for default)

## Workflow

1. **Detect Lint Tools:**
   Use the project's own command, never a stack you assume. Check in this order and stop at the first that applies:
   - The project's `CLAUDE.md`, `README.md` or `CONTRIBUTING.md` names the lint command: use it exactly.
   - `package.json` has a `lint` script: run it with the package manager its lockfile names (`pnpm-lock.yaml` for pnpm, `yarn.lock` for yarn, `bun.lockb` or `bun.lock` for bun, otherwise npm). In a workspace monorepo, run it from the root unless the scope names a package.
   - `Makefile` or `justfile` has a `lint` target: `make lint` or `just lint`.
   - Otherwise infer from config files: `eslint.config.*` or `.eslintrc*` for `npx eslint .`, `biome.json` for `npx biome check .`, `[tool.ruff]` in `pyproject.toml` or `ruff.toml` for `ruff check`, `.flake8` for `flake8`, `Cargo.toml` for `cargo clippy`, `.golangci.*` for `golangci-lint run` (else `go vet ./...` for `go.mod`), `.rubocop.yml` for `bundle exec rubocop`, `phpcs.xml*` for `vendor/bin/phpcs`. Add a type check when the project has one wired up (`tsc --noEmit`, `mypy`) only if its scripts or docs run it.
   - Nothing found: say so and stop. Do not install or configure a linter.

2. **Determine Lint Scope:**
   - If `LINT_SCOPE` is empty: Run default linting
   - If `LINT_SCOPE` is a target name: Lint specific target
   - If `LINT_SCOPE` is 'all': Lint all targets

3. **Execute Lint:**
   - Run the appropriate lint command using Bash tool
   - Capture lint output including errors, warnings, and file paths

4. **Report Results:**
   - Provide concise summary of lint execution
   - Include error count, warning count
   - List specific errors and warnings with file paths

5. **On failure:**
   - If lint PASSES: Report success and stop
   - If lint FAILS (errors > 0): Report errors with file paths and line numbers
   - Note: Warnings do not trigger failure

## Report

After running lint, provide a summary in this format:

```
Lint Results
============

Scope: [target/all/default]
Lint Tool: [eslint/clippy/golangci-lint/etc.]

Lint: PASSED/FAILED
Warnings: [count]
Errors: [count]

[If errors:]
Errors:
- path/to/file:line - Error description

Status: PASSED/FAILED
```

## Usage Examples

```bash
# Run default linting
/maltar:run-lint

# Lint specific target
/maltar:run-lint my-library

# Lint all targets
/maltar:run-lint all
```
