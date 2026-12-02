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

### Routing eval

If you change the router (`skills/devflow/SKILL.md`) or a skill description, measure it. The eval runs 22 labelled prompts through headless Claude Code against your working tree and checks the tier it picks:

```bash
bash tests/routing/run.sh /tmp/routing-run 3      # 22 cases x 3 reps, uses your Claude plan
python3 tests/routing/score.py /tmp/routing-run   # accuracy, confusion matrix, misses
```

Don't edit the skill while a run is in progress: every run loads the working tree. Rate-limited runs are reported as errors and excluded, so delete them and rerun (`run.sh` skips transcripts that already exist). Include the before and after scores in your PR.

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
