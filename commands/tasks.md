---
description: Task verification — flag tasks marked done in tasks.md that have no matching code.
scripts:
  sh: scripts/bash/detect-changed-files.sh
  ps: scripts/powershell/detect-changed-files.ps1
---

# Verify Completed Tasks

**Arguments (optional):** "$ARGUMENTS"

`<feature-dir>` is `specs/<feature>` for the feature named in the arguments, else `feature_directory` in `.specify/feature.json`, else `specs/<current branch>`. If it has no `tasks.md`, say so and stop.

1. Read `<feature-dir>/tasks.md` and collect every task marked done (`[x]` or `[X]`). If there are none, say so and stop.
2. Run `{SCRIPT}` with `--json` for the changed files. If you cannot run it, say so and search the repository instead.
3. For each done task, look for the code it describes: first the paths it names, then the changed files, then the rest of the repository. Code from an earlier commit counts, so an unchanged file is not by itself a finding.
4. Classify each done task:
   - **Missing** — no matching code.
   - **Partial** — a stub, placeholder or only part of the task.
   - **Unverifiable** — the task leaves nothing in the repository to check.
   - **Found** — matching code, cited as file:line.
5. Report every Missing, Partial and Unverifiable task with its task id and what you searched, then the counts for all four classes.

This is report-only: do not edit `tasks.md` or any code. The user decides at the gate.
