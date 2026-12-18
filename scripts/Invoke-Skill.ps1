<#
.SYNOPSIS
PowerShell runner for standalone skill repository dat-ab-experiment-sample-size-stats.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/dat-ab-experiment-sample-size-stats'
)

$ErrorActionPreference = 'Stop'
$SkillId = '205'
$SkillSlug = 'dat-ab-experiment-sample-size-stats'
$RepoUrl = 'https://github.com/vbc-official/dat-ab-experiment-sample-size-stats.git'

$RequiredInputs = @(
    @{ Field = 'Baseline Metric & Variance'; Detail = 'Current conversion rate (p0) or continuous metric mean and standard deviation.' },
    @{ Field = 'Minimum Detectable Effect (MDE)'; Detail = 'Smallest relative or absolute lift worth shipping (e.g., +5% relative lift).' },
    @{ Field = 'Traffic Volume & Split'; Detail = 'Daily eligible users/sessions and allocation ratio (e.g., 50/50).' },
    @{ Field = 'Observed Experiment Counts'; Detail = 'For post-test analysis: users and conversions (or mean/std/n) per variant.' }
)
$Checklist = @(
    'Pre-test power calculation showing sample size per variant and minimum runtime in full weeks.',
    'SRM chi-square test result confirming valid randomization.',
    'Results table with control/treatment rates, absolute & relative lift, 95% CI, and p-value.',
    'Clear ship/no-ship recommendation including guardrail metric status.'
)

$WorkflowSteps = @(
    @{ Step = 'Define Primary Metric and Unit of Randomization'; Actions = @('Ensure the analysis unit matches the randomization unit (e.g., user-level randomization requires user-level metrics, or cluster/delta-method variance for session metrics).', 'Select one primary decision metric and list secondary/guardrail metrics separately.') },
    @{ Step = 'Compute Required Sample Size and Duration'; Actions = @('Calculate per-variant sample size using two-sample power formula for proportions or means at alpha=0.05, power=0.80.', 'Divide total required sample by daily eligible traffic and round up to full week multiples (at least 7-14 days) to cover weekday/weekend cycles.') },
    @{ Step = 'Run Sample Ratio Mismatch (SRM) Check'; Actions = @('Compare observed variant user counts against expected allocation using a chi-square goodness-of-fit test.', 'Halt interpretation if SRM p-value < 0.001 and investigate logging bugs, bot traffic, or redirect drops.') },
    @{ Step = 'Evaluate Lift, Confidence Intervals, and Guardrails'; Actions = @('Compute absolute lift, relative lift, p-value (two-sided Welch''s t-test or z-test for proportions), and 95% confidence interval.', 'Check guardrail metrics (latency, error rate, refund rate) for regressions.') },
    @{ Step = 'Apply Multiple-Testing Correction if Needed'; Actions = @('If testing multiple variants (A/B/C) or multiple primary metrics, apply Bonferroni or Benjamini-Hochberg FDR adjustment.', 'Formulate a ship/iterate/no-ship recommendation grounded in both statistical and business significance.') }
)
$Rules = @(
    'Two-proportion sample size per group: n = (Z_{1-a/2} * sqrt(2*p_bar*(1-p_bar)) + Z_{1-b} * sqrt(p0*(1-p0) + p1*(1-p1)))^2 / (p1 - p0)^2.',
    'Continuous metric sample size per group: n = 2 * ((Z_{1-a/2} + Z_{1-b}) * sigma / delta)^2.',
    'SRM Check: chi2 = SUM((observed_i - expected_i)^2 / expected_i); if p < 0.001, experiment data is invalid.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'A/B Test Power Calculation, Significance, and Peeking Prevention'
            Category = 'Data Analytics & Spreadsheets'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
