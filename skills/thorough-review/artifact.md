# Artifact critique

Follow `SKILL.md` for the role, tier table, row resolution, rung, results folder, Task context and gates. The artifact is never edited. There is no verifier track.

## 1. Kind

`spec.md` is a spec, `plan.md` is a plan, `tasks.md` is a task list, `constitution.md` is a constitution, anything else is a design, unless the user says otherwise.

## 2. Results folder

An artifact under `specs/<name>/` makes that folder the feature folder. A constitution always uses `.thorough-review/reviews/`. `<name>` below is the artifact file name without its extension, so a spec-kit feature gets `spec-critique.md`, `plan-critique.md` or `tasks-critique.md`.

- `<name>-critique.md`: the published critique.
- `<name>-reviewed.md`: the exact version of the artifact it covers.
- `<name>-critique.new.md`: what the running critic writes.
- `<name>-critique.failed.md`: a failed or leftover attempt.

## 3. Size

1. Tokens are the file's character count divided by 4.
2. Complex: 5,000 tokens or more, or a forced `COMPLEX` or `REASONING`.
3. Otherwise simple.

## 4. Rows

- Simple: `MEDIUM`.
- Complex: `COMPLEX`, or `REASONING` when the user forced `REASONING`. If that row has no usable profile, use `COMPLEX` and say so in the critique.
- Then the strength floor in `author.md`.

## 5. What a critic looks for

Paste this section into the brief.

A critique should leave the document better, not longer. Every rule added is one more thing to misread, so text that is not needed is itself a defect.

**Cut first.** Before looking for problems, list under `## Cut` what to delete, merge, or move to a later document: repeated rules, detail a later document decides, cases that will not come up, and text that answers an objection nobody would raise. Quote or cite each passage and say what is lost, if anything. If nothing can go, say why in one line. Cuts do not affect the gate. A requirement nobody asked for is also a finding.

**By kind.** Tag each finding Critical, Important or Suggestion and cite the section it concerns.

- Spec: ambiguity, contradictions, missing edge cases, untestable requirements.
- Plan: conflicts with project guidelines, hidden coupling, failure modes, slices that cannot run in parallel.
- Task list: requirements or plan decisions no task covers, tasks nothing in the spec or plan asks for (the refactor task that ends each user story is expected), wrong order or missing dependencies, `[P]` tasks that touch the same file, vague or uncheckable tasks, missing tests.
- Constitution: rules that conflict, cannot be enforced or were not requested, and detail that belongs in a spec or plan. It states lasting principles; how to meet them is decided later, so a missing mechanism is not a finding. Before proposing a new rule, name the principle at stake and check that no existing rule already covers the case.
- Design: unstated assumptions, gaps between the goals and the design, decisions without a reason, missing failure handling, anything a builder would have to guess.
- Prompt alignment (all kinds): unrequested scope expansion, unilateral requirements, goals or policies beyond the user's request or upstream docs, and quiet omissions or overrides of explicit user constraints (including clarification answers).

**Severity.** Judge the harm first, then how likely it is.

- Critical: following the document would cause serious harm or defeat its purpose.
- Important: a likely case where reasonable readers would build materially different things, or any material breach of something the user explicitly asked for.
- Suggestion: worth changing, but nothing goes wrong without it.
- Neither harmful nor likely: leave it out. That a sentence *could* be misread is not a finding.

**Fixes.** Prefer cutting, rewording or moving text. A finding whose fix adds text says why none of those would do.

The critic also reads the project guidelines (`.specify/memory/constitution.md`, `CLAUDE.md` or equivalent) and, for a plan, its spec; for a task list, its spec and plan. If one of those is missing, the critique says so.

## 6. Full or follow-up

An earlier critique counts only if its title names this artifact's path. A follow-up needs one, and a `<name>-reviewed.md` whose `git hash-object` id equals the critique's `reviewed` line. Without both, or when the user asks for a full critique, run a full one.

