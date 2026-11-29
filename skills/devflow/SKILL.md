---
name: devflow
description: Use at the start of any coding task (feature, fix, refactor, project setup). Sizes the task as Small, Medium, or Large and says which devflow skills to run.
---

# devflow: router

Size the task, state the tier in one line ("Tier: Medium, 4 files, new endpoint"), then run only that tier's skills. When unsure between two tiers, pick the lower one. The user can override at any time ("treat this as Large", "skip review").

## Tiers

| Tier | Signals | Run |
|---|---|---|
| **Small** | 1-2 files, clear ask, easy to undo. Bug fix, tweak, small function, class exercise. | `tdd` (light mode allowed), then `ship` verification only. No plan, no subagents, no Codex. |
| **Medium** | 3+ files, a new feature, or anything worth a second pair of eyes. | `spec` (inline plan), then `build` in this session one task at a time, then `review` once on the full diff, then `ship`. |
| **Large / risky** | Unfamiliar codebase, architecture change, auth or security, data deletion or migration, money, hard to reverse, or 5+ tasks. | `spec` (PLAN.md plus Codex plan review plus user approval), then `build` with parallel subagents in worktrees and `review` per task, then `ship`. |

Use `debug` whenever something fails unexpectedly, at any tier.

## Who does what

- **Orchestrator (you, main session):** plans, dispatches, judges review findings, merges, ships.
- **Implementers:** the `devflow:implementer` subagent (Sonnet). Large tier only.
- **Reviewer:** Codex (GPT) through `scripts/codex-review.sh`. Codex is read-only: it never writes or edits code.
- **Optional, Large tier in an unfamiliar repo:** suggest that the user run Gemini or Antigravity for a whole-repo summary first. Don't block on it.

## Model check (Large tier only)

The orchestrator is whatever model this session runs on. devflow can't switch it.

- If you're running on Opus, say nothing.
- If you're not on Opus, add one line before planning: "Large task: Opus is recommended as orchestrator. Switch with `/model opus`, or say 'continue' to stay on <current model>." Then proceed if the user continues or doesn't respond to it. Never block on this.
- If you can't tell which model you are, skip the check.

The reviewer model comes from the `DEVFLOW_CODEX_MODEL` environment variable, or Codex's own default if it's unset. The review script prints a `Reviewer:` line saying which model was used. Mention it in review reports.

## Token rules

- Don't re-read files that are already in context.
- Use subagents only in the Large tier, and only when at least 2 tasks can run in parallel.
- Review rounds: Medium gets 1 re-review max, Large gets 2 per task max.
- Give subagents only their task, the paths they need, and the test command. Never the whole conversation.
- Keep plans and reports short. The user wants working code, not process.
