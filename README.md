# devflow

A lightweight, Superpowers-style workflow plugin for Claude Code.

- **Claude Opus** orchestrates: plans, dispatches work, judges reviews, ships.
- **Claude Sonnet** subagents implement tasks in parallel git worktrees (Large tier only).
- **Codex (GPT)** reviews plans and diffs, read-only. It never writes code.
- The process scales with task size: Small, Medium, or Large.

## Skills

| Skill | Purpose |
|---|---|
| `devflow` | Router. Sizes the task and picks which skills run. |
| `spec` | Clarify, then plan. PLAN.md plus Codex plan review for Large tasks. |
| `tdd` | Red-green-refactor. Strict for logic code, light for UI, config, and scripts. |
| `build` | Executes the plan: sequential for Medium, parallel worktree subagents for Large. |
| `review` | Codex cross-model review, with Claude triaging each finding. |
| `debug` | Reproduce first, one hypothesis at a time, Codex root-cause help after 2 failed fixes. |
| `ship` | Verification gate, final review, push, `gh pr create`, worktree cleanup. |

Agent: `implementer` (Sonnet). Script: `scripts/codex-review.sh`.

## Install

```bash
# 1. Prerequisites
npm i -g @openai/codex && codex login      # sign in with your ChatGPT account
gh auth login                              # for opening PRs

# 2. Unzip somewhere permanent, e.g. ~/tools/devflow, then make the script executable
chmod +x ~/tools/devflow/scripts/codex-review.sh
```

In Claude Code (from GitHub, on any machine):

```
/plugin uninstall superpowers               # avoid conflicting instructions
/plugin marketplace add <your-github-username>/devflow
/plugin install devflow@devflow-local
/reload-plugins
```

Or from a local clone while you're editing it: `/plugin marketplace add ~/tools/devflow`.
After pushing changes to GitHub, run `/plugin marketplace update devflow-local` to pull them.

3. Paste `CLAUDE-snippet.md` into `~/.claude/CLAUDE.md`.

Optional: also install OpenAI's official plugin for manual reviews (`/codex:review`, `/codex:adversarial-review`):
`/plugin marketplace add openai/codex-plugin-cc` then `/plugin install codex@openai-codex`. Keep its review gate **off**, since devflow already decides when to review.

## Smoke test

```bash
cd some-git-repo && echo "// test" >> README.md
~/tools/devflow/scripts/codex-review.sh code
git checkout README.md
```

You should see findings (or "No issues found.") followed by a `VERDICT:` line. If you see `CODEX_FAILED`, check `codex --version` and `codex exec --help`. Older Codex CLIs may use different flag names for `-s read-only` or `--output-last-message`; adjust the one `codex exec` line in the script.

## Customize

- Change the tier thresholds in `skills/devflow/SKILL.md`.
- Change the review caps in `skills/review/SKILL.md`.
- Change the parallelism (default max 3) in `skills/build/SKILL.md`.
