# Agent pipeline (tests, implementation, three reviews)

Five independent subagents (the docs reviewer is conditional), one orchestrator. The orchestrator is the main session: subagents do not call each other, so every hand-off goes through it. This is the default way to implement a change.

This protocol is app-agnostic: to reuse it in another app, copy `CLAUDE.md`, `AGENTS.md` (adapt the rules), this file, `.claude/agents/` and `.agents/skills/`, and replace the test command and layout names.

## Roles

| Agent | Does | Gets | Never gets | May write |
| --- | --- | --- | --- | --- |
| `test-writer` | writes Swift Testing tests before the code | task text, target type / function names | planned fix | `Tests/` only |
| `developer` | implements until the tests are green | task text, tests + run command; in fix rounds, findings only | n/a | production code, README / AppStore text for user-visible changes; never tests |
| `code-reviewer` | reviews the diff against the task and `AGENTS.md` | task text, diff base | developer's explanations | nothing |
| `docs-reviewer` | checks README, store text and in-app copy against the task and code; user-visible changes only | task text, diff base | developer's explanations | nothing |
| `test-reviewer` | audits the tests against the task | task text, diff base | writer's explanations | nothing |
| `branch-reviewer` | reviews a whole branch before a PR or on request (outside the numbered flow) | base branch, language, task text | author's explanations | nothing |

Skills with the full rules: `.agents/skills/<role>/SKILL.md`. Claude Code runs each as the subagent of the same name from `.claude/agents/`. In other tools run the role in a separate session with its `SKILL.md` and the inputs from the table.

## Flow

```
task
 1. test-writer     -> tests, red run (orchestrator checks it)
 2. developer       -> code, tests + whole suite green, simulator build ok
 3. code-reviewer   -> findings --bug/rule--> developer --> code-reviewer   (max 4 rounds)
 4. docs-reviewer   -> (only if user-visible) findings --> developer --> docs-reviewer   (max 4 rounds)
 5. test-reviewer   -> findings --bug/empty assert--> test-writer (and developer if code must change) --> test-reviewer (max 4 rounds)
 6. final report to the user
```

Steps run one after another, never in parallel.

## Checklist (always visible)

Before step 1 write the steps as a visible checklist with exactly these names:

1. test-writer: tests, confirmed failing
2. developer: code, suite green, build ok
3. code-reviewer
4. docs-reviewer
5. test-reviewer
6. final report

Tick a step only when done. A step that does not run is marked `skipped: <reason>` (for example `test-writer, test-reviewer: skipped, UI only`). The task is not finished while a step is neither ticked nor skipped.

## Orchestrator rules

1. **Brief each agent from the task, not from your opinion.** Pass the task text and names. Never pass your planned fix to `test-writer`, never pass the developer's reasoning to a reviewer. Briefs for `developer` and `code-reviewer` name `docs/architecture.md` and, for anything visual, `docs/art-style.md`: agents do not open them on their own.
2. **Confirm red yourself** after step 1: the new tests fail by assertion, not by a compile error from a missing type the task did not name. A passing new test means the behavior exists or the test is weak: resolve before step 2. (Missing symbols are expected red when the task introduces a new type; the writer lists them.)
3. **Triage findings.** Send back only a `bug` (wrong behavior, data loss, regression, task not met), a `rule` break from `AGENTS.md`, an empty or weak assertion, or a missing test for a task behavior. `nit`s are dropped and listed in the final report.
4. **Test changes go through the writer.** Nobody else edits tests.
5. **Round limit:** four rounds per reviewer pair, then report what is still open.
6. **After any fix round** rerun `./Scripts/check.sh` yourself.
7. **Stop and ask the user only on the triggers in `AGENTS.md`.**
8. **Git:** no subagent stages, commits or pushes. Leave everything unstaged.
9. **Stay the orchestrator,** with one allowance: a trivial fix (typo, label, comment, obvious one-liner; never tests, CloudKit models, catalog IDs, scoping) in files no running agent works on; rerun the suite; list it in the report under "Fixed by the orchestrator" and say whether a review saw it.
10. **Follow-ups go to the agent that owns the work** (`SendMessage` to the running agent). A new behavior requirement goes to `test-writer` first. If a change alters what a later step already checked, rerun those steps and update the checklist.

## Branch review and PR gate

Do not review a branch in the session that did the work. `branch-reviewer` reads the whole delta (`<base>...HEAD` plus local changes), every file, and ends with a Coverage section; unread files make the verdict `INCOMPLETE`. Findings `Critical` / `High` / `Medium` that are real go back to `developer` (max 4 rounds); `Low` is listed. It edits nothing.

## When the pipeline does not apply

- **Small fix** (one function, obvious expected result): skip the subagents, write the test first and show it red in the report. Never for CloudKit models, catalog IDs, or scope logic.
- **No Core behavior** (copy, layout, styling, artwork): skip steps 1 and 5; run `developer` and `code-reviewer`; the simulator build must pass.
- **Catalog data changes** (`Scripts/` catalog builder, bundled JSON): the developer follows `docs/architecture.md` "Catalog"; tests check the invariants (unique stable IDs, valid country codes, categories, coordinates).

## Final report (to the user, once)

- **Fixed by the orchestrator**
- **Tests:** list, what each checks, the red result, the command (`./Scripts/check.sh`).
- **Implementation:** files changed, one line each; suite and build result.
- **Code review / Docs review / Test review:** rounds, fixed and open findings (docs: or "skipped").
- **Dropped findings** with the reason.
- **Assumptions** and anything not verified (simulator visuals, real device, iCloud sync).
