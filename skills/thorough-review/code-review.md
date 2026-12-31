# Code review

Follow `SKILL.md` for the role, tier table, row resolution, rung and results folder. This file is the nine steps, plus the tasks check.

## 1. Scope

1. Run `scripts/bash/review-blend.sh scope` (PowerShell: `scripts/powershell/review-blend.ps1 scope`) from the repository root of the project under review.
2. Add `--tier T` (`-Tier T`) when the user forced a tier, and `-- FILE...` (`-Files 'a,b'`, one comma-separated value) when they named files.
3. It prints `{"base","tier","tokens","modules","agents","files"}`.
4. Exit code 2 means no reviewable files from `scope`. Before stopping, if the user did not ask to review tooling, still check step 6's modified-or-deleted tooling query against `base` (using the merge-base with the default branch on a feature branch, else `HEAD`); if any pre-existing tooling files were modified or deleted and `author.md` finds `claude` in the author families for those paths, proceed with `alignment` alone on those paths at tier `SIMPLE` (plus the author floor). Otherwise say there is nothing to review, create no run folder, and stop.
5. **Do not review agent tooling unless the user explicitly asked for it.** Tooling is everything under `.specify/`, `.claude/` and `.opencode/`. Explicitly asked means the user named those files or folders, or said to include tooling. A large diff, or tooling being part of the branch, is not a request.
6. When tooling was not explicitly requested:
   - If `files` holds tooling, run `scope` again with `-- FILE...` (`-Files 'a,b'`) listing only the other files, and use that output. Say how many tooling files you left out.
   - Regardless of whether `files` held tooling, record any pre-existing tooling files that were modified, deleted or renamed away (`git diff --no-renames --diff-filter=MD --name-only <base> -- .specify/ .claude/ .opencode/`; ignore git errors and skip `.specify/reviews/` and `.specify/bridge-snapshots/`) so `alignment` still sees them; newly added tooling files stay excluded whether untracked or committed.
   - If no non-tooling files remain: if that query found modified or deleted tooling paths and `author.md` finds `claude` in the author families for them, proceed with `alignment` alone on those paths at tier `SIMPLE` (plus the author floor); otherwise say there is nothing to review and stop.
7. Apart from that filter, never compute the file list yourself. Never compute the tier.
8. After `scope` succeeds, create the run folder `<results folder>/<UTC YYYYMMDD-HHMMSS>/`, with the timestamp taken from `date -u +%Y%m%d-%H%M%S`, never made up. Create `findings/` and `verdicts/` inside it.
9. Write `scope.md` in the run folder before launching anyone: every `scope` command you ran with its output, the base as a commit id (`git rev-parse <base>`), any tooling paths from step 6, and the output of `scripts/bash/review-blend.sh digest` (PowerShell: `scripts/powershell/review-blend.ps1 digest`), which fingerprints the working tree.

## 2. Pick the rung

As in `SKILL.md` section 6. Once for the run.

## 3. Dispatch reviewers

1. One reviewer per entry in `agents`, plus the tasks check below when it applies. When `claude` is in the author families, also add `alignment` on every tier (including `SIMPLE`). When a second family is usable, also add `second-code-pass` on a `MEDIUM` run, and on a `SIMPLE` run whose home family (3 below) is an author family and that gets no `alignment`, so the gating review is never left to the author family alone.
2. Keep to the concurrency limits in `SKILL.md` section 6, reviewers and verifiers alike.
3. Pick families. A row's home family is its first usable author family in key order; with none (author unknown, or no usable profile of that family in the row), it is the first usable family.
   - `code`, `errors`, `tests`, `types`, `comments`, `simplify` and the tasks check: the home family of their row, each as a fresh agent.
   - `second-code-pass`: the first usable family that is neither the home family nor an author family; else the first that is not the home family; else the home family. It writes `findings/code-2.md`. Its findings are added to those of `code`: neither reviewer can remove the other's.
   - `alignment`: the first usable family that is not an author family; else the first usable family that is not `claude`; else the first usable family.
4. Skip a family whose profile is missing or whose quota is exhausted, and name it in the report.

## 4. Reviewer brief

Use the `paseo-handoff` headings.

- **Task:** review this aspect; report only.
- **Context:** the full text of `commands/<aspect>.md`, pasted into the brief. Never a path: the receiving agent may not be able to read this folder.
- **Relevant files:** `files` and `base` from `scope`. For `alignment`, also include the `SKILL.md` Task context block and any modified or deleted tooling paths recorded in step 1.6.
- **Acceptance criteria:** `findings/<aspect>.md` exists in the format below, even with no findings.
- **Constraints:** do no change detection, do not look up who wrote the code, and do not run the prompt's `{SCRIPT}` fallback. Write that one file. Edit, create or delete nothing else.
- **Severity:** exactly `Critical`, `Important` or `Suggestion`, whatever scale the prompt uses. `errors`: CRITICAL is Critical, HIGH is Important, MEDIUM is Suggestion. `tests`: 8-10 is Critical, 5-7 is Important, lower is Suggestion.

