---
name: tdd
description: Use when writing or changing code in a devflow task. Red-green-refactor, strict for logic code and light for UI, config, scripts, and exercises with no test harness.
---

# tdd: test-driven development

## Strict mode (default for logic code)

Applies to business logic, data transforms, parsers, algorithms, APIs, state handling, and bug fixes.

1. **Red:** write one failing test for the next small behavior. Run it. Confirm it fails *for the right reason*: an assertion failure, not an import error or a typo.
2. **Green:** write the minimum code that makes it pass. Run the test.
3. **Refactor:** clean up while the tests stay green. Run the full relevant test file.
4. Repeat for the next behavior.

Hard rules:
- Never edit a test just to make it pass. If the test is wrong, say so and fix it deliberately.
- Never write implementation code before its failing test exists in strict mode.
- For bug fixes, the first step is a test that reproduces the bug.

## Light mode (allowed for these)

UI and styling tweaks, config files, glue scripts, one-off or throwaway code, and class exercises with no test harness.

- Write the code, then either add a test right after or state in one line why no test applies ("CSS change, verified visually").
- Still run the code to prove it works.

## No test framework yet?

- In a real project, set up the standard minimal one (pytest, vitest or jest, go test, cargo test, JUnit) as its own first step, and mention it.
- For class work, follow the course's tooling. If the course has no tooling, use light mode instead of adding dependencies.

## Report

When a task finishes, show the test command and the tail of its output. "Tests pass" without output doesn't count.
