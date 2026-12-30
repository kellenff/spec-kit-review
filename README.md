# Code review Extension for Spec Kit

Post-implementation code review with specialized agents for code quality, comments, tests, error handling, type design, and simplification. Orchestrates 6 focused review agents into a single consolidated report with severity-based grouping and actionable remediation guidance. It also offers a thorough review of the spec, plan and tasks as you write them, and gives `/speckit.implement` rules for choosing tests.

## Features

- **Coordinator** (`/speckit.review.run`): Orchestrates all agents, produces a consolidated report
- **Tiered Review** (`/speckit.review.blend`): Filtered diff, size tier, finder agents, then verification
- **Verifier** (`/speckit.review.verify`): Confirms or refutes Critical and Important findings
- **Task Verifier** (`/speckit.review.tasks`): Flags tasks marked done with no matching code
- **Task Alignment Reviewer** (`/speckit.review.alignment`): Flags unrequested changes, unilateral contract shifts, and weakened guardrails
- **Code Reviewer** (`/speckit.review.code`): Project guideline compliance, bug detection, code quality
- **Comment Analyzer** (`/speckit.review.comments`): Comment accuracy, documentation completeness, comment rot
- **Test Analyzer** (`/speckit.review.tests`): Behavioral coverage, critical gap identification, test resilience
- **Error Handling Reviewer** (`/speckit.review.errors`): Silent failure detection, catch block analysis, error logging
- **Type Design Analyzer** (`/speckit.review.types`): Encapsulation, invariant expression, usefulness, and enforcement
- **Code Simplifier** (`/speckit.review.simplify`): Clarity analysis, unnecessary complexity, redundant abstractions
- **Thorough Review** (`/speckit.review.thorough`): Runs the `thorough-review` skill on what the last step produced; offered after specify, clarify, plan, tasks and implement
- **Task Rules** (`/speckit.review.task-rules`): Loaded automatically by `/speckit.tasks`; ends each user story with a refactor task
- **Test Rules** (`/speckit.review.test-rules`): Loaded automatically by `/speckit.implement`; picks the kind of test each behavior needs, requires seeing it fail, and says how to refactor each story

## Installation

```bash
# From this repository (the community catalog installs the upstream extension, not this fork)
specify extension add review --from https://github.com/kellenff/spec-kit-review/archive/refs/tags/v1.5.0.zip

# Local development
specify extension add --dev /path/to/spec-kit-review
```

Verify installation:

```bash
specify extension list
# Should show:
#  ✓ Review Extension (v1.5.0)
#     Post-implementation comprehensive code review with specialized agents for code quality, comments, tests, error handling, type design, and simplification.
#     Commands: 14 | Hooks: 7 | Status: Enabled
```

## Usage

### Full Coordinated Review

Run all specialized agents against your changes and get a consolidated report:

```
/speckit.review.run
```

All commands (coordinator and individual agents) use the built-in `detect-changed-files` script to automatically identify what to review when no files are specified:
- **Feature branch**: Committed changes since the merge base with the default branch (main/master), plus any uncommitted work
- **Default branch**: Only uncommitted work (staged and unstaged changes)

You can skip the script entirely by telling the agent what to review:

```
/speckit.review.run only staged changes
/speckit.review.run only files in src/utils/
```

### Targeted Review

Run only specific agents by passing aspect names:

```
/speckit.review.run tests errors      # Only test and error handling analysis
/speckit.review.run code              # Only code quality review
/speckit.review.run comments simplify # Only comment analysis and simplification
```

Valid aspects: `code`, `comments`, `tests`, `errors`, `types`, `simplify`, `all`

### Parallel Review

By default agents run sequentially so you can act on each report as it arrives. Add `parallel` to launch all agents simultaneously for faster results:

```
/speckit.review.run all parallel      # Full review, all agents in parallel
/speckit.review.run tests errors parallel  # Parallel targeted review
```

Parallel mode is useful for comprehensive reviews where you want all findings at once rather than incremental feedback.

### Direct Agent Invocation

Run any agent directly for focused, deep analysis:

