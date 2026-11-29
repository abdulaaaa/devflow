# Security policy

## Supported versions

Only the latest release gets fixes.

## Reporting a vulnerability

Please **don't** open a public issue for security problems. Use GitHub's private reporting instead: go to the **Security** tab of this repo and click **Report a vulnerability**.

Include what you found, how to reproduce it, and what impact you think it has. You'll get a reply within a week.

## Scope

devflow runs shell commands through Claude Code and the Codex CLI on your machine. The issues that matter most:

- Anything that lets the Codex reviewer write files or escape its read-only sandbox
- Anything that makes devflow push, force-push, or delete branches without the user's confirmation
- Command injection through plan files, branch names, or task text passed to `scripts/codex-review.sh`
