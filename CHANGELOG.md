# Changelog

All notable changes to this extension will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.5.0] - 2026-12-30

### Added

- `thorough-review` critiques constitutions with their own checklist, instead of treating them as design docs
- `review-blend` scripts: `digest` prints a fingerprint of the working tree, so a gate can tell when the reviewed code changed

### Changed

- `thorough-review` plugin version is now 0.5.0
- `thorough-review` artifact critiques start with what to cut, and a fix that adds text has to say why cutting, rewording or moving would not do
- `thorough-review` repeat critiques are follow-ups: they carry open and declined findings forward, check the edits, and show growth since round 1
- `thorough-review` gates can only be opened by an independent reviewer. Artifact critics end with `Gate: ready`, `revise` or `incomplete`; code reviews that would pass add a gatekeeper agent; editing the content closes the gate; `in-chat` reviews are always `incomplete` unless blocked
- `thorough-review`: a disputed Critical gives `Gate: incomplete` until the user decides, instead of `Gate: clear (N disputed Critical)`
- `thorough-review` keeps failed reviewer files, and their readable findings still count

## [1.4.0] - 2026-12-30

### Added

- Command: `/speckit.review.task-rules`, run by `/speckit.tasks` through a mandatory `before_tasks` hook — every user story ends with a refactor task

### Changed

- `thorough-review` plugin version is now 0.4.0
- `/speckit.review.test-rules` says how to do a story's refactor task: clean up the code, then shrink the tests, and prove coverage held
- `/speckit.review.alignment` and task list critiques accept a story's refactor task; lost coverage is still a finding

## [1.3.0] - 2026-12-29

### Changed

- `thorough-review` plugin version is now 0.3.0
- `thorough-review` artifact critiques always use one critic. Large or forced-tier artifacts get a stronger row (`COMPLEX`, or `REASONING` when forced) instead of a two-member committee, and critique files no longer carry `mode` or `## Divergence`

## [1.2.2] - 2026-12-29

### Changed

- `thorough-review` plugin version is now 0.2.0, so installed copies pick up the changes made since 0.1.0

### Fixed

- Scenario 64 and the README no longer say a `SIMPLE` run on code by an author other than Claude is `single-family` when another family is usable

## [1.2.1] - 2026-12-29

### Fixed

- `thorough-review`: a `SIMPLE` run on code by an author other than Claude adds a second code pass by another family when one is usable, so the author's family no longer reviews alone

## [1.2.0] - 2026-12-29

### Added

- Command: `/speckit.review.thorough` — the `thorough-review` skill on what the last Spec Kit step produced, offered as an optional hook after specify, clarify, plan, tasks and implement
- Command: `/speckit.review.test-rules`, run by `/speckit.implement` through a mandatory `before_implement` hook — which kind of test each behavior needs, when to write it, and seeing it fail
- Claude plugin and skill: `thorough-review` — tiered review of code and written artifacts through Paseo profiles, harness subagents or the chat, with `/thorough-review:setup` to build the tier table
- `models` map in `review-config.yml` to send a role to a different subagent; `review-blend log` records it with `--agent`
- Command: `/speckit.review.tasks` — flags tasks marked done with no matching code
- Command: `/speckit.review.alignment` — flags unrequested changes, unilateral contract shifts, and weakened guardrails
- `thorough-review` critiques `tasks.md` against its spec and plan

### Changed

- `thorough-review` takes the model that wrote the content into account: reviewers at least as strong as the author, other families for the second code pass, verifiers and critics, and authorship hidden from all of them
- `thorough-review`: code reviews with Claude as an author add a gating non-author `alignment` reviewer across all tiers (including modified or deleted tooling files dropped from scope), and artifact critiques check explicit prompt alignment
- `thorough-review`: a failed gating reviewer or verifier is retried once; if a gating reviewer or a Critical's verifier fails again, the report says `Gate: incomplete` instead of `Gate: clear`
- `thorough-review`: a verifier must cite a line, a part of a trusted Task context, or a command result to refute a finding; otherwise the finding is reported as disputed
- `thorough-review`: code aspects are reviewed by the family that wrote the code, else the first family in the row; `MEDIUM` runs add a second code pass by another family
- `thorough-review`: `single-family` also marks code reviews where one family did all the work, and `Gate: clear` counts disputed Criticals
- The `after_implement` hook offers `/speckit.review.thorough` instead of `/speckit.review.run`

### Removed

- The `critic` extension, with its OpenCode agents and LiteLLM aliases. Use `/speckit.review.thorough`, with `REASONING` for the most capable tier, and run `specify extension remove critic` in projects that have it. Critiques no longer use clarify markers or block a gate

## [1.1.0] - 2026-12-02

### Added

- Command: `/speckit.review.blend` — tiered review over a filtered diff, followed by verification
- Command: `/speckit.review.verify` — rotating verifiers with a JSON-lines verdict log
- Script `review-blend` (bash and PowerShell): diff filter, tier, verifier arm assignment, verdict log
- `examples/`: LiteLLM config, OpenCode providers and agents, spec/plan critic extension, agent-pinning preset

### Changed

- `/speckit.review.simplify` is read-only: it suggests refinements instead of applying them
- `/speckit.review.run` passes the changed files to each agent
- Aspect commands can be pinned to OpenCode subagents with the preset in `examples/preset/` (the base commands name no agent)

## [1.0.2] - 2026-09-09

### Fixed

- `provides.scripts[].name` now uses plain slugs (`detect-changed-files`, `detect-changed-files-powershell`) instead of file names. Spec Kit 1.0.x validates these entries against `^[a-z0-9-]+$`, so the previous `detect-changed-files.sh` / `detect-changed-files.ps1` values failed with `Validation Error: Invalid script name` and blocked installation entirely (#4). Script paths and command frontmatter are unchanged.

### Added

- `runtimes` and `description` metadata on both `provides.scripts` entries
- CI manifest validation for `provides.scripts` and `provides.templates`: slug naming, duplicate names, `file:` existence, valid `runtimes`, and the non-authorable `strategy` key

## [1.0.1] - 2026-04-04

### Fixed

- Removed invalid alias `speckit.review` (two-segment name); the canonical command `speckit.review.run` is now the only entry point — fixes `Validation Error: Invalid alias` on `specify extension add`
- Added alias naming validation to CI workflow to catch invalid aliases before release

## [1.0.0] - 2026-03-05

### Added

- Command: `/speckit.review.run` (alias: `/speckit.review`) — coordinator that orchestrates all agents
- Command: `/speckit.review.code` — code quality reviewer (guideline compliance, bugs, security)
- Command: `/speckit.review.comments` — comment accuracy analyzer (documentation, comment rot)
- Command: `/speckit.review.tests` — test coverage analyzer (behavioral coverage, critical gaps)
- Command: `/speckit.review.errors` — error handling reviewer (silent failures, catch blocks)
- Command: `/speckit.review.types` — type design analyzer (encapsulation, invariants)
- Command: `/speckit.review.simplify` — code simplification advisor (clarity, complexity)
- Targeted review via aspect arguments (`/speckit.review.run tests errors`)

### Requirements

- Spec Kit: >=0.1.0
- git: Required for change detection
