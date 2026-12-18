#!/usr/bin/env python3
"""Python runner and input validator for dat-ab-experiment-sample-size-stats."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "205",
  "slug": "dat-ab-experiment-sample-size-stats",
  "title": "A/B Test Power Calculation, Significance, and Peeking Prevention",
  "description": "Calculates required sample sizes, minimum detectable effects, and valid hypothesis test results for A/B experiments while enforcing peeking protection, SRM checks, and multiple-testing controls.",
  "category": "Data Analytics & Spreadsheets",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Baseline Metric & Variance",
      "detail": "Current conversion rate (p0) or continuous metric mean and standard deviation."
    },
    {
      "field": "Minimum Detectable Effect (MDE)",
      "detail": "Smallest relative or absolute lift worth shipping (e.g., +5% relative lift)."
    },
    {
      "field": "Traffic Volume & Split",
      "detail": "Daily eligible users/sessions and allocation ratio (e.g., 50/50)."
    },
    {
      "field": "Observed Experiment Counts",
      "detail": "For post-test analysis: users and conversions (or mean/std/n) per variant."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Define Primary Metric and Unit of Randomization",
      "actions": [
        "Ensure the analysis unit matches the randomization unit (e.g., user-level randomization requires user-level metrics, or cluster/delta-method variance for session metrics).",
        "Select one primary decision metric and list secondary/guardrail metrics separately."
      ]
    },
    {
      "stepTitle": "Compute Required Sample Size and Duration",
      "actions": [
        "Calculate per-variant sample size using two-sample power formula for proportions or means at alpha=0.05, power=0.80.",
        "Divide total required sample by daily eligible traffic and round up to full week multiples (at least 7-14 days) to cover weekday/weekend cycles."
      ]
    },
    {
      "stepTitle": "Run Sample Ratio Mismatch (SRM) Check",
      "actions": [
        "Compare observed variant user counts against expected allocation using a chi-square goodness-of-fit test.",
        "Halt interpretation if SRM p-value < 0.001 and investigate logging bugs, bot traffic, or redirect drops."
      ]
    },
    {
      "stepTitle": "Evaluate Lift, Confidence Intervals, and Guardrails",
      "actions": [
        "Compute absolute lift, relative lift, p-value (two-sided Welch's t-test or z-test for proportions), and 95% confidence interval.",
        "Check guardrail metrics (latency, error rate, refund rate) for regressions."
      ]
    },
    {
      "stepTitle": "Apply Multiple-Testing Correction if Needed",
      "actions": [
        "If testing multiple variants (A/B/C) or multiple primary metrics, apply Bonferroni or Benjamini-Hochberg FDR adjustment.",
        "Formulate a ship/iterate/no-ship recommendation grounded in both statistical and business significance."
      ]
    }
  ],
  "rules": [
    "Two-proportion sample size per group: n = (Z_{1-a/2} * sqrt(2*p_bar*(1-p_bar)) + Z_{1-b} * sqrt(p0*(1-p0) + p1*(1-p1)))^2 / (p1 - p0)^2.",
    "Continuous metric sample size per group: n = 2 * ((Z_{1-a/2} + Z_{1-b}) * sigma / delta)^2.",
    "SRM Check: chi2 = SUM((observed_i - expected_i)^2 / expected_i); if p < 0.001, experiment data is invalid."
  ],
  "pitfalls": [
    "Stopping the test as soon as p < 0.05 on day 3 (peeking can push true false-positive rate above 25%).",
    "Analyzing session-level conversion when randomization was at the user level without clustering standard errors.",
    "Ignoring a 51.5% / 48.5% traffic split on a 50/50 test with 100k users (severe SRM)."
  ],
  "checklist": [
    "Pre-test power calculation showing sample size per variant and minimum runtime in full weeks.",
    "SRM chi-square test result confirming valid randomization.",
    "Results table with control/treatment rates, absolute & relative lift, 95% CI, and p-value.",
    "Clear ship/no-ship recommendation including guardrail metric status."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
