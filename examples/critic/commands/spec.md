---
description: Adversarial critique of spec.md
agent: review-spec-critic
---

**Feature (optional):** "$ARGUMENTS"

`<feature-dir>` is `specs/<feature>` for the feature named above, else `feature_directory` in `.specify/feature.json`, else `specs/<current branch>`. If none exists, say so and stop.

Read the current feature's `spec.md` and `.specify/memory/constitution.md`. If `spec.md` is missing, say so and stop.

Find ambiguity, contradictions, missing edge cases and untestable requirements. Emit each finding as a `[NEEDS CLARIFICATION: ...]` marker tagged Critical, Important or Suggestion. Any unresolved Critical blocks the gate.

Write the result to `<feature-dir>/reviews/spec-critique.md` and show it to the user. Do not edit `spec.md`.
