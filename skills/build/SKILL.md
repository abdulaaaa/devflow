---
name: build
description: Use to execute a devflow plan. Medium runs tasks one at a time in this session. Large dispatches parallel devflow:implementer subagents in git worktrees, reviews each task, and merges.
---

# build: execute the plan

## Medium: run in this session

For each task in order: `tdd`, then commit (`git commit -m "<task>"`). After the last task, run `review` once on the full diff against the starting branch.

## Large: parallel subagents in worktrees

### Setup (once)

```bash
git status --porcelain            # must be clean; if not, ask the user to commit or stash
BASE=$(git rev-parse --abbrev-ref HEAD)    # usually main
SLUG=<short-feature-slug>
git switch -c devflow/$SLUG
grep -qxF '.worktrees/' .git/info/exclude || echo '.worktrees/' >> .git/info/exclude
```

`.git/info/exclude` keeps worktrees out of git without touching `.gitignore`.

### Waves

Group tasks into waves by `Depends on`. Wave 1 is every task with no dependencies. Each later wave is every task whose dependencies are merged. **Max 3 subagents in parallel.** If a wave has only 1 task, do it yourself in the feature branch instead of starting a subagent.

For each task in the wave:

```bash
git worktree add .worktrees/<task-id> -b devflow/$SLUG-<task-id> devflow/$SLUG
```

Then dispatch the `devflow:implementer` subagent with only this:
- The task block from PLAN.md, verbatim
- The absolute worktree path
- The test command
- Any interfaces from earlier tasks it must use (signatures only)

Send all of a wave's dispatches in one message so they run in parallel.

### When each implementer returns

1. **Verify it yourself.** Run the test command in that worktree. Don't trust the report alone.
2. **Review:** from inside the worktree, run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/codex-review.sh" code devflow/$SLUG`, then triage per the `review` skill (max 2 rounds per task). Fix accepted findings yourself if small; send them back to the same implementer if not.
3. **Merge:** from the main checkout, `git merge --no-ff devflow/$SLUG-<task-id> -m "Merge <task-id>: <name>"`. Resolve any conflicts yourself, then run the full test suite.
4. If a task is blocked or failed twice, stop that task, tell the user, and continue with tasks that don't depend on it.

### After the last wave

Run the full test suite on `devflow/$SLUG`, then hand off to `ship`. Leave worktree cleanup to `ship`.

## Status updates

After each wave, give one line per task, for example: `T2 ✅ merged (Codex: 3 found, 2 fixed, 1 rejected)`.
