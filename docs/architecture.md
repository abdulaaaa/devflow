# Architecture

## Design goals

1. **Process proportional to risk.** A typo fix and an auth system shouldn't get the same pipeline.
2. **Independent review.** The model that wrote the code doesn't get the final say on whether it's correct.
3. **Evidence over claims.** Nothing is "done" without test output.
4. **Token discipline.** No always-on bootstrap, no subagents unless parallelism pays for them, and capped review loops.

## Tiers

| Tier | Signals | Pipeline |
|---|---|---|
| Small | 1-2 files, clear, easy to undo | tdd, then verify |
| Medium | 3+ files, or a new feature | inline plan, sequential build, one Codex review, PR |
| Large | Unfamiliar repo, security, data, hard to reverse, 5+ tasks | PLAN.md, Codex plan review, approval, parallel build, per-task review, final review, PR |

The router picks the lower tier when unsure. The user can always override it.

## Roles and why

- **Orchestrator (main session; Opus recommended).** Runs on whatever model the session uses, and the router suggests Opus for Large tasks. The only component that makes decisions: what to build, which findings to accept, when to merge. Keeping judgment in one place avoids agents negotiating with each other.
- **Implementer (Sonnet subagent).** Gets one task, one worktree, and one test command, never the full conversation. A small context keeps it cheap and on task. It can't push, merge, or touch files outside its task.
- **Reviewer (Codex, read-only).** Runs as `codex exec -s read-only`, with `-m $DEVFLOW_CODEX_MODEL` when that's set and Codex's default model otherwise, so it can read files and run `git diff`, but its sandbox blocks writes. That's the only rule in devflow enforced by tooling rather than instructions.

## The plan format

Each task in `PLAN.md` declares:

- **Files.** Two tasks touching the same file can't run in parallel, so one must depend on the other. That's what makes parallel execution safe.
- **Test.** The single behavior that proves the task works.
- **Depends on.** Used to group tasks into waves.

## Parallel execution (Large tier)

```
main
 └─ devflow/<slug>                 feature branch (becomes the PR)
     ├─ devflow/<slug>-T1  ← .worktrees/T1   (subagent)
     ├─ devflow/<slug>-T2  ← .worktrees/T2   (subagent)
     └─ ...
```

- Wave N is every task whose dependencies are merged. Max 3 subagents at a time.
- A wave with a single task is done by the orchestrator directly, since a subagent adds cost without adding parallelism.
- For each returned task: the orchestrator re-runs the tests itself, gets a Codex review of that task's diff, triages it, merges with `--no-ff`, then runs the full suite.
- `.worktrees/` is excluded through `.git/info/exclude`, so the user's `.gitignore` is never modified.

## Review protocol

1. `codex-review.sh` sends a fixed checklist (bugs, edge cases, error handling, security, weak tests, plan compliance) and requires one finding per line, ending in `VERDICT: APPROVE` or `VERDICT: REVISE`.
2. Claude marks every finding accepted or rejected, with a one-line reason. Codex's output is input, not a verdict.
3. Rounds are capped: Medium gets 1 re-review, Large gets 2 per task. Disagreement at the cap goes to the user.
4. If Codex is unavailable, Claude does a self-review and labels it as one.
5. `debug` uses the same script in `debug` mode after 2 failed fixes. Codex gets the bug, repro, error, and failed attempts, and answers with root cause, evidence, and a suggested fix instead of a verdict.

## What was cut compared to Superpowers, and why

| Superpowers | devflow | Reason |
|---|---|---|
| SessionStart bootstrap hook | CLAUDE.md snippet plus router skill | No token cost in non-coding sessions |
| Brainstorming as a separate mandatory step | Folded into `spec`, max 3 questions in one message | Fewer round trips |
| Worktrees for every task | Large tier only | Isolation only when running in parallel |
| Same-model review | Codex review | Independent blind spots |
| writing-skills meta-skill | Removed | Edit the Markdown directly |
| 14 skills | 7 skills | Merged overlapping skills |

## Files

```
.claude-plugin/plugin.json        plugin manifest
.claude-plugin/marketplace.json   lets the repo act as its own marketplace
skills/<name>/SKILL.md            the 7 skills
agents/implementer.md             Sonnet subagent definition
scripts/codex-review.sh           read-only Codex review (plan | code | debug)
tests/run-tests.sh                manifest, skill, and script tests
CLAUDE-snippet.md                 trigger rules for ~/.claude/CLAUDE.md
```
