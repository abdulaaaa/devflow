# devflow

[![CI](https://github.com/abdulaaaa/devflow/actions/workflows/ci.yml/badge.svg)](https://github.com/abdulaaaa/devflow/actions/workflows/ci.yml)
![version](https://img.shields.io/badge/version-0.1.0-blue)
![license](https://img.shields.io/badge/license-MIT-green)

**A lightweight, Superpowers-style workflow plugin for Claude Code, with cross-model review.**

Claude writes the code. Codex (GPT) checks it. The process scales with the size of the task, so a one-line fix doesn't go through the same pipeline as a new feature.

## Why

Agent workflow plugins like [Superpowers](https://github.com/obra/superpowers) make coding agents far more reliable by enforcing planning, TDD, and review. But running the full pipeline on every task is slow and burns tokens, and having a model review its own code means its blind spots survive.

devflow keeps the parts that matter and changes two things:

1. **Tiered process.** Every task is sized Small, Medium, or Large first. Only Large tasks get written plans, parallel subagents, and per-task reviews.
2. **Cross-model review.** Plans and diffs are reviewed by Codex (GPT), in a read-only sandbox. A different model catches different mistakes.

## How it works

```
                 ┌─────────── devflow (router) ───────────┐
                 │ size the task, then pick a tier         │
                 └────┬──────────────┬──────────────┬──────┘
                   Small          Medium          Large
                     │               │               │
                    tdd        spec (chat plan)  spec (PLAN.md)
                     │               │           + Codex plan review
                ship: verify   build: one task   + your approval
                                at a time            │
                                     │          build: parallel Sonnet
                               review: one      subagents in worktrees,
                               Codex review     a Codex review per task
                                     │               │
                               ship: PR         ship: final review, PR
```

| Role | Model | Job |
|---|---|---|
| Orchestrator | Claude Opus (main session) | Plans, dispatches, judges review findings, merges, ships |
| Implementer | Claude Sonnet (subagent) | One task, one worktree, TDD, commit (Large tier only) |
| Reviewer | Codex / GPT | Reviews plans and diffs, read-only. **Never writes code.** |

For the full design, see [docs/architecture.md](docs/architecture.md).

## Skills

| Skill | What it does |
|---|---|
| `devflow` | Router. Sizes the task and picks which skills run. |
| `spec` | Asks up to 3 clarifying questions, then plans. For Large tasks: a `PLAN.md` with files, test, and dependencies per task, plus a Codex plan review and your approval. |
| `tdd` | Red-green-refactor. Strict for logic code, light for UI, config, and scripts. Never edits a test just to make it pass. |
| `build` | Medium: sequential in your session. Large: waves of up to 3 parallel subagents in git worktrees, each verified, reviewed, and merged. |
| `review` | Codex review, then Claude accepts or rejects every finding with a reason. Review rounds are capped. |
| `debug` | Reproduce, one hypothesis, one change. After 2 failed fixes, Codex finds the root cause. Ends with a regression test. |
| `ship` | Won't say "done" without test output. Final branch review, push, `gh pr create`, worktree cleanup. |

## Installation

### Prerequisites

```bash
npm i -g @openai/codex && codex login    # Codex CLI, signed in with ChatGPT
brew install gh && gh auth login         # GitHub CLI, for opening PRs
```

### Claude Code

```
/plugin marketplace add abdulaaaa/devflow
/plugin install devflow@devflow-local
/reload-plugins
```

> **Using Superpowers?** Disable it while devflow is active. Both plugins try to take over every coding task, and running them together gives Claude conflicting instructions. You can toggle either one in the `/plugin` menu, so it's easy to switch back and compare.

Then add the contents of [`CLAUDE-snippet.md`](CLAUDE-snippet.md) to `~/.claude/CLAUDE.md`. That's what makes Claude reach for devflow on coding tasks, with no session-start hook and no token cost when you aren't coding.

### Verify

Start a session in any git repo and ask for something Medium-sized, like "add input validation to the signup form". Claude should state a tier, plan in chat, implement with tests, run a Codex review, and offer to open a PR.

To test the review script on its own:

```bash
cd some-git-repo && echo "// test" >> README.md
bash ~/path/to/devflow/scripts/codex-review.sh code   # from a clone of this repo
git checkout README.md
```

## Updating

```
/plugin marketplace update devflow-local
```

## Customizing

| To change | Edit |
|---|---|
| Tier thresholds | `skills/devflow/SKILL.md` |
| Review round caps | `skills/review/SKILL.md` |
| Max parallel subagents (default 3) | `skills/build/SKILL.md` |
| Review prompt and checklist | `scripts/codex-review.sh` |

## Development

```bash
git clone https://github.com/abdulaaaa/devflow.git && cd devflow
bash tests/run-tests.sh                        # validates manifests, skills, and the review script
/plugin marketplace add ~/path/to/devflow      # in Claude Code: install from your local clone
```

CI runs the same tests and `shellcheck` on every push.

## Limitations

- Skills shape Claude's behavior but don't force it. The one rule enforced at the tool level is that Codex can't write: it runs with `-s read-only`.
- Large tasks still cost real tokens: Opus, plus up to 3 Sonnet agents, plus Codex reviews. The router defaults to the lower tier for that reason.
- Requires a ChatGPT plan (for Codex) in addition to a Claude plan.

## Credits

Inspired by [Superpowers](https://github.com/obra/superpowers) by Jesse Vincent and Prime Radiant. Codex review integration builds on the [Codex CLI](https://github.com/openai/codex).

## License

MIT. See [LICENSE](LICENSE).
