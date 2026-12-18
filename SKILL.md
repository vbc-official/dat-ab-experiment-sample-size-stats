---
name: dat-ab-experiment-sample-size-stats
description: >-
  Use when: Planning an A/B test to estimate how many users and how many days are needed before launch. Calculates required sample sizes, minimum detectable effects, and valid hypothesis test results for A/B experiments while enforcing peeking protection, SRM checks, and multiple-testing controls. Produces: Pre-test power calculation showing sample size per variant and minimum runtime in full weeks. | Kích hoạt khi cần: Tính cỡ mẫu thử nghiệm A/B, độ tin cậy thống kê và chống nhìn trộm kết quả - Tính toán cỡ mẫu cần thiết, mức tác động tối thiểu phát hiện được (MDE) và kiểm định giả thuyết cho A/B test kèm cơ chế chống peeking, kiểm tra SRM và kiểm soát đa kiểm định..
---

# A/B Test Power Calculation, Significance, and Peeking Prevention (Tính cỡ mẫu thử nghiệm A/B, độ tin cậy thống kê và chống nhìn trộm kết quả)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** Data Analytics & Spreadsheets | **Repository:** `vbc-official/dat-ab-experiment-sample-size-stats`
> **VI Summary:** Tính toán cỡ mẫu cần thiết, mức tác động tối thiểu phát hiện được (MDE) và kiểm định giả thuyết cho A/B test kèm cơ chế chống peeking, kiểm tra SRM và kiểm soát đa kiểm định.

## 1. When to Use / Khi nào kích hoạt
- Planning an A/B test to estimate how many users and how many days are needed before launch.
- Evaluating completed experiment results to compute p-values, confidence intervals, and practical significance.
- Auditing an experiment for Sample Ratio Mismatch (SRM), novelty effects, or premature stopping.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Lock sample size, primary metric, alpha (typically 0.05), and power (typically 0.80) before launching the test.
- Always run a Sample Ratio Mismatch (SRM) chi-square check before interpreting any conversion or revenue lift.
- Never stop an experiment early just because p < 0.05 on a daily dashboard check (peeking inflates false positives).

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Baseline Metric & Variance** | Current conversion rate (p0) or continuous metric mean and standard deviation. |
| **Minimum Detectable Effect (MDE)** | Smallest relative or absolute lift worth shipping (e.g., +5% relative lift). |
| **Traffic Volume & Split** | Daily eligible users/sessions and allocation ratio (e.g., 50/50). |
| **Observed Experiment Counts** | For post-test analysis: users and conversions (or mean/std/n) per variant. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
### Step 1: Define Primary Metric and Unit of Randomization
  - Ensure the analysis unit matches the randomization unit (e.g., user-level randomization requires user-level metrics, or cluster/delta-method variance for session metrics).
  - Select one primary decision metric and list secondary/guardrail metrics separately.

### Step 2: Compute Required Sample Size and Duration
  - Calculate per-variant sample size using two-sample power formula for proportions or means at alpha=0.05, power=0.80.
  - Divide total required sample by daily eligible traffic and round up to full week multiples (at least 7-14 days) to cover weekday/weekend cycles.

### Step 3: Run Sample Ratio Mismatch (SRM) Check
  - Compare observed variant user counts against expected allocation using a chi-square goodness-of-fit test.
  - Halt interpretation if SRM p-value < 0.001 and investigate logging bugs, bot traffic, or redirect drops.

### Step 4: Evaluate Lift, Confidence Intervals, and Guardrails
  - Compute absolute lift, relative lift, p-value (two-sided Welch's t-test or z-test for proportions), and 95% confidence interval.
  - Check guardrail metrics (latency, error rate, refund rate) for regressions.

### Step 5: Apply Multiple-Testing Correction if Needed
  - If testing multiple variants (A/B/C) or multiple primary metrics, apply Bonferroni or Benjamini-Hochberg FDR adjustment.
  - Formulate a ship/iterate/no-ship recommendation grounded in both statistical and business significance.

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- Two-proportion sample size per group: n = (Z_{1-a/2} * sqrt(2*p_bar*(1-p_bar)) + Z_{1-b} * sqrt(p0*(1-p0) + p1*(1-p1)))^2 / (p1 - p0)^2.
- Continuous metric sample size per group: n = 2 * ((Z_{1-a/2} + Z_{1-b}) * sigma / delta)^2.
- SRM Check: chi2 = SUM((observed_i - expected_i)^2 / expected_i); if p < 0.001, experiment data is invalid.

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Stopping the test as soon as p < 0.05 on day 3 (peeking can push true false-positive rate above 25%).
- [!] Analyzing session-level conversion when randomization was at the user level without clustering standard errors.
- [!] Ignoring a 51.5% / 48.5% traffic split on a 50/50 test with 100k users (severe SRM).

### Verification Checklist
- [ ] Pre-test power calculation showing sample size per variant and minimum runtime in full weeks.
- [ ] SRM chi-square test result confirming valid randomization.
- [ ] Results table with control/treatment rates, absolute & relative lift, 95% CI, and p-value.
- [ ] Clear ship/no-ship recommendation including guardrail metric status.
