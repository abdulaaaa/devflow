#!/usr/bin/env bash
# devflow: read-only Codex review.
#   codex-review.sh code [BASE_REF]   review diff vs BASE_REF (committed + uncommitted), or uncommitted only if omitted
#   codex-review.sh plan [PLAN_FILE]  review a plan file (default PLAN.md)
#   codex-review.sh debug "<bug>"     ask for the root cause of a bug (description, repro, error, attempts)
# Optional: set DEVFLOW_CODEX_MODEL to pick the reviewer model (passed as `codex exec -m`).
#           Unset means Codex's own default from ~/.codex/config.toml.
# Prints a "Reviewer:" line, then Codex's final message. Exit 2 = codex unavailable, 3 = codex run failed.
set -euo pipefail

if ! command -v codex >/dev/null 2>&1; then
  echo "CODEX_UNAVAILABLE: codex CLI not found. Install: npm i -g @openai/codex && codex login"
  exit 2
fi

mode="${1:-code}"
FORMAT='Output format: one finding per line as
[HIGH|MED|LOW] file:line - problem - suggested fix
Skip style nitpicks and formatting. If there are no real issues, say "No issues found."
End with exactly one line: VERDICT: APPROVE or VERDICT: REVISE'

case "$mode" in
  plan)
    file="${2:-PLAN.md}"
    [ -f "$file" ] || { echo "Plan file not found: $file"; exit 1; }
    prompt="You are a senior engineer reviewing an implementation plan. Read $file and the relevant parts of this repo. Find: wrong assumptions about the existing code, missing edge cases, security or data-loss risks, tasks that are not actually independent (shared files), missing tests, and simpler alternatives. Do NOT edit any files.
$FORMAT"
    ;;
  code)
    base="${2:-}"
    if [ -n "$base" ]; then
      scope="Run \`git diff $base\` (changes since $base, including uncommitted work) and \`git status --short\` for untracked files."
    else
      scope="Run \`git diff HEAD\` and \`git status --short\` to see all uncommitted changes, including untracked files."
    fi
    plan_hint=""
    [ -f PLAN.md ] && plan_hint="Also read PLAN.md and flag anything that does not match the plan."
    prompt="You are a senior engineer reviewing a pull request. $scope Read surrounding code as needed. $plan_hint Focus on: bugs and logic errors, unhandled edge cases, error handling, security issues, missing or weak tests, and tests that do not actually test the behavior. Do NOT edit any files.
$FORMAT"
    ;;
  debug)
    bug="${2:-}"
    [ -n "$bug" ] || { echo "Bug description required: $0 debug \"<bug, repro, error, attempts>\""; exit 1; }
    prompt="You are a senior engineer helping debug a problem in this repo. $bug
Find the root cause. Read code and run read-only commands as needed. Do NOT edit any files.
Answer with exactly three sections: Root cause (one or two sentences), Evidence (file:line references), Suggested fix."
    ;;
  *)
    echo "Usage: $0 code [BASE_REF] | plan [PLAN_FILE] | debug \"<bug description>\""; exit 1 ;;
esac

model="${DEVFLOW_CODEX_MODEL:-}"
args=(exec -s read-only)
if [ -n "$model" ]; then
  args+=(-m "$model")
  echo "Reviewer: Codex (model: $model)"
else
  echo "Reviewer: Codex (model: Codex default)"
fi

out="$(mktemp -t codex-review.XXXXXX)"
log="$out.log"
if ! codex "${args[@]}" --output-last-message "$out" "$prompt" >"$log" 2>&1; then
  echo "CODEX_FAILED: codex exec exited non-zero. Last log lines:"
  tail -n 20 "$log"
  exit 3
fi

if [ -s "$out" ]; then
  cat "$out"
else
  # Older CLI without --output-last-message support: fall back to the raw log tail.
  tail -n 60 "$log"
fi
rm -f "$out" "$log"
