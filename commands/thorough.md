---
description: Thorough review of what the last Spec Kit step produced — spec.md, plan.md, tasks.md or the code.
---

# Thorough Review

**Arguments (optional):** "$ARGUMENTS"

1. Find `<feature-dir>`: `specs/<feature>` for a feature named in the arguments, else `feature_directory` in `.specify/feature.json`, else `specs/<current branch>`. If a named feature has no folder, say so and stop. Results for the review go in this feature's `reviews/` folder.
2. Pick what to review. A tier or `author=<model>` in the arguments is passed on, but does not choose the target.
   - The arguments name files or an artifact: review those. A bare `spec`, `plan` or `tasks` means that file in `<feature-dir>`.
   - Otherwise, if the arguments name no feature, the Spec Kit command that just finished in this conversation decides: specify or clarify → `spec.md`, plan → `plan.md`, tasks → `tasks.md`, implement → the code changes.
   - Otherwise, look in `<feature-dir>`. With a `tasks.md` that has at least one task marked done, review the code changes. With none done, review `tasks.md`. Without `tasks.md`, review `plan.md`, else `spec.md`. With no feature folder, review the code changes.
3. Say in one line what you are reviewing.
4. Read `.specify/extensions/review/skills/thorough-review/SKILL.md` and follow it for that target. Paths it gives relative to its repository root are under `.specify/extensions/review/`. Run its scripts from the root of this project.

This is report-only: do not edit the artifact or the code. The user decides what to fix.
