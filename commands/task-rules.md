---
description: Task rules for task generation — end every user story with a refactor task that cleans up the code and shrinks its tests.
---

# Task Rules for Task Generation

**Arguments (optional):** "$ARGUMENTS"

Follow these rules when generating `tasks.md`. They add to the task generation rules; they do not replace them. If the project constitution or guidelines conflict with a rule, the project wins: say which rule you dropped.

This command changes nothing by itself. Read the rules, then return to task generation.

## End each user story with a refactor task

- The last task of every user story phase, just before its checkpoint, is a refactor task. Setup, Foundational and Polish phases get none.
- Use the normal format: the next sequential ID, the story label and exact paths. Never mark it `[P]`: it depends on every other task in its story.
- Name the source and test files the story's other tasks create or change. The task covers only this story's code in them.
- A sample "Code cleanup and refactoring" task in the Polish phase covers only duplication across stories. Leave it out if there is a single story.
- Add "Refactor last, with all of the story's tests passing" to the "Within Each User Story" list, if `tasks.md` has one.

Example:

```text
- [ ] T018 [US1] Refactor User Story 1 with its tests passing: clean up src/models/user.py and src/services/user_service.py, then shrink tests/unit/test_user_service.py without losing coverage
```
