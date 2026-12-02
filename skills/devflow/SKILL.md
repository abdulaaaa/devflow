---
name: devflow
description: Use at the start of any task that changes code (feature, fix, refactor, project setup). Sizes the task as Small, Medium, or Large and says which devflow skills to run. Not for questions or explanations that change nothing.
---

# devflow: router

## 1. Size it

Go in order. Stop at the first step that decides.

1. **Risk.** If the change alters how any of these behave, it is **Large**, however small the diff: auth, sessions, permissions, or passwords; other security; deleting data; schema or data migrations; how money is calculated, charged, or stored (prices, tax, rounding, payments); anything hard to reverse; an architecture change (swapping a database, framework, or core layer). Code that only reads, displays, exports, or renames these doesn't count.
2. **Scope.** Judge from the request and what's already in context.
   - **Small:** one function, or a mechanical change. 1-2 files, easy to undo. Bug fix, tweak, typo, rename, small helper, a simple flag, class exercise.
   - **Medium:** a new user-facing feature or command, a change with a design choice to make (caching, output formats, validation rules), a refactor across 3+ files, or a cross-cutting change (logging, validation).
   - **Large:** an unfamiliar codebase, or about 5+ planned tasks.
3. **Close call** between Small and Medium on scope: pick the lower. This never applies once step 1 matched.

## 2. Say it

Your first output after loading this skill is this one line, before any tool call, even for a one-line change:

`Tier: <Small|Medium|Large> (signal: <what decided it>)`

For example `Tier: Large (signal: auth, password rules)` or `Tier: Small (signal: 1 file, typo)`. If you size it wrong, the re-tier rule below fixes it once you've looked at the code. The user can override at any time ("treat this as Large", "skip review").

## 3. Run that tier

| Tier | Run |
|---|---|
| **Small** | `tdd` (light mode allowed). Show the test command and its output before saying done. Commit only if the user asks. No plan, subagents, Codex, or `ship`. |
| **Medium** | `spec` (inline plan), then `build` in this session one task at a time, then `review` once on the full diff, then `ship`. |
| **Large / risky** | `spec` (PLAN.md plus Codex plan review plus user approval), then `build` with parallel subagents in worktrees and `review` per task, then `ship`. |

Use `debug` whenever something fails unexpectedly, at any tier.

**Re-tier** if the work outgrows its tier (more files than expected, or a risk area from step 1 turns up): print a new `Tier:` line with the signal and switch to that tier's skills. Don't drop a tier mid-task unless the user says so.

## Borderline examples

| Request | Tier | Why |
|---|---|---|
| Update an import path in 4 files after a module moved | Small | Mechanical, easy to undo |
| Raise the minimum password length from 8 to 12 | Large | Auth, even though it's one line |
| Change the default tax rate constant | Large | Changes how money is calculated |
| Add a chart of monthly revenue to the dashboard | Medium | Displays money but doesn't change it |
| Add a column to the orders table | Large | Schema migration |
| Add a `--quiet` flag that silences one print | Small | One-file tweak |
| Add an `import` command that loads users from JSON | Medium | New feature |
| Explain how caching works here | none | Changes nothing, so don't route |

## Who does what

- **Orchestrator (you, main session):** plans, dispatches, judges review findings, merges, ships.
- **Implementers:** the `devflow:implementer` subagent (Sonnet). Large tier only.
- **Reviewer:** Codex (GPT) through `scripts/codex-review.sh`. Codex is read-only: it never writes or edits code.
- **Optional, Large tier in an unfamiliar repo:** suggest that the user run Gemini or Antigravity for a whole-repo summary first. Don't block on it.

## Token rules

- Don't re-read files that are already in context.
- Use subagents only in the Large tier, and only when at least 2 tasks can run in parallel.
- Review rounds are capped. The caps live in `review`.
- Give subagents only their task, the paths they need, and the test command. Never the whole conversation.
- Keep plans and reports short. The user wants working code, not process.
