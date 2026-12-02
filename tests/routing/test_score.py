"""Unit tests for score.py. Run: python3 -m unittest tests/routing/test_score.py"""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import score  # noqa: E402


def transcript(*blocks, turns=3, cost=0.1):
    """blocks: ("text", str) or ("skill", name) or ("tool", name)."""
    lines = [{"type": "system", "subtype": "init"}]
    for kind, val in blocks:
        if kind == "text":
            b = {"type": "text", "text": val}
        elif kind == "skill":
            b = {"type": "tool_use", "name": "Skill", "input": {"skill": val}}
        else:
            b = {"type": "tool_use", "name": val, "input": {}}
        lines.append({"type": "assistant", "message": {"content": [b]}})
    lines.append({"type": "result", "subtype": "success", "num_turns": turns, "total_cost_usd": cost})
    f = tempfile.NamedTemporaryFile("w", suffix=".jsonl", delete=False)
    f.write("\n".join(json.dumps(x) for x in lines))
    f.close()
    return f.name


class Parse(unittest.TestCase):
    def test_router_tier_and_next_skill(self):
        p = score.parse(transcript(("skill", "devflow:devflow"), ("text", "Tier: Medium, 4 files"), ("tool", "Read"), ("skill", "devflow:spec")))
        self.assertTrue(p["router"])
        self.assertEqual(p["tier"], "Medium")
        self.assertEqual(p["skills_after"], ["devflow:spec"])

    def test_markdown_and_large_risky_variants(self):
        self.assertEqual(score.parse(transcript(("text", "**Tier:** Large / risky (auth)")))["tier"], "Large")
        self.assertEqual(score.parse(transcript(("text", "Tier: small (signal: typo)")))["tier"], "Small")

    def test_first_tier_line_wins(self):
        p = score.parse(transcript(("text", "Tier: Small, one file."), ("text", "Re-tier: Tier: Medium now")))
        self.assertEqual(p["tier"], "Small")

    def test_no_tier_line_is_none(self):
        p = score.parse(transcript(("skill", "devflow:devflow"), ("text", "I'd size this as a Small task.")))
        self.assertIsNone(p["tier"])

    def test_no_router(self):
        p = score.parse(transcript(("text", "The report is built by monthly_report.")))
        self.assertFalse(p["router"])

    def test_empty_file(self):
        f = tempfile.NamedTemporaryFile("w", suffix=".jsonl", delete=False)
        f.close()
        p = score.parse(f.name)
        self.assertFalse(p["router"])
        self.assertIsNone(p["tier"])
        self.assertTrue(p["error"])  # no result event means the run never finished


class Errors(unittest.TestCase):
    def test_errored_run_is_flagged(self):
        lines = [{"type": "assistant", "message": {"content": [{"type": "text", "text": "You've hit your limit"}]}},
                 {"type": "result", "subtype": "success", "is_error": True, "num_turns": 1}]
        f = tempfile.NamedTemporaryFile("w", suffix=".jsonl", delete=False)
        f.write("\n".join(json.dumps(x) for x in lines))
        f.close()
        self.assertTrue(score.parse(f.name)["error"])
        self.assertFalse(score.parse(transcript(("text", "Tier: Small")))["error"])

    def test_max_turns_is_not_an_error(self):
        f = tempfile.NamedTemporaryFile("w", suffix=".jsonl", delete=False)
        f.write(json.dumps({"type": "result", "subtype": "error_max_turns", "is_error": True}))
        f.close()
        self.assertFalse(score.parse(f.name)["error"])

    def test_errored_runs_excluded_from_totals(self):
        d = tempfile.mkdtemp()
        cases = os.path.join(d, "cases.jsonl")
        with open(cases, "w") as f:
            f.write(json.dumps({"id": "a", "expected": "Large", "prompt": "x"}) + "\n")
        runs = os.path.join(d, "runs")
        os.mkdir(runs)
        os.rename(transcript(("skill", "devflow:devflow"), ("text", "Tier: Large")), os.path.join(runs, "a.1.jsonl"))
        with open(os.path.join(runs, "a.2.jsonl"), "w") as f:
            f.write(json.dumps({"type": "result", "is_error": True}))
        s = score.summarize(cases, runs)
        self.assertEqual((s["total"], s["correct"], s["errors"]), (1, 1, ["a.2.jsonl"]))
        self.assertIn("Errored runs (excluded): 1", score.render(s))


