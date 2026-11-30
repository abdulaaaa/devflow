---
name: review
description: Use after implementing a devflow task or before shipping. Gets a read-only Codex (GPT) review of the diff, then triages each finding critically: accept and fix, or reject with a reason.
---

# review: cross-model review by Codex

Codex reviews. Claude decides. Codex never edits files.

## 1. Run the review

```bash
# Medium: full diff vs the branch you started from
bash "${CLAUDE_PLUGIN_ROOT}/scripts/codex-review.sh" code <base-branch>

# Uncommitted changes only
bash "${CLAUDE_PLUGIN_ROOT}/scripts/codex-review.sh" code
```

The reviewer model comes from `DEVFLOW_CODEX_MODEL`, or Codex's own default if it's unset. The script's first line, `Reviewer:`, names the model. Include it in your report.

If the script prints `CODEX_UNAVAILABLE` or `CODEX_FAILED`, tell the user once (usually the fix is `codex login`). Then do one careful self-review pass against the same checklist and label it clearly as a self-review, not a cross-model review.

## 2. Triage every finding

For each finding, decide:
- **Accept:** it's a real bug, a spec mismatch, a missing edge case, or a security issue. Fix it.
- **Reject:** it's wrong, out of scope, a style preference, or it conflicts with the plan. Write a one-line reason.

Don't accept findings just because Codex said so, and don't reject them to avoid work. If a finding is uncertain and high-stakes, write a test that settles it.

## 3. Fix, verify, re-review (capped)

- Fix the accepted findings, then re-run the tests.
- Re-review only if the fixes were substantial. Caps: **Medium 1 re-review, Large 2 per task.**
- If the cap is hit with open disagreements, stop and list them for the user.

## 4. Report (keep it short)

```
Codex review: 4 findings
FIXED: off-by-one in paginate() (api.py:42)
FIXED: missing null check on user.email
REJECTED: "use a class instead of functions", style, out of scope
REJECTED: "add caching", not in plan
```
