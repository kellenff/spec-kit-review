---
description: Test rules for implementation — pick the kind of test each behavior needs, and see every important test fail.
---

# Test Rules for Implementation

**Arguments (optional):** "$ARGUMENTS"

Follow these rules for every task in this implementation. They add to `tasks.md`; they do not replace it. If the project constitution or guidelines conflict with a rule, the project wins: say which rule you dropped.

This command changes nothing by itself. Read the rules, then return to the implementation.

## Choose the test

Pick each test by the question it answers, and use the smallest kind that can answer it.

| Work | Kind of test | When |
|------|--------------|------|
| Bug fix | The smallest kind that reproduces the bug | Before the fix |
| Business rule or decision | **Core**: plain values in, decision out | Before the code |
| Input parsing or validation | **Parser**: valid, malformed and edge-case input | Before the code |
| Code that coordinates other parts | **Collaboration**: outcomes and meaningful interactions, not internal call order | With the code |
| Something a caller assumes about a dependency | **Provider contract**: run against the real one, including missing results and errors | With the code |
| Database, network, file or serialization adapter | **Focused integration**: the real technology, including competing writers where they can occur | Once the interface settles |
| Critical user journey | **End-to-end**: wiring, configuration and authorization only | After it works |
| Refactor | Tests that pin today's behavior | Before any change |
| Styling, docs or configuration | Usually none: run the relevant check | After the change |

- Core tests use no database, clock, network or mocks. If a rule cannot be tested that way, separate the decision from the I/O when that is within the task; otherwise report it.
- Do not cover every business case end-to-end, and do not mock every internal function.
- If a real dependency cannot be made to fail on request, inject the fault on this side and report the dependency's own promise as documented but untested.

## See it fail

Every test of an important rule must be seen to fail for the right reason:

- **Test written first:** run it before the code exists. A compile error or a missing import is not the right reason.
- **Test written after:** commit or otherwise save the work, break the rule once, confirm the test fails, then restore exactly that edit. Never use a restore that could discard other uncommitted work.

Where order or precedence matters, swapping the two checks must make a test fail.

## Tasks

- A task that adds or changes non-trivial behavior includes its tests, even when `tasks.md` does not mention them. Write them as part of that task; do not add or renumber tasks.
- Do not mark a task done until its tests pass on a fresh run.

## At the end

Add a short test summary to the completion report: each important rule, the test that covers it, and how that test was seen to fail. List every rule left untested and why. Never report a check that did not run as passed.
