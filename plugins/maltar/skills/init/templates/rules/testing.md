---
name: testing
description: Testing and validation rules for projects under test
paths: ["**/*.test.*", "**/*.spec.*", "**/tests/**", "**/__tests__/**", "**/cypress/**", "**/playwright/**", "**/e2e/**"]
---

# Testing & Validation
- Write meaningful unit tests that catch regressions
- Focus on testing critical functionality, edge cases, and business logic paths
- Target 80%+ coverage but prioritize test quality over quantity
- Follow project-specific testing patterns and frameworks
- Mock external dependencies appropriately
- When partially mocking a module, spread the real module into the mock so the exports the test does not care about keep working. In Vitest that means `vi.mock('./mod.js', async (importOriginal) => ({ ...(await importOriginal()), thing: vi.fn() }))`. A hand-written mock that lists only the exports one test needs will break every other suite importing that module the moment a new export is added, and the failure reads as a missing function rather than as a stale mock.
- setTimeout should be a last resort, prefer proper async handling, waitFor, or framework testing utilities
- Never mark a task complete if tests are failing or implementation is partial
