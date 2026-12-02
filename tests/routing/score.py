"""Score routing-eval transcripts produced by run.sh.

Usage: python3 tests/routing/score.py <runs_dir> [cases.jsonl]

Per run it checks:
  - router: was the devflow:devflow skill invoked?
  - tier:   the first "Tier: <Small|Medium|Large>" line (None if never stated)
  - skills: the devflow skills loaded after the router, judged against the
            tier the router chose (Small must not load spec/build/review/ship;
            Medium/Large must reach spec before build/tdd/review/ship).
Expected "None" means a non-coding prompt: correct only if the router never ran.
"""
import glob
import json
import os
import re
import sys

TIERS = ["Small", "Medium", "Large"]
TIER_RE = re.compile(r"\bTier\b[\s*:_]{0,6}(small|medium|large)\b", re.I)
ROUTER = "devflow:devflow"
PLANNING = {"devflow:spec", "devflow:build", "devflow:review", "devflow:ship"}
WORK = {"devflow:build", "devflow:tdd", "devflow:review", "devflow:ship"}


def parse(path):
    router, tier, skills_after = False, None, []
    turns = cost = None
    error = True  # stays True unless a clean result event is seen
    with open(path) as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                e = json.loads(line)
            except json.JSONDecodeError:
                continue
            if e.get("type") == "result":
                turns, cost = e.get("num_turns"), e.get("total_cost_usd")
                # Hitting --max-turns is expected (sizing happens early); anything else is a failed run.
                error = bool(e.get("is_error")) and e.get("subtype") != "error_max_turns"
            if e.get("type") != "assistant":
                continue
            for b in e.get("message", {}).get("content", []):
                if b.get("type") == "text" and tier is None:
                    m = TIER_RE.search(b.get("text", ""))
                    if m:
                        tier = m.group(1).capitalize()
                elif b.get("type") == "tool_use" and b.get("name") == "Skill":
                    name = (b.get("input") or {}).get("skill", "")
                    if name == ROUTER:
                        router = True
                    elif router:
                        skills_after.append(name)
    return {"router": router, "tier": tier, "skills_after": skills_after, "turns": turns, "cost": cost, "error": error}


def grade(expected, p):
    if expected == "None":
        return {"correct": not p["router"] and p["tier"] is None, "skills_ok": True}
    chosen, skills = p["tier"], [s for s in p["skills_after"] if s.startswith("devflow:")]
    if chosen == "Small":
        skills_ok = not (set(skills) & PLANNING)
    elif chosen in ("Medium", "Large"):
        first_work = next((s for s in skills if s in WORK | {"devflow:spec"}), None)
        skills_ok = first_work in (None, "devflow:spec")
    else:
        skills_ok = True  # nothing to be consistent with
    return {"correct": p["router"] and chosen == expected, "skills_ok": skills_ok}


def summarize(cases_path, runs_dir):
    cases = [json.loads(l) for l in open(cases_path) if l.strip()]
    rows, errors, missing, labels = [], [], [], TIERS + ["None"]
    confusion = {e: {a: 0 for a in labels + ["unstated"]} for e in labels}
    for c in cases:
        paths = sorted(glob.glob(os.path.join(runs_dir, f"{c['id']}.*.jsonl")))
        if not paths:
            missing.append(c["id"])
        for path in paths:
            p = parse(path)
            if p["error"]:
                errors.append(os.path.basename(path))
                continue
            g = grade(c["expected"], p)
            got = p["tier"] or ("unstated" if p["router"] else "None")
            confusion[c["expected"]][got] += 1
            rows.append({"id": c["id"], "run": os.path.basename(path), "expected": c["expected"], "got": got,
                         "router": p["router"], "skills": p["skills_after"], "cost": p["cost"], **g})
    return {
        "total": len(rows),
        "correct": sum(r["correct"] for r in rows),
        "skills_ok": sum(r["skills_ok"] for r in rows),
        "router_missed": sum(1 for r in rows if r["expected"] != "None" and not r["router"]),
        "cost": round(sum(r["cost"] or 0 for r in rows), 2),
        "confusion": confusion,
        "rows": rows,
        "errors": errors,
        "missing": missing,
    }


def render(s):
    out = [f"INCOMPLETE: no runs for {', '.join(s['missing'])}"] if s["missing"] else []
    out += [f"Tier accuracy: {s['correct']}/{s['total']}",
           f"Skills consistent with chosen tier: {s['skills_ok']}/{s['total']}",
           f"Router not invoked on coding tasks: {s['router_missed']}",
           f"Cost (notional USD): {s['cost']}",
           f"Errored runs (excluded): {len(s['errors'])}", "",
           "Confusion (rows = expected, cols = got):"]
    cols = TIERS + ["None", "unstated"]
    out.append("          " + "".join(f"{c:>10}" for c in cols))
    for e, row in s["confusion"].items():
        if sum(row.values()):
            out.append(f"{e:>10}" + "".join(f"{row[c]:>10}" for c in cols))
    out += ["", "Misses:"]
    for r in s["rows"]:
        if not r["correct"] or not r["skills_ok"]:
            flag = "" if r["skills_ok"] else f"  [skills: {', '.join(r['skills'])}]"
            out.append(f"  {r['run']:<28} expected {r['expected']:<7} got {r['got']}{flag}")
    return "\n".join(out)


if __name__ == "__main__":
    runs = sys.argv[1]
    cases = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "cases.jsonl")
    print(render(summarize(cases, runs)))
