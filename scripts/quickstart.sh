#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="205"
SKILL_SLUG="dat-ab-experiment-sample-size-stats"
REPO_URL="https://github.com/vbc-official/dat-ab-experiment-sample-size-stats.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Baseline Metric & Variance" "Current conversion rate (p0) or continuous metric mean and standard deviation."
  printf '  - %s: %s\n' "Minimum Detectable Effect (MDE)" "Smallest relative or absolute lift worth shipping (e.g., +5% relative lift)."
  printf '  - %s: %s\n' "Traffic Volume & Split" "Daily eligible users/sessions and allocation ratio (e.g., 50/50)."
  printf '  - %s: %s\n' "Observed Experiment Counts" "For post-test analysis: users and conversions (or mean/std/n) per variant."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Pre-test power calculation showing sample size per variant and minimum runtime in full weeks."
  printf '%s\n' "2. [ ] SRM chi-square test result confirming valid randomization."
  printf '%s\n' "3. [ ] Results table with control/treatment rates, absolute & relative lift, 95% CI, and p-value."
  printf '%s\n' "4. [ ] Clear ship/no-ship recommendation including guardrail metric status."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
