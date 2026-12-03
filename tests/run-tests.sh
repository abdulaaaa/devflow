#!/usr/bin/env bash
# devflow test suite. Run from anywhere: bash tests/run-tests.sh
# shellcheck disable=SC2015  # "A && ok || bad" is intentional: ok() never fails
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/scripts/codex-review.sh"
pass=0; fail=0
ok()  { echo "  ✓ $1"; pass=$((pass+1)); }
bad() { echo "  ✗ $1"; fail=$((fail+1)); }

echo "Manifests"
for f in .claude-plugin/plugin.json .claude-plugin/marketplace.json; do
  if python3 -m json.tool "$ROOT/$f" >/dev/null 2>&1; then ok "$f is valid JSON"; else bad "$f is invalid JSON"; fi
done
name=$(python3 -c "import json;print(json.load(open('$ROOT/.claude-plugin/plugin.json'))['name'])" 2>/dev/null)
mname=$(python3 -c "import json;print(json.load(open('$ROOT/.claude-plugin/marketplace.json'))['plugins'][0]['name'])" 2>/dev/null)
[ "$name" = "$mname" ] && ok "plugin name matches marketplace entry ($name)" || bad "plugin name '$name' != marketplace '$mname'"

echo "Versions and naming"
ver=$(python3 -c "import json;print(json.load(open('$ROOT/.claude-plugin/plugin.json'))['version'])" 2>/dev/null)
badge=$(sed -n 's/.*badge\/version-\([0-9][0-9.]*\)-.*/\1/p' "$ROOT/README.md" | head -n1)
[ "$ver" = "$badge" ] && ok "README badge matches plugin.json ($ver)" || bad "README badge '$badge' != plugin.json '$ver'"
if [ -f "$ROOT/CHANGELOG.md" ]; then
  logv=$(sed -n 's/^## \([0-9][0-9.]*\).*/\1/p' "$ROOT/CHANGELOG.md" | head -n1)
  [ "$ver" = "$logv" ] && ok "newest CHANGELOG release matches plugin.json ($ver)" || bad "CHANGELOG newest '$logv' != plugin.json '$ver'"
else
  bad "CHANGELOG.md missing"
fi
mkt=$(python3 -c "import json;print(json.load(open('$ROOT/.claude-plugin/marketplace.json'))['name'])" 2>/dev/null)
[ "$mkt" = "devflow" ] && ok "marketplace is named devflow" || bad "marketplace named '$mkt', expected devflow"
for key in homepage repository keywords; do
  python3 -c "import json,sys;sys.exit(0 if json.load(open('$ROOT/.claude-plugin/plugin.json')).get('$key') else 1)" && ok "plugin.json has $key" || bad "plugin.json missing $key"
done
stale=$(grep -rln 'devflow@devflow-local\|update devflow-local\|Superpowers-style' "$ROOT/README.md" "$ROOT/CONTRIBUTING.md" "$ROOT/.claude-plugin" 2>/dev/null)
[ -z "$stale" ] && ok "no old install commands or Superpowers-style wording" || bad "stale wording in: $(echo "$stale" | tr '\n' ' ')"

