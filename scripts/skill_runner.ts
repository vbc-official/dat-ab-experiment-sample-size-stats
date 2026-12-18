import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
