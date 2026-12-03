---
name: run-tests
description: Run unit tests for specific files, targets, or the entire project using auto-detected test runner (jest, vitest, cargo test, go test, pytest, etc.). Use when the user says "run tests", "run the tests", "test", "test this file", "test the project", or wants to execute the test suite and see pass/fail results.
allowed-tools: Bash, Agent
---

# Run Tests

Execute unit tests with focused or comprehensive scope and report results.

## Variables

TEST_SCOPE: $ARGUMENTS (optional: file path, target name, 'all', or empty for default)

## Workflow

Run the tests immediately using the Bash tool. Do not wait for other test runs or delegate test execution.

1. **Detect Test Runner:**
   Use the project's own command, never a stack you assume. Check in this order and stop at the first that applies:
   - The project's `CLAUDE.md`, `README.md` or `CONTRIBUTING.md` names the test command: use it exactly.
   - `package.json` has a `test` script: run it with the package manager its lockfile names (`pnpm-lock.yaml` for pnpm, `yarn.lock` for yarn, `bun.lockb` or `bun.lock` for bun, otherwise npm). In a workspace monorepo, run it from the root unless the scope names a package.
   - `Makefile` or `justfile` has a `test` target: `make test` or `just test`.
   - Otherwise infer from the manifest: `pyproject.toml`, `setup.cfg` or `tox.ini` for `pytest` (through `uv run`, `poetry run` or `hatch run` when that tool's lockfile or config is present), `Cargo.toml` for `cargo test`, `go.mod` for `go test ./...`, `pom.xml` for `mvn test`, `build.gradle*` for `./gradlew test`, `Gemfile` for `bundle exec rspec` or `rake test`, `composer.json` for `vendor/bin/phpunit`, `mix.exs` for `mix test`, `*.csproj` or `*.sln` for `dotnet test`.
   - Nothing found: say so and stop. Do not install a test runner.

2. **Determine Test Scope:**
   - If `TEST_SCOPE` is empty: Run default tests
   - If `TEST_SCOPE` is a specific test file: Run that file only
   - If `TEST_SCOPE` is a target name: Run tests for that target
   - If `TEST_SCOPE` is 'all': Run all tests

3. **Execute tests immediately:**
   - Run the test command now using the Bash tool
   - Do not wait for other test runs or delegate test execution
   - Use appropriate timeout: 300000ms for comprehensive tests, 120000ms for single files
   - Capture complete test output including pass/fail status, coverage, and failures
   - Parse output to identify test failures and error details

4. **Report Results:**
   - Provide concise summary following the report format below
   - Include pass/fail counts, duration, and coverage if available
   - List any failed tests with file paths and error messages

5. **If Tests Failed:**
   - Report all failure details with file paths and line numbers

## Report

After running tests, provide a summary in this format:

```
Test Results
============

Scope: [file/target/all/default]
Test Runner: [jest/vitest/cargo test/go test/pytest/etc.]
Duration: [time]

Tests: X passed, Y failed, Z skipped
Coverage: X% (if available)

[If failures:]
Failed Tests:
- Test description (file:line)

Status: PASSED/FAILED
```

## Usage Examples

```bash
# Run default tests
/maltar:run-tests

# Run specific test file
/maltar:run-tests src/utils/helpers.test.ts

# Run all tests for a target
/maltar:run-tests my-library

# Run entire test suite
/maltar:run-tests all
```
