# Contributing to devflow

Thanks for helping out. Here's how to make that go smoothly.

## Ways to help

- **Report a bug.** Open an issue with the bug report template. Include the tier devflow picked and what you expected instead.
- **Suggest a change.** Open an issue with the feature request template before writing a large PR, so we can agree on the approach first.
- **Fix something.** Small fixes (typos, broken links, clearer wording) can go straight to a PR.

## Development setup

```bash
git clone https://github.com/abdulaaaa/devflow.git
cd devflow
bash tests/run-tests.sh
```

To try your changes in Claude Code, install from your local clone:

```
/plugin marketplace add /absolute/path/to/devflow
/plugin install devflow@devflow-local
```

After editing, run `/plugin marketplace update devflow-local` and `/reload-plugins`.

## Guidelines

- **Keep it lightweight.** devflow exists to be the smaller option. A new skill or step needs a strong reason, and making an existing skill shorter is always welcome.
- **Codex stays read-only.** PRs that let the reviewer write code won't be merged.
- **Test behavior, not just syntax.** If you change a skill, describe in the PR how you tried it in a real Claude Code session and what happened.
- **One change per PR.** Easier to review, easier to revert.
- **Run the tests.** `bash tests/run-tests.sh` must pass, and CI runs it again on every PR.

## Commit messages

Use the imperative mood and say what changed: `Add plan-review retry cap`, not `fixed stuff`.

## Code of conduct

By participating, you agree to follow the [Code of Conduct](CODE_OF_CONDUCT.md).
