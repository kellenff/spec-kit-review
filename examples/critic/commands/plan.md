---
description: Adversarial critique of plan.md
agent: review-plan-critic
---

**Feature (optional):** "$ARGUMENTS"

`<feature-dir>` is `specs/<feature>` for the feature named above, else `feature_directory` in `.specify/feature.json`, else `specs/<current branch>`. If none exists, say so and stop.

Read the current feature's `plan.md`, the feature's `spec.md` and `.specify/memory/constitution.md`. If `plan.md` is missing, say so and stop.

Attack the architecture: constitution conflicts, hidden coupling, failure modes, and slices that cannot run in parallel. Tag each finding Critical, Important or Suggestion. A Critical or a constitution conflict blocks the gate.

Write the result to `<feature-dir>/reviews/plan-critique.md` and show it to the user. Do not edit `plan.md`.