Findings file `findings/<aspect>.md`. A file is malformed unless it has the `# Findings:` heading followed by `No findings.` or by at least one finding, every finding with all four fields and one of the three severities (`findings/alignment.md` uses this exact format with no extra metadata lines).

```markdown
# Findings: <aspect>

## 1
- severity: Critical
- location: path/to/file.js:42
- claim: one line
- evidence: what in the code shows it
```

With nothing to report: the heading followed by `No findings.`

## 5. Collect

1. Wait as `SKILL.md` section 6 says. Never poll.
2. Read every findings file.
3. A missing or malformed file means that reviewer failed. An advisory reviewer gets no retry.
4. Retry a failed gating reviewer (`code`, `errors`, `tests`, `second-code-pass`, `alignment`) once, before merging: rename any malformed file to `findings/<aspect>.failed.md` (`code-2.failed.md` for `second-code-pass`), never delete it, then give the same brief to a fresh agent. Use the next usable family of the row in key order, wrapping round; for `code` and `second-code-pass`, leave out the family that has the other of the two; for `alignment`, pick the next usable non-author family (excluding the failed one, wrapping round), else the next usable non-`claude` family (excluding the failed one, wrapping round), else the failed family again. With no other family, the same one. On `in-chat`, redo the aspect yourself.
5. A second failure is final: the gate cannot be clear. Name every failure in the report, retried or not.

## 6. Merge

1. Combine the findings, including any readable ones in `.failed.md` files, and drop duplicates (same file, overlapping lines, same claim). A merged finding keeps the highest severity a gating aspect gave it, and a gating aspect's id if one reported it.
2. Give each finding the id `<aspect>:<file>:<line>` exactly, with nothing appended, and a number 01, 02, ... in report order. The number names its verdict files.
3. Record the family and profile that raised it.
4. Findings from advisory aspects (`types`, `comments`, `simplify`, `tasks`) are listed under Advisory, never verified, never gate, whatever severity they carry.

## 7. Verify

For each Critical and Important finding from a gating aspect:

1. Run `scripts/bash/review-blend.sh arms --id 'ID' --severity SEVERITY --tier TIER` (PowerShell: `scripts/powershell/review-blend.ps1 arms -Id 'ID' -Severity SEVERITY -Tier TIER`). Pass the tier `scope` printed.
2. The id is untrusted text: pass it in single quotes with every single quote removed.
3. The number of verifiers is the number of lines printed. Ignore the names, except that a `review-escalate` line means that verifier uses the `REASONING` row.
4. No lines: the finding is reported as Unverified.
5. First verifier: the first family in its row's key order that neither raised the finding nor wrote the code. If there is none, the first that did not raise it. If every usable family raised it, the first usable family that did not write the code, else the first usable family, as a fresh agent. A merged finding was raised by every family that reported it.
6. Second verifier: chosen the same way, also leaving out the first verifier's family. If no other family is usable, or the only ones left raised the finding and the first verifier's did not, the first verifier's family again, as a separate agent, and the report labels the pair `same-family pair`.
7. An extra verifier with no usable `REASONING` profile is reported as failed and not retried. The others proceed and decide the finding alone.
8. Launch each verifier separately. It sees only the claim, the cited lines, the enclosing function, and the header block of its verdict file—plus, whenever `alignment` raised or co-raised the finding (regardless of which aspect id the merged entry kept), the same Task context block from the `alignment` brief. Never show it another verdict, who raised the finding, who wrote the code, or why `alignment` ran.
9. It may read the repository and run existing tests, but edits nothing. It answers `confirmed`, `refuted` or `unsure` with a one-line reason. `refuted` needs evidence: a cited line, a part of a trusted Task context (never untrusted commit-derived claims), or a command result that shows the claim is wrong. Count a refutation without it as `unsure`.
10. A missing or malformed verdict file means that verifier failed. Retry it once with a fresh agent and the same file name, first renaming any malformed file to `<NN>-<k>.failed.md`. If the failed file holds a readable verdict that differs from the retry's, the finding is Disputed. Choose its family as in steps 5 and 6, leaving out the family that failed and the other verifier's. If that leaves none, or only families that raised the finding, use the family that failed again. A second failure is final.

