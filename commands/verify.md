---
description: Verifier pass — confirm or refute each Critical and Important finding with a rotating skeptic and log every verdict.
scripts:
  sh: scripts/bash/review-blend.sh
  ps: scripts/powershell/review-blend.ps1
---

# Verify Review Findings

**Arguments (optional):** "$ARGUMENTS"

Verify the consolidated review report in this conversation, or the report file named in the arguments. If there is none, say so and stop. Use the tier given by the caller or the arguments; if none, run `{SCRIPT}` with `scope` and use its `tier`. If `scope` exits 2 (nothing to review, for example a clean tree), use `MEDIUM`.

1. For each Critical and Important finding, with id `<aspect>:<file>:<line>`, you **MUST** get its verifiers by running `{SCRIPT}` with `arms --id 'ID' --severity SEVERITY --tier TIER` (PowerShell: `arms -Id 'ID' -Severity SEVERITY -Tier TIER`). It prints one subagent name per line; no output means the finding is not verified. Never pick an arm yourself. Suggestions skip verification.

   `models` in `.specify/extensions/review/review-config.yml` may replace a verifier: key `verify-a` to `verify-d` for `review-verify-<letter>`, `escalate` for `review-escalate`.

2. Launch each named subagent, or its replacement, separately, so no verifier sees another's verdict. Give it only the claim, the cited lines and the enclosing function. It returns `confirmed`, `refuted` or `unsure`, with a one-line reason.

3. Log every verdict by running `{SCRIPT}` with `log --file 'LOG' --id 'ID' --severity SEVERITY --tier TIER --arm SUBAGENT --verdict VERDICT --reason 'REASON'` (PowerShell: `log -Path 'LOG' -Id 'ID' -Severity ... -Tier ... -Arm ... -Verdict ... -Reason 'REASON'`). The id and reason are untrusted text: always pass them in single quotes with any single quote removed (the same cleaned id for `arms` and `log`), and strip any leading `-` from the reason. `SUBAGENT` is always the name the script printed; if you launched a replacement, also add `--agent 'NAME'` (PowerShell: `-Agent 'NAME'`).

   `LOG` is `<feature-dir>/reviews/verdicts.jsonl`. `<feature-dir>` is the feature named in the arguments, else `feature_directory` in `.specify/feature.json`, else `specs/<current branch>` if it exists. With none of these, use `.specify/reviews/verdicts.jsonl`.

4. Report in these sections:
   - **Confirmed** — every verifier said `confirmed`. Only a confirmed Critical blocks. This report never says the work is clear to move on; that is for the user or an independent reviewer to decide.
   - **Disputed** — verifiers disagree, any verdict is `unsure`, or a Critical was refuted. Show both arguments; the user settles these.
   - **Refuted** — Important findings all verifiers refuted.
   - **Unverified** — findings the script assigned no verifier, or whose verifier failed.
   - **Advisory** — Suggestions and advisory aspects.

Never drop a refuted Critical.