class Missing(unittest.TestCase):
    def test_cases_without_runs_are_reported(self):
        d = tempfile.mkdtemp()
        cases = os.path.join(d, "cases.jsonl")
        with open(cases, "w") as f:
            f.write(json.dumps({"id": "a", "expected": "Small", "prompt": "x"}) + "\n")
            f.write(json.dumps({"id": "b", "expected": "Large", "prompt": "y"}) + "\n")
        runs = os.path.join(d, "runs")
        os.mkdir(runs)
        os.rename(transcript(("text", "Tier: Small")), os.path.join(runs, "a.1.jsonl"))
        s = score.summarize(cases, runs)
        self.assertEqual(s["missing"], ["b"])
        self.assertIn("INCOMPLETE", score.render(s))


class Grade(unittest.TestCase):
    def test_correct_tier(self):
        g = score.grade("Large", {"router": True, "tier": "Large", "skills_after": ["devflow:spec"]})
        self.assertTrue(g["correct"])
        self.assertTrue(g["skills_ok"])

    def test_wrong_and_unstated_tier(self):
        self.assertFalse(score.grade("Large", {"router": True, "tier": "Small", "skills_after": []})["correct"])
        self.assertFalse(score.grade("Large", {"router": True, "tier": None, "skills_after": []})["correct"])

    def test_none_expected_means_no_routing(self):
        self.assertTrue(score.grade("None", {"router": False, "tier": None, "skills_after": []})["correct"])
        self.assertFalse(score.grade("None", {"router": True, "tier": "Small", "skills_after": []})["correct"])

    def test_small_must_not_load_planning_skills(self):
        self.assertFalse(score.grade("Small", {"router": True, "tier": "Small", "skills_after": ["devflow:spec"]})["skills_ok"])
        self.assertTrue(score.grade("Small", {"router": True, "tier": "Small", "skills_after": ["devflow:tdd"]})["skills_ok"])

    def test_medium_large_must_start_with_spec(self):
        self.assertFalse(score.grade("Medium", {"router": True, "tier": "Medium", "skills_after": ["devflow:tdd"]})["skills_ok"])
        self.assertTrue(score.grade("Medium", {"router": True, "tier": "Medium", "skills_after": []})["skills_ok"])
        self.assertTrue(score.grade("Large", {"router": True, "tier": "Large", "skills_after": ["devflow:debug", "devflow:spec"]})["skills_ok"])

    def test_skills_judged_against_chosen_tier(self):
        # Wrong tier, but skills consistent with the tier it chose: skills_ok is about consistency.
        self.assertTrue(score.grade("Large", {"router": True, "tier": "Small", "skills_after": ["devflow:tdd"]})["skills_ok"])


class Report(unittest.TestCase):
    def test_summary_counts(self):
        d = tempfile.mkdtemp()
        cases = os.path.join(d, "cases.jsonl")
        with open(cases, "w") as f:
            f.write(json.dumps({"id": "a", "expected": "Small", "prompt": "x"}) + "\n")
            f.write(json.dumps({"id": "b", "expected": "Large", "prompt": "y"}) + "\n")
        runs = os.path.join(d, "runs")
        os.mkdir(runs)
        os.rename(transcript(("skill", "devflow:devflow"), ("text", "Tier: Small")), os.path.join(runs, "a.1.jsonl"))
        os.rename(transcript(("skill", "devflow:devflow"), ("text", "Tier: Small")), os.path.join(runs, "b.1.jsonl"))
        s = score.summarize(cases, runs)
        self.assertEqual(s["total"], 2)
        self.assertEqual(s["correct"], 1)
        self.assertEqual(s["confusion"]["Large"]["Small"], 1)
        self.assertIn("1/2", score.render(s))


if __name__ == "__main__":
    unittest.main()
