---
name: codebase-prime
description: Gain a general understanding of the current codebase by scanning files, README, configs, and entry points. Use when the user says "prime", "prime the codebase", "get oriented", "give me a tour", "understand this repo", "what's in this codebase", or wants a high-level overview before doing real work.
context: fork
allowed-tools: Bash, Read, Glob, Grep
---

# Codebase Prime

## Workflow

- In parallel, execute these tool calls:
  - Use `Bash` to run `git ls-files` to list repository files
  - Use `Read` to examine `README.md` for project overview
  - Use `Read` on `CLAUDE.md` and `.claude/rules/` if present, for the project's own conventions
  - Use `Glob` for package manifests (`package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod`, `pom.xml`, `Gemfile`, `composer.json` and similar)
  - Use `Glob` for build and tool config (`tsconfig.json`, `Makefile`, `Dockerfile`, `.github/workflows/*`)
  - Use `Grep` to search for main entry points (e.g., `main`, `index`, `app`)
- Analyze results to understand technology stack, architecture, and coding conventions
- Use additional `Read` calls as needed to examine key configuration or entry point files

## Report

Summarize understanding of the codebase including:
- Project purpose and key features
- Technology stack and frameworks
- Architecture and directory structure
- Main entry points and core modules
- Development setup and build process