```
/speckit.review.code       # Code quality review
/speckit.review.comments   # Comment accuracy analysis
/speckit.review.tests      # Test coverage analysis
/speckit.review.errors     # Error handling review
/speckit.review.types      # Type design analysis
/speckit.review.simplify   # Code simplification suggestions
/speckit.review.tasks      # Tasks marked done with no matching code (report only)
/speckit.review.alignment  # Unrequested changes, unilateral contract shifts, and weakened guardrails (report only)
```

Each agent auto-detects changed files independently when invoked directly.

## Review Hooks

`/speckit.specify`, `/speckit.clarify`, `/speckit.plan`, `/speckit.tasks` and `/speckit.implement` each end by offering `/speckit.review.thorough`. It reviews what that step produced: `spec.md`, `plan.md`, `tasks.md` or the code. The hooks are optional, so nothing runs unless you accept. You can also run the command yourself, with a tier, a feature, an artifact (`spec`, `plan`, `tasks`) or file names as arguments.

It uses the `thorough-review` skill files shipped with this extension, so the Claude plugin is not needed.

This replaces the separate `critic` extension. If a project still has it, run `specify extension remove critic`; existing files in `specs/<feature>/reviews/` stay valid. For a `-reasoning` critique, use `/speckit.review.thorough REASONING`. Critiques no longer use `[NEEDS CLARIFICATION]` markers: you decide what to fix, or decline. If you copied the example OpenCode setup, also delete `review-spec-critic*.md` and `review-plan-critic*.md` from `~/.config/opencode/agents/` and the matching aliases from your OpenCode and LiteLLM configs.

## Test Rules During Implementation

`/speckit.implement` runs `/speckit.review.test-rules` first, through a mandatory `before_implement` hook. The rules match each piece of work to a kind of test (parser, core, collaboration, provider contract, focused integration or end-to-end), say when to write it, and require every important test to be seen failing. They follow the testing guidance of functional cells, but do not need that plugin. The project constitution wins over any rule it conflicts with.

To turn the rules off in a project, set `enabled: false` on the `speckit.review.test-rules` entry under `hooks.before_implement` in `.specify/extensions.yml`. Reinstalling the extension turns the hook back on.

## Refactor Task per Story

`/speckit.tasks` runs `/speckit.review.task-rules` first, through a mandatory `before_tasks` hook, so each user story in `tasks.md` ends with a refactor task. During `/speckit.implement`, the test rules carry it out: clean up the story's code with the tests untouched, then merge or delete redundant tests with the code untouched, and show that coverage held. A `tasks.md` generated before this hook has no refactor tasks; rerun `/speckit.tasks` before implementing to get them.

To turn it off in a project, set `enabled: false` on the `speckit.review.task-rules` entry under `hooks.before_tasks` in `.specify/extensions.yml`.

## Tiered Adversarial Review

```
/speckit.review.blend            # filter the diff, pick a tier, review, verify
/speckit.review.blend COMPLEX    # force a tier (REASONING is only ever forced)
/speckit.review.verify           # verify an existing report
```

| Tier | Filtered diff | Agents |
|------|---------------|--------|
| SIMPLE | under 5K tokens, 2 or fewer directories | code, errors, advisory; verifies Criticals only |
| MEDIUM | under 40K tokens, 5 or fewer directories | all six |
| COMPLEX | larger | all six plus a second code pass |
| REASONING | manual | as COMPLEX, plus `review-escalate` on Criticals |

Verdicts are appended to `specs/<feature>/reviews/verdicts.jsonl`, or `.specify/reviews/verdicts.jsonl` when there is no feature directory.

### Setup (OpenCode + LiteLLM)

Model ids in the examples are unconfirmed.

1. Add `examples/litellm/config.yaml` and `classifiers.py` to your gateway and fill in the placeholders.
2. Merge `examples/opencode/opencode.jsonc` into `~/.config/opencode/opencode.jsonc`, and copy `examples/opencode/agents/*.md` to `~/.config/opencode/agents/`. Fill in the placeholders for the `local` provider and `review-budget` agent.
3. Pin the six aspect commands, `/speckit.review.tasks` and `/speckit.analyze` to their subagents (after installing the review extension): `specify preset add --dev /path/to/spec-kit-review/examples/preset`. Spec Kit passes `agent:` through for Markdown commands, not in skills mode.