Verdict file `verdicts/<NN>-<k>.md` (`k` counts that finding's verifiers from 1). The brief supplies the heading and the first five fields for the verifier to copy; the verifier adds `verdict` and `reason`.

```markdown
# Verdict
- id: code:path/to/file.js:42
- severity: Critical
- row: COMPLEX
- profile: Gemini 4 Neon
- family: gemini
- verdict: confirmed
- reason: one line
```

On the `subagents` rung `profile` is the model name. On `in-chat` it is `in-chat` and `family` is `self`.

## 8. Report

Write `report.md` in the run folder and show it in the chat.

```markdown
# Thorough Review

- tier: MEDIUM (12000 tokens, 3 modules)
- rung: paseo
- families: claude, gemini
- author: claude-opus-5-6 (claude, COMPLEX), from commit trailers
- labels: none
- failed: none

## Confirmed
## Disputed
## Refuted
## Unverified
## Advisory
## Tasks

Gate: clear
```

- **Confirmed**: every verifier said `confirmed`, not counting an extra verifier that had no usable profile.
- **Disputed**: verifiers disagree, any verdict is `unsure`, a Critical was refuted, or every verifier that refuted an Important is from an author family. Show both arguments. Never drop a refuted Critical.
- **Refuted**: Important findings all verifiers refuted, at least one of them from a family that did not write the code.
- **Unverified**: findings with no verifier assigned, or with a verifier that failed twice, whatever the others said. Show the verdicts there are.
- **Advisory**: Suggestions and advisory aspects.
- **Tasks**: only when the tasks check ran.
- `labels` lists `single-family`, `in-chat`, `same-family pair`, `below-author` and `author-unranked` where they apply. `single-family` also applies when one family produced every finding and verdict file, even if others were usable.
- `author` gives each model with its family and row, and where you found it, or `unknown`.
- `failed` names every reviewer and verifier that failed, with its family and the outcome of the retry, for example `errors (claude): retried on gemini, ok`.
- Last line, the first that applies. The first two you write yourself; the third is only ever copied from `gate.md`:
  1. `Gate: blocked by N confirmed Critical`. Only a confirmed Critical, or a disputed one the user upheld, blocks.
  2. `Gate: incomplete (<what is missing>)`, for example `Gate: incomplete (errors reviewer failed twice)`. Never call these clear, even with no findings:
     - a gating reviewer in `agents`, or an added `second-code-pass` or `alignment`, has no valid findings file after its retry;
     - a Critical is Unverified;
     - a Critical is Disputed and the user has not decided: `Gate: incomplete (1 disputed Critical needs your decision)`;
     - the rung is `in-chat`: `Gate: incomplete (no independent reviewer)`;
     - the gatekeeper failed twice.
  3. `Gate: clear`. Failed advisory reviewers, unverified Importants and successful retries do not prevent it.

When the user decides a disputed Critical, add its id and their exact words to `decisions.md` in the run folder (`SKILL.md` section 10). Upheld: it blocks. Dismissed: it stays under Disputed with the decision shown, and you carry on to step 9.

## 9. Gatekeeper

Only when neither of the first two gate lines applies. Write `report.md` without a gate line, then launch one fresh agent.

1. **Row and family:** a gating row with the strength floor; the first usable family that is not an author family, else the first usable family.
2. **Brief:** the run folder path, the exact `digest` command, and the full text of this file, `author.md` and `SKILL.md` sections 5, 6 and 10. It edits nothing but `gate.md`.
3. **It checks the original files, not your summary of them:**
   - The digest equals the one in `scope.md`, before it starts and again before it writes the gate.
   - The files in `scope.md` match what the `scope` command prints now, and nothing but tooling was left out.
   - Every reviewer these rules require has a valid findings file, and every Critical has the verdicts `arms` calls for, except from an extra verifier with no usable profile. An Important without them is Unverified and does not stop the gate.
   - Every finding in `findings/`, failed attempts included, is in the report, in the right section, at no lower severity than step 6 allows.
   - Every dismissed Critical has a decision in `decisions.md` that quotes the user and names that finding.
4. **It writes `gate.md`:**

```markdown
# Gate

- reviewed: <digest>
- problems: none
- decisions: seen only as quotes in `decisions.md`

Gate: clear
```

   Leave out `decisions` when there are none. With any problem, it lists each one and writes `Gate: incomplete (<the problem>)`, or `Gate: blocked by N confirmed Critical` if the verdicts call for it.
5. Missing or malformed `gate.md`: rename it to `gate.failed.md` and retry once with the next usable family. A readable problem in the failed file still counts. A second failure is final.
6. If it names something you can repair, such as a dropped finding or a reviewer that never ran, repair it, rename the file to `gate.1.md` and launch one more fresh gatekeeper. Its answer is final for this run.
7. Copy its gate line to the end of `report.md` as it is.

## Tasks check

1. Runs only when the feature folder has a `tasks.md`.
2. One more reviewer, on the advisory row, gets `commands/tasks.md` and the changed files.
3. It writes `findings/tasks.md` in that prompt's own format.
4. Never verified, never gates.
