<div align="center">

# devflow

**Claude writes the code. GPT checks it. Nobody grades their own homework.**

[![CI](https://github.com/abdulaaaa/devflow/actions/workflows/ci.yml/badge.svg)](https://github.com/abdulaaaa/devflow/actions/workflows/ci.yml)
![version](https://img.shields.io/badge/version-0.4.0-blue)
![license](https://img.shields.io/badge/license-MIT-green)
![Claude Code](https://img.shields.io/badge/Claude%20Code-plugin-d97757)

A tiered workflow plugin for Claude Code: the process scales with the task, and a different model reviews the code.

[Install](#installation) · [How it works](#how-it-works) · [Skills](#skills) · [Architecture](docs/architecture.md) · [Contributing](CONTRIBUTING.md)

</div>

---

## Why this exists

Coding agents are brilliant, fast, and deeply confident, including when they're wrong. Workflow plugins like [Superpowers](https://github.com/obra/superpowers) fix a lot of that by making the agent plan, test, and review before it ships.

But running the full ceremony on every task is like holding a design review to fix a typo. And when the same model writes the code *and* reviews it, it tends to nod along with itself.

devflow keeps the good parts and changes two things:

1. **The process scales with the task.** Typo? Just fix it and prove it works. Auth system? Plan, parallelize, review everything, open a PR.
2. **A different model does the reviewing.** Claude writes. Codex (GPT) reviews in a read-only sandbox. Different models, different blind spots, fewer bugs that make it to `main`.

## How it works

Every task gets sized first. Then it gets exactly as much process as it deserves.

```
                 ┌─────────── devflow (router) ───────────┐
                 │ "how big is this, really?"              │
                 └────┬──────────────┬──────────────┬──────┘
                   Small          Medium          Large
                     │               │               │
                    tdd        spec (chat plan)  spec (PLAN.md)
                     │               │           + Codex plan review
                   verify      build: one task   + your approval
                                at a time            │
                                     │          build: parallel Sonnet
                               review: one      subagents in worktrees,
                               Codex review     a Codex review per task
                                     │               │
                               ship: PR         ship: final review, PR
```

| Tier | Looks like | What happens |
|---|---|---|
| **Small** | "Fix the off-by-one in `paginate()`" | Write a test, fix it, show it passing. That's it. |
| **Medium** | "Add input validation to signup" | Quick plan in chat, build, one Codex review, PR. |
| **Large** | "Add JWT auth" / "Migrate the database" | Written plan, Codex reviews the plan, you approve, parallel agents build, every task reviewed, PR. |

When in doubt, devflow picks the smaller tier. You can always say "treat this as Large".

### The cast

| Role | Default model | Job |
|---|---|---|
| **Orchestrator** | Your session's model (Opus recommended) | Plans, delegates, judges reviews, merges, ships. The only one allowed to make decisions. |
| **Implementer** | Claude Sonnet (subagent) | Gets one task and one worktree. Writes tests first. Doesn't push, doesn't merge, doesn't wander off. |
| **Reviewer** | Codex's default GPT model | Reads everything, writes nothing. Its sandbox literally won't let it. |

All three are configurable. See [Choosing models](#choosing-models).

## Skills

| Skill | What it does |
|---|---|
| `devflow` | Router. Sizes the task and picks which skills run. |
| `spec` | Asks up to 3 clarifying questions (in one message, not a 20-question interview), then plans. Large tasks get a `PLAN.md`, a Codex plan review, and your sign-off. |
| `tdd` | Red, green, refactor. Strict for logic, relaxed for CSS. Never edits a test just to make it pass. |
| `build` | Medium: one task at a time. Large: waves of up to 3 parallel subagents in git worktrees, each verified, reviewed, and merged. |
| `review` | Codex reviews, Claude decides. Every finding gets accepted or rejected with a reason. Review rounds are capped, so nobody argues forever. |
| `debug` | Reproduce, hypothesize, change one thing. Two failed fixes and Codex gets called in for a fresh pair of eyes. |
| `ship` | Won't say "done" without test output. Then it pushes and opens a PR with the receipts. |

## Installation

### Prerequisites

```bash
npm i -g @openai/codex && codex login    # Codex CLI, signed in with ChatGPT
brew install gh && gh auth login         # GitHub CLI, for opening PRs
```

### Install the plugin

In Claude Code:

```
/plugin marketplace add abdulaaaa/devflow
/plugin install devflow@devflow
/reload-plugins
```

> **Using Superpowers?** Disable it while devflow is active. Both plugins try to take over every coding task, and running them together gives Claude conflicting instructions. You can toggle either one in the `/plugin` menu, so it's easy to switch back and compare.

Then add the contents of [`CLAUDE-snippet.md`](CLAUDE-snippet.md) to `~/.claude/CLAUDE.md`. That's what makes Claude reach for devflow on coding tasks, with no session-start hook and no token cost when you're not coding.

### Check that it works

Open any git repo, start Claude Code, and ask for something Medium-sized:

```
add input validation to the signup form
```

You should see Claude state a tier, plan in chat, write tests, get a Codex review, and offer to open a PR. If it skips straight to writing code, check that the CLAUDE.md snippet is in place.

## Example

What a Large task looks like from your side:

```
you:     add JWT auth to the API
claude:  Tier: Large (auth, 4 tasks). Two questions first: cookies or headers?
         Do you need refresh tokens?
you:     headers, no refresh tokens
claude:  PLAN.md written. Codex flagged a missing token-expiry test, so I added it.
         T1 user model · T2 password hashing · T3 login endpoint · T4 route guard
         Approve?
you:     go
claude:  Wave 1: T1 merged, T2 merged (Codex: 3 found, 2 fixed, 1 rejected as out of scope)
         Wave 2: T3 merged   Wave 3: T4 merged
         All 31 tests pass. Final review is clean. Push and open a PR?
```

See [`examples/PLAN.example.md`](examples/PLAN.example.md) for a full plan.

## Configuration

| To change | Edit |
|---|---|
| Tier thresholds | `skills/devflow/SKILL.md` |
| Review round caps | `skills/review/SKILL.md` |
| Max parallel subagents (default 3) | `skills/build/SKILL.md` |
| What Codex checks for | `scripts/codex-review.sh` |
| Which models run each role | See [Choosing models](#choosing-models) |

Everything is plain Markdown and one shell script. No build step, no framework, no surprises.

### Choosing models

| Role | How to set it |
|---|---|
| **Orchestrator** | Whatever your Claude Code session runs on. Use `/model opus` before big tasks. On a Large task, devflow suggests switching if you're on something else, but it won't block. |
| **Implementer** | The `model:` line in `agents/implementer.md`. Defaults to `sonnet`. Use `opus` for harder tasks or `haiku` to save tokens. |
| **Reviewer** | The `DEVFLOW_CODEX_MODEL` environment variable, passed to Codex as `-m`. If it's unset, Codex uses its default from `~/.codex/config.toml`. |

To pin the reviewer model, add this to `~/.zshrc` (or `~/.bashrc`) and restart your terminal:

```bash
export DEVFLOW_CODEX_MODEL=<model-name>
```

Use any model name your Codex CLI accepts. Every review starts with a `Reviewer:` line, so you can always see which model checked your code.

## Updating

```
/plugin marketplace update devflow
```

> **Installed before 0.4.0?** The marketplace was renamed from `devflow-local` to `devflow`. Run `/plugin marketplace remove devflow-local`, then follow [Install the plugin](#install-the-plugin) again.

## FAQ

**Does Codex ever write code?**
No. It runs with `-s read-only`. It can read files and run `git diff`, and that's about it.

**Do I need both a Claude and a ChatGPT subscription?**
Yes. Claude does the work, Codex does the reviews. Without Codex, devflow falls back to a clearly labeled self-review.

**Isn't this a lot of tokens?**
Less than you'd think. Small tasks skip planning, subagents, and Codex entirely. The router defaults to the smaller tier, and review rounds are capped.

**What if Codex and Claude disagree?**
Claude decides, writes down why, and anything still contested at the round cap goes to you. You're the tiebreaker.

**Can I use it for class projects?**
Technically, yes. Check your course's AI policy first.

## Limitations

- Skills guide Claude's behavior but can't force it. The one rule enforced by tooling is that Codex can't write.
- Large tasks still cost real tokens: Opus, plus up to 3 Sonnet agents, plus Codex reviews.
- Claude Code only, for now.

## Contributing

Bug reports, ideas, and PRs are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md). Run `bash tests/run-tests.sh` before opening a PR.

## Credits

Inspired by [Superpowers](https://github.com/obra/superpowers) by Jesse Vincent and Prime Radiant. Review integration is built on the [Codex CLI](https://github.com/openai/codex).

## License

[MIT](LICENSE) © 2026 Abdul Wajid Arikattayil
