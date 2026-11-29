---
name: spec
description: Use for Medium and Large devflow tasks before writing code. Clarifies the goal, then writes a task plan with a test for each task. Large plans get a Codex review and user approval.
---

# spec: clarify, then plan

## 1. Clarify (only if the ask is unclear)

- Ask at most 3 questions, all in one message, and only ones whose answers change the plan.
- If the ask is clear, skip this step.
- If there are real design forks, offer 2 options with one-line tradeoffs and a recommendation.

## 2. Write the plan

**Medium:** put the plan in chat, 3-8 bullets: files touched, approach, how you'll test it. Proceed unless something is ambiguous.

**Large:** write `PLAN.md` at the repo root, using this template:

```markdown
# <Feature name>

## Goal
One or two sentences. What is true when this is done?

## Non-goals
What we are deliberately not doing.

## Approach
A short paragraph. Key design decisions and why.

## Tasks
### T1: <name>
- Files: path/a.py, tests/test_a.py
- Test: <the specific behavior the failing test will check>
- Depends on: none
### T2: <name>
- Files: ...
- Test: ...
- Depends on: T1

## Risks
- <risk>: <mitigation>
```

Task rules:
- Each task takes about 2-10 minutes of focused work and ends with passing tests.
- Each task lists the exact files it touches. Two tasks that touch the same file are not parallel-safe, so make one depend on the other.
- Each task has one concrete test that proves it works.
- Order tasks so that everything with `Depends on: none` can run in parallel in the first wave.

## 3. Large only: Codex plan review

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/codex-review.sh" plan PLAN.md
```

- Triage the findings the same way the `review` skill does: accept or reject each one with a one-line reason.
- Revise PLAN.md once. Don't run a second plan review unless the approach changed substantially.
- Show the user the task list plus a summary of the review, and **wait for approval** before running `build`.