## Thorough Review (Claude plugin)

The same review as one skill, `thorough-review`, for any agent that loads skills. Model routing uses capability tiers from a small table of [Paseo](https://paseo.sh) profiles instead of named subagents. The spec-kit extension above runs the same skill through `/speckit.review.thorough`.

- Try it locally: `claude --plugin-dir /path/to/spec-kit-review`
- Install: `/plugin marketplace add kellenff/spec-kit-review`, then `/plugin install thorough-review@spec-kit-review`. A `Default commands/ folder is ignored` notice from Claude Code is expected.
- Review your changes: `/thorough-review:thorough-review`, optionally with a tier word (`SIMPLE`, `MEDIUM`, `COMPLEX`, `REASONING`), `author=<model>` or a file list.
- Critique a spec, plan, task list, constitution or design doc: the same command with the document's path. Run it again after editing for a follow-up; ask for a "full critique" to start over.
- Build the tier table from your Paseo profiles: `/thorough-review:setup`.

```yaml
tiers:                       # cheapest first; keys are model families, values are Paseo profile names
  SIMPLE:    {claude: Sonnet 5.5}
  MEDIUM:    {claude: Sonnet 5.5, gemini: Gemini 4 Neon}
  COMPLEX:   {claude: Opus 5.5,   gemini: Gemini 4 Neon}
  REASONING: {claude: Opus 5.5}     # used only when you force REASONING
max-parallel: {qwen: 1}      # most agents of one family at once (three overall)
subagents: {SIMPLE: haiku, MEDIUM: sonnet, COMPLEX: opus, REASONING: fable}
```

Your table lives in `~/.config/thorough-review/tiers.yml`; `.thorough-review/tiers.yml` in a project overrides it row by row.

Code aspects are reviewed by the family that wrote the code; when that is unknown or not in the row, by the first family in the row, so put the one you trust most first. The skill works out which model wrote the content, from `author=<model>`, the conversation or `Co-Authored-By` trailers. Reviewers are then at least as strong as the author where the tier table allows, other families are preferred for the second code pass, verification and critiques, and no reviewer is told who the author is. When Claude is an author family, code reviews also add a gating non-author `alignment` check across all tiers (including modified or deleted tooling files dropped from scope), and all artifact critiques check explicit prompt alignment.

Reports carry labels: `below-author` (the author model is stronger than the reviewers the tier allowed), `author-unranked` (the author model is not in your tier table, so it was treated as `COMPLEX`), `single-family` (one model family did all the work), `in-chat` (no Paseo or subagents, so verdicts are self-checks), `same-family pair` (two verifiers of one finding came from the same family).

Critiques are written to keep documents short. Each starts with what to cut, and a fix that adds text has to justify itself. A follow-up covers only earlier findings that are still open, problems your edits caused, new Criticals and further cuts, and shows how much the document has grown since round 1. To close a finding, fix it or say you decline it. A follow-up does not look for Important problems that earlier rounds missed.

Every review ends with a gate line. The agent running the review can close a gate, but only an independent reviewer can open one, and editing the reviewed content closes it again.

| Gate | Meaning |
|------|---------|
| `ready` / `clear` | Artifact / code: a reviewer found nothing that should stop you |
| `revise (N open)` | Artifact: N Critical or Important findings are neither fixed nor declined |
| `blocked by N confirmed Critical` | Code: fix these first |
| `incomplete (reason)` | Not a pass: a required reviewer or verifier failed twice, a disputed Critical needs your decision, the content changed during the review, or no independent reviewer was available (`in-chat`) |

For code, a gatekeeper agent checks that every required reviewer ran and that no finding was dropped or downgraded before it writes `clear`. These are instructions, not a lock: an agent with write access could still forge a gate, and Spec Kit steps do not check it.

Other harnesses: load `skills/thorough-review/` as a skill with the repository folder intact.

## Report Output

The consolidated report includes:

- **Critical Issues**: Must-fix issues identified by agents — file, line, description
- **Important Issues**: Should-fix issues — file, line, description
- **Suggestions**: Nice-to-have improvements — file, line, description
- **Strengths**: What's well-done in the PR
- **Recommended Action**: Prioritized remediation steps

## Configuration

### Models

Each role runs on a named subagent, and the subagent picks the model. To change this for one project, set `models` in `.specify/extensions/review/review-config.yml`:

```yaml
models:
  code: my-code-reviewer     # a subagent defined in your harness
  verify-a: my-verifier
```

Roles: `code`, `errors`, `tests`, `types`, `comments`, `simplify`, `second-code-pass`, `verify-a` to `verify-d`, `escalate`, `budget`. The map applies to `/speckit.review.run`, `.blend` and `.verify`. Directly invoked aspect commands and `/speckit.review.tasks` keep their pinned agent. `/speckit.review.thorough` uses its own tier table. To change a model everywhere, edit its alias in your LiteLLM config.

### Project Guidelines

If project-specific guidelines exist (`.specify/memory/constitution.md`, `CLAUDE.md`, `.github/copilot-instructions.md`, or equivalent), agents use them as additional review criteria for project-specific conventions and standards.

## Environment Requirements

- **git**: Required for change detection
- **spec-kit**: >= 0.1.0

## Token Usage

> **Heads up:** A full coordinated review (`/speckit.review.run`) dispatches 6 specialized agents, each of which reads the changed files independently. This can be token-intensive on larger PRs. To reduce costs, run targeted reviews (`/speckit.review.run code errors`) instead of the full suite.

## Recommended Workflow

```
1. Implement changes:       /speckit.implement
2. Run full review:         /speckit.review.run
3. Fix critical issues
4. Re-run targeted review:  /speckit.review.run code errors
5. Verify fixes resolved
6. Create PR
```

## Integration with Verify Extension

If you also use the [Verify Extension](https://github.com/ismaelJimenez/spec-kit-verify) (`spec-kit-verify`), the recommended workflow is:

```
1. Implement changes:       /speckit.implement
2. Verify spec alignment:   /speckit.verify.run
3. Run PR review:           /speckit.review.run
4. Fix issues and iterate
```

The verify extension validates that your implementation matches specification artifacts (spec.md, plan.md, tasks.md). The review extension then performs broader code quality analysis. When both are installed, the verify extension offers a handoff to run the review automatically after verification completes.

## Troubleshooting

### Issue: Command not available

**Solutions:**

1. Check extension is installed: `specify extension list`
2. Restart AI agent
3. Reinstall the extension using a command from [Installation](#installation)

### Issue: `Validation Error: Invalid alias 'speckit.review'`

**Solution:** Upgrade to v1.0.1 or later and invoke the coordinator with `/speckit.review.run`. Spec Kit now enforces three-segment alias names, so `/speckit.review` is no longer accepted by the validator.

### Issue: `Validation Error: Invalid script name 'detect-changed-files.sh'`

**Solution:** Upgrade to v1.0.2 or later. Spec Kit 1.0.0 started validating `provides.scripts` entries, where `name` must be a plain slug (`^[a-z0-9-]+$`) and the path belongs in `file:`. Versions up to v1.0.1 shipped the file name in `name`, so installing them on Spec Kit 1.0.x fails before any command is registered.

### Issue: "Not a git repository" error

**Solution:** The review extension requires git for change detection. Initialize a git repository with `git init` or run commands from within an existing repo.

### Issue: "No changes detected"

**Solution:** Make some code changes first. On a feature branch, commit changes. On the default branch, stage or modify files.

## Acknowledgments

This is a fork of [ismaelJimenez/spec-kit-review](https://github.com/ismaelJimenez/spec-kit-review).

The first version of this extension was modeled after the [PR Review Toolkit](https://github.com/anthropics/claude-code/tree/main/plugins/pr-review-toolkit) plugin for Claude Code by Anthropic.

## License

MIT License — see [LICENSE](LICENSE) file

## Support

- Issues: [https://github.com/kellenff/spec-kit-review/issues](https://github.com/kellenff/spec-kit-review/issues)
- Spec Kit Docs: [https://github.com/github/spec-kit](https://github.com/github/spec-kit)

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for version history.

Extension Version: 1.5.0 · Spec Kit: >=0.1.0