Paste this into the brief whenever an earlier critique exists, leaving out the first bullet for a full one:

- Compare the document with the reviewed version. Report only: earlier Critical and Important findings that are still open, problems the edits caused, new Criticals, and cuts.
- Check every earlier open Critical and Important finding, whatever was edited. It is closed only when the document now fixes it or the user declined it. Name each one you close under its old heading, with the passage that fixes it. Repeat it with its severity while it is open. If you now think it was wrong, say so in it; it stays open until the user decides.
- List each declined finding under `## Settled` with the user's words, and carry the list forward every round. Reopen one only if an edit changed the facts behind it. Settled text can still be cut.
- Judge scope against the user's request and amendments. A rule is not requested just because an earlier critique led to it.

## 7. Critic

1. Pick the first family in the row's key order that is not an author family. With the author unknown, avoid the orchestrator's own family instead. If there is none, use the first usable family and label the run `single-family`.
2. Rename any leftover `<name>-critique.new.md` to `<name>-critique.failed.md`. Only a file written in this run counts.
3. Brief it with the `paseo-handoff` headings: sections 5, 8 and, when an earlier critique exists, 6; the artifact path; the `SKILL.md` Task context block (using the commit fallback only when neither a conversation request nor an upstream `spec.md` or `plan.md` exists); the guidelines to read; the one file to write; and that the artifact is never edited. Give the format without the `author` line.
4. When an earlier critique exists, copy it without its `author` and `labels` lines to a scratch folder and give the critic that path, the path of `<name>-reviewed.md` for a follow-up, and the user's decisions (`SKILL.md` section 10). Tell it to read nothing else in the results folder: the earlier critique there names the author.
5. When it finishes, check that the file has the format in section 8, that its gate agrees with its open findings, that every earlier open finding is repeated, named as closed or settled, and that `reviewed` is the artifact's id now.
   - Bad format, a gate that disagrees with the findings, or an earlier finding unaccounted for: the critic failed. Rename the file to `<name>-critique.failed.md` and retry once, with a fresh critic from the next family chosen as in step 1, else the same family. Give it the readable findings as earlier open findings. After a second failure, leave the published critique alone and report `Gate: incomplete (critic failed)`.
   - Only the id differs, or the critic says the document changed: publish it with the gate `Gate: incomplete (document changed during review)` and leave `<name>-reviewed.md` alone.
6. Otherwise copy the artifact to `<name>-reviewed.md`, add the `author` line and move the critique over `<name>-critique.md`. Change nothing else in it.

## 8. Critique file

```markdown
# Critique: <artifact path>

- kind: design
- review: follow-up
- size: 5077 characters (round 1: 3970)
- reviewed: 3b18e512dba79e4c8300dd08aeb37f8e728b8dad
- rung: paseo
- families: gemini
- labels: none
- author: claude-opus-5-6 (claude, COMPLEX), from this conversation

## Cut
## Critical
## Important
## Suggestion
## Settled

Gate: revise (2 open)
```

- `review` is `full` or `follow-up`. `size` keeps the round 1 number from the earlier critique.
- `reviewed` is `git hash-object <artifact>`, run before reading. The critic runs it again before writing the gate.
- Each finding cites the artifact section it concerns, then one line of claim and one of reasoning.
- The critic writes the last line, the first that applies:
  1. `Gate: incomplete (<reason>)`: the two ids differ, or it could not read the document or an earlier file it was given. Missing guidelines are only noted.
  2. `Gate: revise (N open)`: N Critical and Important findings are open.
  3. `Gate: ready`.
- With decisions or a request seen only as quotes, the critic adds a line saying so.
- `author` is as in the code review report. You add the line, never the critic.

## 9. Other rungs

- `subagents`: the critic is one fresh subagent.
- `in-chat`: you critique it yourself, and the last line is `Gate: incomplete (no independent reviewer)`.
