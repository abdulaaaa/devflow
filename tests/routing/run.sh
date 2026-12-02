#!/usr/bin/env bash
# Routing eval: run each case in cases.jsonl through headless Claude Code and
# save the stream-json transcript. Score with: python3 score.py <out_dir>
#
# Usage: bash tests/routing/run.sh <out_dir> [reps=1] [parallel=4] [case_id_filter]
# Env:   MODEL (default: opus), MAX_TURNS (default: 8)
#
# Isolation: --setting-sources project,local skips ~/.claude (global CLAUDE.md
# and installed plugins), --plugin-dir loads this repo's working tree, and each
# run gets a throwaway copy of fixture/ (which carries the CLAUDE.md snippet).
# Only read-only tools are allowed, so runs stop at sizing and early exploration.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
OUT="${1:?usage: run.sh <out_dir> [reps] [parallel] [filter]}"
REPS="${2:-1}"; PAR="${3:-4}"; FILTER="${4:-}"
MODEL="${MODEL:-opus}"; MAX_TURNS="${MAX_TURNS:-8}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"

run_one() {
  local id="$1" rep="$2" prompt="$3"
  local dest="$OUT/$id.$rep.jsonl"
  [ -s "$dest" ] && return 0
  local work; work="$(mktemp -d)"
  cp -R "$HERE/fixture/." "$work/"
  (cd "$work" && git init -q && git add -A && git -c user.name=eval -c user.email=eval@example.com commit -qm init)
  (cd "$work" && claude -p "$prompt" \
      --output-format stream-json --verbose \
      --setting-sources project,local --strict-mcp-config \
      --plugin-dir "$ROOT" --model "$MODEL" --max-turns "$MAX_TURNS" \
      --allowedTools "Skill" "Read" "Grep" "Glob" "Bash(ls:*)" "Bash(cat:*)" "Bash(grep:*)" "Bash(find:*)" "Bash(git log:*)" "Bash(git status:*)" \
      > "$dest.tmp" 2>/dev/null) || true
  mv "$dest.tmp" "$dest"
  rm -rf "$work"
  echo "done $id.$rep"
}
export -f run_one
export HERE ROOT OUT MODEL MAX_TURNS

python3 - "$HERE/cases.jsonl" "$REPS" "$FILTER" <<'EOF' | xargs -0 -n3 -P "$PAR" bash -c 'run_one "$0" "$1" "$2"'
import json, sys
path, reps, filt = sys.argv[1], int(sys.argv[2]), sys.argv[3]
for line in open(path):
    c = json.loads(line)
    if filt and filt not in c["id"]:
        continue
    for r in range(1, reps + 1):
        sys.stdout.write(f"{c['id']}\0{r}\0{c['prompt']}\0")
EOF
