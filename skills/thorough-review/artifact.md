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

- Single critic: `MEDIUM`.
- Committee: `COMPLEX`, or `REASONING` when the user forced `REASONING`. If that row has no usable profile, use `COMPLEX` and say so in the critique.
- Then the strength floor in `author.md`.

## 5. What a critic looks for

Tag each finding Critical, Important or Suggestion and cite the section it concerns.

- Spec: ambiguity, contradictions, missing edge cases, untestable requirements.
- Plan: conflicts with project guidelines, hidden coupling, failure modes, slices that cannot run in parallel.
- Task list: requirements or plan decisions no task covers, tasks nothing in the spec or plan asks for, wrong order or missing dependencies, `[P]` tasks that touch the same file, vague or uncheckable tasks, missing tests.
- Design: unstated assumptions, gaps between the goals and the design, decisions without a reason, missing failure handling, anything a builder would have to guess.
- Prompt alignment (all kinds, regardless of author): unrequested scope expansion, unilateral requirements, goals or policies beyond the user's request or upstream docs, and quiet omissions or overrides of explicit user constraints (including clarification answers).

The critic also reads the project guidelines (`.specify/memory/constitution.md`, `CLAUDE.md` or equivalent) and, for a plan, its spec; for a task list, its spec and plan. If one of those is missing, the critique says so.

## 6. Single critic

1. Pick the first family in the row's key order that is not an author family. With the author unknown, avoid the orchestrator's own family instead. If there is none, use the first usable family and label the run `single-family`.
2. Brief it with the `paseo-handoff` headings: what to look for by kind (including Prompt alignment), the artifact path, the `SKILL.md` Task context block (using the commit fallback only when neither a conversation request nor an upstream `spec.md` or `plan.md` exists), the guidelines to read, the one file to write, and that the artifact is never edited. The file to write is `<artifact file name without extension>-critique.new.md` in the results folder. Give the format without the `author` line, and tell the critic to read nothing else in that folder: an earlier critique names the author.
3. When it finishes, add the `author` line and move the file over the critique file.

## 7. Committee

1. Read the `paseo-committee` skill.
2. Two members from two different families in the row: the first two that are not author families, else the first one that is not plus an author family. With one family, both come from it and the run is labelled `single-family`.
3. Same prompt for both—including Prompt alignment and the `SKILL.md` Task context block (using the commit fallback only when neither a conversation request nor an upstream `spec.md` or `plan.md` exists)—ending with exactly: This is analysis only. Do NOT edit, create, or delete any files. Do NOT write code.
4. Pass their disagreements between them until they converge.
5. Write the critique file yourself. Members never write it.

## 8. Other rungs

- `subagents`: a single critic is one subagent. A committee is two subagents working independently, reconciled by you.
- `in-chat`: you critique it yourself.

## 9. Critique file

```markdown
# Critique: <artifact path>

- kind: design
- mode: committee
- rung: paseo
- families: claude, gemini
- labels: none
- author: claude-opus-5-6 (claude, COMPLEX), from this conversation

## Critical
## Important
## Suggestion
## Divergence
```

- Each finding cites the artifact section it concerns, then one line of claim and one of reasoning.
- `author` is as in the code review report. You add the line, never the critic.
- `mode` is `single` or `committee`.
- `## Divergence` appears only for a committee. It says where the members disagreed and how it was settled.
