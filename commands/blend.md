---
description: Tiered adversarial review — filtered diff, size tier, pinned finder agents, then a verifier rotation.
scripts:
  sh: scripts/bash/review-blend.sh
  ps: scripts/powershell/review-blend.ps1
---

# Tiered Adversarial Review

**Arguments (optional):** "$ARGUMENTS"

An argument of `SIMPLE`, `MEDIUM`, `COMPLEX` or `REASONING` forces the tier. `REASONING` is only ever forced.

1. **Scope.** You **MUST** run `{SCRIPT}` with `scope` (add `--tier TIER`, or `-Tier TIER` in PowerShell, if forced). Never compute the file list or the tier yourself. It prints `{"base","tier","tokens","modules","agents","files"}`. Exit code 2 means there is nothing to review: say so and stop.

2. **Dispatch.** For each entry in `agents`, launch the subagent `review-<entry>` (or the one named by `models.<entry>` in `.specify/extensions/review/review-config.yml`), at most three at a time. Skip aspects disabled in `.specify/extensions/review/review-config.yml`. Give each subagent:
   - the full instructions of the matching `speckit.review.<entry>` command, read from `.specify/extensions/review/commands/<entry>.md`,
   - `files` as its explicit scope, and `base` as the commit to diff against (so it does no change detection of its own),
   - the instruction to report each finding as: severity (Critical / Important / Suggestion), file:line, one-line claim, evidence.

   `second-code-pass` means: launch the `tests` subagent again (`models.second-code-pass` overrides it) with the instructions in `.specify/extensions/review/commands/code.md`. It follows the `agents.code` toggle.

3. **Merge.** Combine the reports and drop duplicates (same file, overlapping lines, same claim). Give each finding the id `<aspect>:<file>:<line>`. Findings from `types`, `comments` and `simplify` are advisory: list them separately, never verify them, never let them gate.

4. **Verify.** Follow the instructions of `speckit.review.verify` on the merged report, passing it the tier from step 1.

**Budget limit.** If a subagent fails because the gateway key is out of budget, run the remaining aspects on `review-budget` (or `models.budget`; a local model that bypasses the gateway), skip verification, and head the report `budget-limited`.

**Failures.** If any subagent fails for another reason or a named subagent does not exist, say which in the report. Never present a partial review as complete.
