# Release notes

## 0.1.0 (2026-11-29)

First release.

- Seven skills: `devflow` (router), `spec`, `tdd`, `build`, `review`, `debug`, `ship`.
- Tiered process: Small, Medium, and Large tasks get proportionally more process.
- Parallel Sonnet `implementer` subagents in git worktrees for Large tasks.
- Read-only Codex (GPT) review of plans and diffs through `scripts/codex-review.sh`.
- `ship` pushes the branch and opens a PR with test evidence and the review record.
- Test suite and CI (manifest validation, skill frontmatter checks, shellcheck, review-script tests with a stubbed Codex).