echo "Skills"
for dir in "$ROOT"/skills/*/; do
  s=$(basename "$dir"); f="$dir/SKILL.md"
  if [ ! -f "$f" ]; then bad "$s: missing SKILL.md"; continue; fi
  [ "$(head -n1 "$f")" = "---" ] || { bad "$s: no frontmatter"; continue; }
  fm=$(awk 'NR>1 && /^---$/ {exit} NR>1 {print}' "$f")
  fname=$(echo "$fm" | sed -n 's/^name: *//p')
  desc=$(echo "$fm" | sed -n 's/^description: *//p')
  [ "$fname" = "$s" ] && ok "$s: name matches folder" || bad "$s: name '$fname' != folder '$s'"
  if [ -n "$desc" ] && [ ${#desc} -le 1024 ]; then ok "$s: description present (${#desc} chars)"; else bad "$s: description missing or over 1024 chars"; fi
done
count=$(find "$ROOT/skills" -name SKILL.md | wc -l | tr -d ' ')
[ "$count" = "7" ] && ok "7 skills present" || bad "expected 7 skills, found $count"

echo "No emojis"
emoji_hits=$(python3 - "$ROOT" <<'EOF'
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
pat = re.compile('[\u2600-\u27BF\u2B00-\u2BFF\uFE0F\U0001F300-\U0001FAFF]')
files = sorted(root.glob("skills/*/SKILL.md")) + sorted(root.glob("agents/*.md"))
for f in files:
    for n, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
        if pat.search(line):
            print(f"{f.relative_to(root)}:{n}")
EOF
)
[ -z "$emoji_hits" ] && ok "skills and agents contain no emojis" || bad "emojis found: $(echo "$emoji_hits" | tr '\n' ' ')"

echo "Skill content"
S="$ROOT/skills"
! grep -q 'Model check' "$S/devflow/SKILL.md" && ok "router has no model check (loaded every task)" || bad "router still has model check"
grep -q 'Model check' "$S/spec/SKILL.md" && ok "spec has the Large-tier model check" || bad "spec missing model check"
small_row=$(grep '^| \*\*Small\*\*' "$S/devflow/SKILL.md")
echo "$small_row" | grep -q 'No plan, subagents, Codex, or `ship`' && ok "Small tier skips ship" || bad "Small tier still runs ship"
ship_desc=$(sed -n 's/^description: *//p' "$S/ship/SKILL.md")
! echo "$ship_desc" | grep -qi 'any devflow task' && echo "$ship_desc" | grep -q 'Medium and Large' && ok "ship description scoped to Medium and Large" || bad "ship description still covers every tier"

echo "Agents"
f="$ROOT/agents/implementer.md"
grep -q '^model: sonnet' "$f" && ok "implementer uses sonnet" || bad "implementer model not sonnet"
grep -q '^name: implementer' "$f" && ok "implementer has name" || bad "implementer missing name"

echo "Review script"
bash -n "$SCRIPT" && ok "syntax OK" || bad "syntax error"
if command -v shellcheck >/dev/null 2>&1; then
  shellcheck "$SCRIPT" && ok "shellcheck clean" || bad "shellcheck warnings"
else
  echo "  - shellcheck not installed, skipped"
fi

T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir "$T/bin"
cat > "$T/bin/codex" <<'EOF'
#!/usr/bin/env bash
# Stub Codex: records args, writes a canned review to --output-last-message.
echo "$@" > "$STUB_ARGS"
while [ $# -gt 0 ]; do
  case "$1" in --output-last-message) out="$2"; shift 2;; *) shift;; esac
done
printf 'MED a.py:1 - stub finding - fix it\nVERDICT: REVISE\n' > "$out"
EOF
chmod +x "$T/bin/codex"
export STUB_ARGS="$T/args"
(
  cd "$T" && git init -q repo && cd repo || exit 1
  echo x > a.py && git add . && git -c user.email=t@t -c user.name=t commit -qm init
  echo y >> a.py
) >/dev/null

unset DEVFLOW_CODEX_MODEL
run() { (cd "$T/repo" && PATH="$T/bin:$PATH" bash "$SCRIPT" "$@"); }

outp=$(run code) && echo "$outp" | grep -q 'VERDICT: REVISE' && ok "code mode returns review" || bad "code mode failed"
grep -q -- '-s read-only' "$STUB_ARGS" && ok "code mode runs codex read-only" || bad "code mode not read-only"
grep -q 'git diff HEAD' "$STUB_ARGS" && ok "code mode reviews uncommitted diff" || bad "code mode prompt missing diff"

run code main >/dev/null && grep -q 'git diff main' "$STUB_ARGS" && ok "code mode with base ref" || bad "base ref not passed"

echo "Reviewer model"
outp=$(run code)
! grep -q -- ' -m ' "$STUB_ARGS" && ok "no -m flag when DEVFLOW_CODEX_MODEL is unset" || bad "-m passed without DEVFLOW_CODEX_MODEL"
echo "$outp" | grep -q 'Reviewer: Codex (model: Codex default)' && ok "reports default reviewer model" || bad "default model not reported"
outp=$(DEVFLOW_CODEX_MODEL=test-model run code)
grep -q -- '-m test-model' "$STUB_ARGS" && ok "DEVFLOW_CODEX_MODEL passed as -m" || bad "DEVFLOW_CODEX_MODEL not passed"
echo "$outp" | grep -q 'Reviewer: Codex (model: test-model)' && ok "reports chosen reviewer model" || bad "chosen model not reported"

echo "# plan" > "$T/repo/PLAN.md"
run plan >/dev/null && grep -q 'implementation plan' "$STUB_ARGS" && ok "plan mode" || bad "plan mode failed"
DEVFLOW_CODEX_MODEL=test-model run plan >/dev/null && grep -q -- '-m test-model' "$STUB_ARGS" && ok "plan mode honors DEVFLOW_CODEX_MODEL" || bad "plan mode ignores DEVFLOW_CODEX_MODEL"

(cd "$T/repo" && PATH="$T/bin:$PATH" bash "$SCRIPT" plan missing.md >/dev/null 2>&1); [ $? -eq 1 ] && ok "missing plan file exits 1" || bad "missing plan file not handled"

echo "Debug mode"
rm -f "$STUB_ARGS"
outp=$(run debug "Bug: total is off by one. Repro: pytest -k total")
grep -qs 'Bug: total is off by one. Repro: pytest -k total' "$STUB_ARGS" && ok "debug mode passes the bug description" || bad "debug description not passed"
grep -qs -- '-s read-only' "$STUB_ARGS" && ok "debug mode runs codex read-only" || bad "debug mode not read-only"
grep -qs 'root cause' "$STUB_ARGS" && ok "debug mode asks for root cause" || bad "debug prompt missing root cause"
echo "$outp" | grep -qs '^Reviewer: Codex' && ok "debug mode prints Reviewer line" || bad "debug mode missing Reviewer line"
DEVFLOW_CODEX_MODEL=test-model run debug "Bug: x" >/dev/null && grep -qs -- '-m test-model' "$STUB_ARGS" && ok "debug mode honors DEVFLOW_CODEX_MODEL" || bad "debug mode ignores DEVFLOW_CODEX_MODEL"
errout=$(cd "$T/repo" && PATH="$T/bin:$PATH" bash "$SCRIPT" debug 2>&1); [ $? -eq 1 ] && echo "$errout" | grep -qs "Bug description required" && ok "debug without description exits 1" || bad "debug without description not handled"
grep -qs 'codex-review.sh" debug' "$ROOT/skills/debug/SKILL.md" && ! grep -qs 'codex exec' "$ROOT/skills/debug/SKILL.md" && ok "debug skill uses the review script" || bad "debug skill calls codex directly"

(cd "$T/repo" && PATH="/usr/bin:/bin" bash "$SCRIPT" code >/dev/null 2>&1); [ $? -eq 2 ] && ok "no codex exits 2 (CODEX_UNAVAILABLE)" || bad "missing codex not handled"

echo "Routing eval scorer"
python3 -m unittest -q "$ROOT/tests/routing/test_score.py" >/dev/null 2>&1 && ok "score.py unit tests pass" || bad "score.py unit tests fail"
bash -n "$ROOT/tests/routing/run.sh" && ok "run.sh syntax OK" || bad "run.sh syntax error"
python3 -c "
import json,sys
c=[json.loads(l) for l in open('$ROOT/tests/routing/cases.jsonl')]
assert all(x['expected'] in ('Small','Medium','Large','None') for x in c)
assert len({x['id'] for x in c})==len(c)
" && ok "cases.jsonl valid (unique ids, known tiers)" || bad "cases.jsonl invalid"

echo
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
