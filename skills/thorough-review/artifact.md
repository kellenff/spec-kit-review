# Artifact critique

Follow `SKILL.md` for the role, tier table, row resolution, rung and results folder. The artifact is never edited. There is no verifier track.

## 1. Kind

`spec.md` is a spec, `plan.md` is a plan, `tasks.md` is a task list, anything else is a design, unless the user says otherwise.

## 2. Results folder

An artifact under `specs/<name>/` makes that folder the feature folder. The critique file is `<results folder>/<artifact file name without extension>-critique.md`: `spec-critique.md`, `plan-critique.md` or `tasks-critique.md` inside a spec-kit feature.

## 3. Size

1. Tokens are the file's character count divided by 4.
2. Complex: 5,000 tokens or more, or a forced `COMPLEX` or `REASONING`.
3. Otherwise simple.

## 4. Rows

- Simple: `MEDIUM`.
- Complex: `COMPLEX`, or `REASONING` when the user forced `REASONING`. If that row has no usable profile, use `COMPLEX` and say so in the critique.
- Then the strength floor in `author.md`.

## 5. What a critic looks for

Tag each finding Critical, Important or Suggestion and cite the section it concerns.

- Spec: ambiguity, contradictions, missing edge cases, untestable requirements.
- Plan: conflicts with project guidelines, hidden coupling, failure modes, slices that cannot run in parallel.
- Task list: requirements or plan decisions no task covers, tasks nothing in the spec or plan asks for (the refactor task that ends each user story is expected), wrong order or missing dependencies, `[P]` tasks that touch the same file, vague or uncheckable tasks, missing tests.
- Design: unstated assumptions, gaps between the goals and the design, decisions without a reason, missing failure handling, anything a builder would have to guess.
- Prompt alignment (all kinds, regardless of author): unrequested scope expansion, unilateral requirements, goals or policies beyond the user's request or upstream docs, and quiet omissions or overrides of explicit user constraints (including clarification answers).

The critic also reads the project guidelines (`.specify/memory/constitution.md`, `CLAUDE.md` or equivalent) and, for a plan, its spec; for a task list, its spec and plan. If one of those is missing, the critique says so.

## 6. Critic

1. Pick the first family in the row's key order that is not an author family. With the author unknown, avoid the orchestrator's own family instead. If there is none, use the first usable family and label the run `single-family`.
2. Brief it with the `paseo-handoff` headings: what to look for by kind (including Prompt alignment), the artifact path, the `SKILL.md` Task context block (using the commit fallback only when neither a conversation request nor an upstream `spec.md` or `plan.md` exists), the guidelines to read, the one file to write, and that the artifact is never edited. The file to write is `<artifact file name without extension>-critique.new.md` in the results folder. Give the format without the `author` line, and tell the critic to read nothing else in that folder: an earlier critique names the author.
3. When it finishes, add the `author` line and move the file over the critique file.

## 7. Other rungs

- `subagents`: the critic is one subagent.
- `in-chat`: you critique it yourself.

## 8. Critique file

```markdown
# Critique: <artifact path>

- kind: design
- rung: paseo
- families: gemini
- labels: none
- author: claude-opus-5-6 (claude, COMPLEX), from this conversation

## Critical
## Important
## Suggestion
```

- Each finding cites the artifact section it concerns, then one line of claim and one of reasoning.
- `author` is as in the code review report. You add the line, never the critic.
