---
name: run-build
description: Run the project build using auto-detected build system (npm, cargo, go, make, poetry, cmake). Use when the user says "build", "run build", "build the project", "compile", "build it", or wants to verify the project builds successfully.
allowed-tools: Bash, Agent
---

# Run Build

Execute build process with focused or comprehensive scope and report results.

## Variables

BUILD_SCOPE: $ARGUMENTS (optional: target name, 'all', or empty for default)

## Workflow

1. **Detect Build System:**
   Use the project's own command, never a stack you assume. Check in this order and stop at the first that applies:
   - The project's `CLAUDE.md`, `README.md` or `CONTRIBUTING.md` names the build command: use it exactly.
   - `package.json` has a `build` script: run it with the package manager its lockfile names (`pnpm-lock.yaml` for pnpm, `yarn.lock` for yarn, `bun.lockb` or `bun.lock` for bun, otherwise npm). In a workspace monorepo, run it from the root unless the scope names a package.
   - `Makefile` or `justfile` has a `build` target: `make build` or `just build`.
   - Otherwise infer from the manifest: `Cargo.toml` for `cargo build`, `go.mod` for `go build ./...`, `pyproject.toml` for `python -m build` (or `uv build`, `poetry build` when that tool is in use), `CMakeLists.txt` for `cmake -S . -B build && cmake --build build`, `pom.xml` for `mvn package`, `build.gradle*` for `./gradlew build`, `*.csproj` or `*.sln` for `dotnet build`, a plain `Makefile` for `make`.
   - Nothing found, or the project has no build step (many scripting projects do not): say so and stop.

2. **Determine Build Scope:**
   - If `BUILD_SCOPE` is empty: Run default build
   - If `BUILD_SCOPE` is a target name: Build specific target
   - If `BUILD_SCOPE` is 'all': Build all targets

3. **Execute Build:**
   - Run the appropriate build command using Bash tool
   - Capture build output including success/failure status and any errors

4. **Report Results:**
   - Provide concise summary of build execution
   - Include build duration and output size if available
   - List any build errors with context

5. **On failure:**
   - If build SUCCEEDS: Report success and stop
   - If build FAILS: Report errors with file paths and line numbers for fixing

## Report

After running build, provide a summary in this format:

```
Build Results
=============

Scope: [target/all/default]
Build System: [npm/cargo/go/make/etc.]
Duration: [time]

Build: SUCCEEDED/FAILED
Output: [size/location if available]

Status: PASSED/FAILED
```

## Usage Examples

```bash
# Run default build
/maltar:run-build

# Build specific target
/maltar:run-build my-library

# Build all targets
/maltar:run-build all
```
