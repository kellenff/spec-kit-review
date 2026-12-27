# Changelog

All notable changes to this extension will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Command: `/speckit.review.test-rules`, run by `/speckit.implement` through a mandatory `before_implement` hook — which kind of test each behavior needs, when to write it, and seeing it fail
- Claude plugin and skill: `thorough-review` — tiered review of code and written artifacts through Paseo profiles, harness subagents or the chat, with `/thorough-review:setup` to build the tier table
- `models` map in `review-config.yml` to send a role to a different subagent; `review-blend log` records it with `--agent`
- Command: `/speckit.review.tasks` — flags tasks marked done with no matching code
- Critic commands: `speckit.critic.spec-reasoning` and `speckit.critic.plan-reasoning`, with OpenCode agents and LiteLLM aliases

### Changed

- The spec and plan critics moved from `examples/critic/` to `extensions/critic/`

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
