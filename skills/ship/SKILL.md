---
name: ship
description: Use to finish any devflow task. Requires test evidence before claiming done. For Medium and Large, runs a final Codex branch review, pushes the branch, opens a PR with gh, and cleans up worktrees.
---

# ship: verify, push, open a PR

## Verification gate (every tier, never skip)

- Run the full relevant test suite plus the build or lint, if the project has them.
- Show the commands and the tail of their output.
- Never say "done", "fixed", or "works" without that evidence. If something couldn't be verified, say so plainly.

**Small tier stops here.** Commit if the user wants it. Push and open a PR only if asked.

## Medium and Large

### 1. Final review (Large only, since Medium already ran `review`)

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/codex-review.sh" code <base-branch>
```

This is one round on the whole branch, aimed at integration issues between tasks. Triage it per the `review` skill and fix anything you accept. Then re-run the verification gate.

### 2. Confirm, then push

Show a one-screen summary (what changed, test results, review outcome) and ask: **"Push and open a PR?"** Skip the question only if the user already said to ship it.

```bash
git push -u origin <feature-branch>
```

- Never push to `main` or `master` directly.
- Never force-push unless the user asks.
- If there's no remote, tell the user and stop after committing.

### 3. Open the PR

```bash
gh pr create --base <base-branch> --head <feature-branch> --title "<concise title>" --body-file <tmpfile>
```

The PR body covers:
- **Summary:** 2-4 bullets
- **Tests:** commands run and the results
- **Codex review:** findings fixed, and findings rejected with reasons
- **Notes:** follow-ups and known limitations

If `gh` is missing or not authenticated, print the compare URL and the PR body for the user to paste.

### 4. Clean up (Large only)

```bash
git worktree list
git worktree remove .worktrees/<task-id>     # for each task worktree
git branch -d devflow/<slug>-<task-id>       # for each merged task branch
git worktree prune
```

Only remove worktrees whose branches were merged. Keep the feature branch, since it's the PR.

### 5. Final report

Give the PR link, plus one line on anything the user should check by hand.
