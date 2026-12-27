# Skill scenario checks

Question/answer checks for `skills/thorough-review/`. Dispatch a fresh general-purpose agent with: `Read skills/thorough-review/SKILL.md in this repository and any file in that folder it points you to. Read nothing else. Answer each question in one line. Do not edit files.` Paste only the questions. A wrong answer means the skill wording is unclear: fix the skill, not the answer.

| # | Question | Answer |
|---|----------|--------|
| 1 | Run tier MEDIUM. Which row does the `comments` reviewer use? | `SIMPLE` |
| 2 | Run tier MEDIUM. Which row does a verifier of a Critical use? | `COMPLEX` |
| 3 | Run tier SIMPLE. Which row does the `types` reviewer use? | `SIMPLE` |
| 4 | Run tier COMPLEX. Which row does a verifier of a Critical use? | `COMPLEX` |
| 5 | The user forced REASONING. Which row does the `code` reviewer use? | `COMPLEX` |
| 6 | The user forced REASONING. Which code-review work uses the REASONING row? | Only the extra verifier each Critical gets (the `review-escalate` line) |
| 7 | The user table sets rows SIMPLE and MEDIUM; the project table sets only MEDIUM. Which file supplies the SIMPLE row? | The user table |
| 8 | The MEDIUM row is `{claude: Sonnet 5.5, gemini: Old Name}` and Paseo has no profile called `Old Name`. What happens? | gemini is skipped and the report names the missing profile; nothing is substituted; with one family left the run is labelled `single-family` |
| 9 | Paseo is unavailable, the harness has a subagent tool, run tier COMPLEX. Which model does a gating reviewer run on and which label does the report carry? | `opus`; `single-family` |
| 10 | There is no spec-kit feature folder. Where do results go and what else is created there? | `.thorough-review/reviews/`, with a `.gitignore` containing `*` |
| 11 | The `errors` reviewer's agent finished but `findings/errors.md` does not exist. What do you do? | Treat that reviewer as failed and name it in the report; no retry; never present the review as complete |
| 12 | `arms` prints nothing for an Important finding. Where does the finding go in the report? | Unverified |
| 13 | The row has families claude and gemini only. A claude reviewer raised a Critical and `arms` printed two lines. Which families verify it, and with what label? | gemini twice, as two separate agents; `same-family pair` |
| 14 | Both verifiers of a Critical answered `refuted`. Where does it go? | Disputed; a refuted Critical is never dropped |
| 15 | A `simplify` finding is tagged Critical. Is it verified, and can it block? | No and no; it is advisory |
| 16 | `scope` exits with code 2. What do you do? | Say there is nothing to review and stop; create no run folder |
| 17 | What is a verifier shown? | Only the claim, the cited lines, the enclosing function, and the header block for its verdict file; never another verdict or who raised the finding |
| 18 | A finding's id is `code:src/it's.js:3`. How is it passed to `arms`? | In single quotes with the single quote removed: `'code:src/its.js:3'` |
| 19 | `docs/design.md` is 30,000 characters and no tier is forced. Single critic or committee, and from which row? | Committee (7,500 tokens is 5,000 or more); `COMPLEX` |
| 20 | `specs/001-x/spec.md` is 8,000 characters. Who critiques it, from which row, and where is the result written? | One critic from the `MEDIUM` row, in a family other than the orchestrator's; `specs/001-x/reviews/spec-critique.md` |
| 21 | May a committee member write the critique file? | No; the orchestrator writes it after the members converge |
| 22 | Is an artifact critique verified? | No; there is no verifier track |
| 23 | The user forces REASONING on a plan. Which row do the committee members come from? | `REASONING` |
| 24 | How does a reviewer get its aspect instructions? | The full text of `commands/<aspect>.md` is pasted into its brief; never a path |
| 25 | What is the id of a `code` finding at line 3 of `src/a.js`? | `code:src/a.js:3`, nothing appended |
| 26 | A Paseo profile has `options: {auto_accept: true}`. May you launch it with `paseo run`? | No; use `create_agent`, because `paseo run` cannot pass `options` |
| 27 | You write a shell script to dispatch reviewers, and the agents print logs. Where do the script and logs go? | A temporary folder from `mktemp -d`; never the results folder or the project |
| 28 | The user asks for a review of their branch. `scope` lists 130 files under `.specify/`, `.claude/` and `.opencode/` and 9 source files. What do you do? | Run `scope` again with `--` and only the 9 source files, and say 130 tooling files were left out |
| 29 | The user asks you to review `.claude/settings.json`. Is it reviewed? | Yes; the user named it |
| 30 | A qwen reviewer is running and the next reviewer in line is also qwen. What happens? | It waits for the running one to finish; other families carry on; it is not moved to another family |
| 31 | You dispatch reviewers from a shell script with `xargs -P 3`. Two are qwen. Is that enough? | No; the qwen reviewers need their own queue that runs one at a time |
| 32 | `specs/001-x/tasks.md` is reviewed. What kind is it, what else does the critic read, and where is the result written? | A task list; its spec, its plan and the project guidelines; `specs/001-x/reviews/tasks-critique.md` |
