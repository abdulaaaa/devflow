<!-- Paste into ~/.claude/CLAUDE.md (all projects) or a repo's CLAUDE.md -->

## Workflow: devflow

For any coding task, start with the `devflow:devflow` skill to size it (Small / Medium / Large) and run only that tier's skills.
- Small: just do it with TDD (light mode OK), then verify. No plan, subagents, or Codex.
- Medium: inline plan, build sequentially, one Codex review, open a PR.
- Large: PLAN.md, Codex plan review, my approval, parallel subagents in worktrees, per-task Codex review, open a PR.
Codex (GPT) only reviews. It never writes code. Never claim done without showing test output.
