# Release notes

## 0.3.0 (2026-11-30)

- The Large-tier model check moved from the router into `spec`, so Small and Medium tasks no longer load it.
- Small tasks finish in `tdd` with test output shown and no longer load `ship`. `ship` now covers Medium and Large only.
- Review round caps are stated only in `review`. The router and `build` point to it.
- `codex-review.sh` has a new `debug` mode. The `debug` skill uses it instead of calling `codex exec` directly, so it gets the same `Reviewer:` line and unavailable-Codex handling.

## 0.2.0 (2026-11-30)

- Choose the reviewer model with the `DEVFLOW_CODEX_MODEL` environment variable (passed to Codex as `-m`). Every review now starts with a `Reviewer:` line naming the model.
- The router suggests `/model opus` on Large tasks when the session runs on a different model. It never blocks.
- `debug` passes the same reviewer model to Codex.
- README: "Played by" is now "Default model", plus a new Choosing models section.
- Removed emojis from skills and the README example. Review reports now use `FIXED:` / `REJECTED:`. A test keeps emojis out of skills and agents.

## 0.1.0 (2026-11-29)

First release.

- Seven skills: `devflow` (router), `spec`, `tdd`, `build`, `review`, `debug`, `ship`.
- Tiered process: Small, Medium, and Large tasks get proportionally more process.
- Parallel Sonnet `implementer` subagents in git worktrees for Large tasks.
- Read-only Codex (GPT) review of plans and diffs through `scripts/codex-review.sh`.
- `ship` pushes the branch and opens a PR with test evidence and the review record.
- Test suite and CI (manifest validation, skill frontmatter checks, shellcheck, review-script tests with a stubbed Codex).
