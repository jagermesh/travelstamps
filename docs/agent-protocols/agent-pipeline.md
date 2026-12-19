# Agent pipeline (tests, implementation, reviews)

Independent subagents (the docs reviewer is conditional), one orchestrator. The orchestrator is the main session: subagents do not call each other, so every hand-off goes through it. This is the default way to implement a change when the user asks for one.

The point of every role is a **fresh context**: it gets its skill and only the inputs listed below, never the author's reasoning. Rules that are specific to this project (data safety, privacy, layout) live in `AGENTS.md`; the role skills read it.

## Roles

| Agent | Does | Gets | Never gets | May write |
| --- | --- | --- | --- | --- |
| `test-writer` | writes tests before the code; also characterization tests for existing behavior that has none | task text, target type / function names (or the area and the docs that define its behavior) | planned fix | `Tests` only (and test blocks / fixtures the project names in `testing.md`) |
| `developer` | implements until the tests are green; writes the user-visible text the change needs | task text, tests + run command; in fix rounds, the findings only | n/a | production code, README / store / in-app text / What's New / user docs for user-visible changes; never tests |
| `code-reviewer` | reviews the diff (or a named area) against the task and `AGENTS.md` | task text, diff base or area | developer's explanations | nothing |
| `docs-reviewer` | checks README, store text, in-app copy, What's New and user docs against the task and the code; user-visible changes only | task text, diff base | developer's explanations | nothing |
| `test-reviewer` | audits the tests against the task (or an area) | task text, diff base or area | writer's explanations | nothing |
| `branch-reviewer` | reviews a whole branch before a PR or on request (outside the numbered flow) | base branch, PR number, language, task text if known | author's explanations, PR description, bot comments | nothing |

Skills with the full rules: `.agents/skills/<role>/SKILL.md`. Claude Code runs each as the subagent of the same name from `.claude/agents/<role>.md`; `.claude/skills` is a symlink to `.agents/skills`, so edit only `.agents/skills`. In other tools (Cursor, Codex) run the role as a subagent if the tool has them; otherwise open a separate session, give it the role's `SKILL.md` and the inputs from the table, and copy its report back by hand. The flow and the orchestrator rules are the same.

## Flow

```
task
 0. prepare             -> task branch, base merged in, backlog file (orchestrator, before the agents; skipped on the base branch)
 1. test-writer         -> tests, red run (orchestrator checks it)
 2. developer           -> code (and user-visible text), the change's own tests green, then ./Scripts/check.sh --build
 3. code-reviewer       -> findings --bug/security/perf/rule--> developer --> code-reviewer   (4 rounds max)
 4. docs-reviewer       -> (only if user-visible) findings --bug/rule--> developer --> docs-reviewer   (4 rounds max)
 5. test-reviewer       -> findings --bug/empty assert--> test-writer
                                      --> developer if code must change
                                      --> test-reviewer                          (4 rounds max)
 6. final report to the user
```

Steps run one after another, never in parallel: a fix from an earlier review can change what the next one must look at. (Exception: read-only reviewers of **different areas** may run in parallel in an audit, see `whole-project-audit.md`.)

**Step 4 runs only when** the change is visible to a user (a new ability, screen, menu entry, setting, shortcut, changed copy, a permission, an import, a notification) or the diff touches a file listed under "Docs that must match the code" in `AGENTS.md`. Otherwise skip it and write "docs review skipped: no user-visible change" in the report. The developer writes the text; the docs reviewer never does.

## Step 0: prepare the branch

Skip it (`skipped: <reason>`) when the project does not use task branches, or the current branch **is** the base.

1. **Task text.** When the user gives only a ticket number, do not ask where to get it: search the tracker (for GitHub: `gh issue list --state all --search '"[N]" in:title' --json number,title,state,url,body`, then `gh issue view <n> --comments`). The body and the human comments are the task text for every brief. Ask only if nothing matches.
2. **Branch.** Work happens on the branch named after the ticket (or the project's convention). If it does not exist, create it from the **base** (`git fetch origin <base>`, `git switch -c <name> origin/<base>`), never from the current branch, and only when the working tree is clean; otherwise ask. If it exists, switch to it.
3. **Bring the base in.** Require a clean working tree (else stop and ask; never stash or discard). `git fetch origin <base>`, then `git merge origin/<base>`. Conflicts: stop and ask; do not resolve on your own, do not abort silently. Never push, never rebase, never force. This merge commit is the one commit the protocol allows without a separate ask. Report in the final report whether anything new came in.
4. **Backlog.** Create or open the task's backlog file (`backlog.md`).

## Checklist (always visible)

Before the first step, write the steps as a visible checklist (the tool's task list if it has one) with exactly these names:

0. prepare: branch, base merged, backlog file
1. test-writer: tests, confirmed failing
2. developer: code (and user-visible text), the change's own tests green, full check ok
3. code-reviewer
4. docs-reviewer
5. test-reviewer
6. final report

Tick a step only when done. A step that does not run is not deleted: mark it `skipped: <reason>` (for example `docs-reviewer: skipped, no user-visible change`, `test-writer, test-reviewer: skipped, style only`). The task is not finished while a step is neither ticked nor skipped. The final report repeats the checklist with each step's outcome.

## Orchestrator rules

1. **Brief each agent from the task, not from your opinion.** Pass the task text and names (if you do not know the method names, give the type and what must change; `test-writer` finds the methods). Never pass your planned fix to `test-writer`; never pass the developer's reasoning to a reviewer. Briefs for `developer` and `code-reviewer` name `AGENTS.md`, `docs/architecture.md` (if present) and any opt-in protocol the change matches (`testing.md`, project conventions): agents do not open them on their own.
2. **Confirm red yourself** after step 1: the new tests fail **by assertion**, not by a compile error from a type the task did not name. A compile error naming exactly the types the task introduces is expected red; the writer lists them. A passing new test means the behavior exists or the test is weak: resolve before step 2.
3. **Triage findings.** Send back only a `bug` (wrong behavior, data loss, regression, task not met), a `security` hole, a `perf` problem (measured or clearly shown on a realistic input), a `rule` break from `AGENTS.md`, an empty or weak assertion, or a missing test for a task behavior. `nit`s and taste are dropped and listed in the final report with the reason.
4. **Test changes go through the writer.** If the developer reports a disputed test, or a reviewer says a test is wrong, send it to `test-writer`. Nobody else edits tests. A characterization test that fails on current code is a finding, not a test to loosen.
5. **Round limit:** 4 rounds per reviewer pair. After the last round, report what is still open instead of looping.
6. **After any fix round** rerun `./Scripts/check.sh` (or the focused tests) yourself before the next step.
7. **Stop and ask the user only on the triggers in `AGENTS.md`.** Everything else you decide, record in the backlog, and report.
8. **Git:** no subagent stages, commits or pushes. Leave everything unstaged. The exceptions are step 0 (the local merge of the base, never a push) and a PR request, where you commit and push only under "Proceed or ask" in `create-pull-request.md`.
9. **Stay the orchestrator, with one allowance.** You brief agents, run the checks, triage, keep the checklist and the backlog, and write the report; you do not write or review code or tests in your own context. The allowance: a **trivial fix** (a typo, a label, a comment, a wording fix in docs, a formatting or naming nit, an obvious one-line correction a reviewer flagged) in files no running or already briefed agent is working on (rule 11). Never yourself: tests, anything under "Never a small fix" in `AGENTS.md`, any behavior change. After it rerun the check and list it in the final report under "Fixed by the orchestrator"; if a review already ran, say it was not independently reviewed. In doubt, run the agent or ask.
10. **Follow-ups go to the agent that owns the work.** A correction or extra requirement (from the user or a reviewer) that falls inside what an agent was already given goes to that same agent (`SendMessage` in Claude Code; elsewhere into the next brief of that role), not into your own edit and not into a new agent, so nothing is changed twice. A **new behavior requirement goes to `test-writer` first**; if `developer` is already running, tell it a requirement was added and new tests will follow, then send the findings as a fix round. If a change alters what a later step already checked, rerun those steps and update the checklist. Unsure who owns it: ask the user.
11. **Two agents never edit the same file at once.** Fix rounds that touch a big shared file run one developer at a time.
12. **Keep the backlog current without being asked** (`backlog.md`): every question and assumption goes in before it is asked, every decision under its question with the date, every open review finding as an Issue. Subagents do not edit the file; they report questions and assumptions to you.
13. **Reports are self-contained.** Ask each agent to write its final message so you can pass it on without rereading the conversation; relay `branch-reviewer` output as written.

## Branch review and PR gate (outside the numbered flow)

Do not review a branch in the session that did the work: it is anchored by what it built. Always hand the review to `branch-reviewer` (a fresh context). It has its own entry points: a branch / PR review request, and the review gate before creating or updating a PR. It reads the whole delta (`<base>...HEAD` plus local changes) by `branch-code-review.md`, so it catches what a per-task review cannot: effects that accumulate across tasks, files left out, rules broken between commits. It is not run on every pipeline pass.

- Brief it with the base, the PR number, the review language (the language the user writes in), and the task text if known. If not known it reads the linked issue (or the backlog item) itself, and only then infers the requirement from the diff and says so. Never give it the author's explanations.
- **Review request:** relay its review to the user as written; do not soften or reorder it.
- **PR request:** it is the review gate of `create-pull-request.md`. Show its findings to the user. Real `Critical` / `High` / `Medium` findings go back to `developer` (4 rounds max, re-review the touched paths); `Low` is listed, not sent back. The rest of that protocol (test gate, user-visible text check, commit and push when nothing blocks and there is no doubt, otherwise ask) stays with the orchestrator.
- A verdict of `INCOMPLETE` (files in scope not read) is not an approval: send the unread files back for another pass before accepting.
- It edits nothing and never touches the hosting service. Push, PR creation and thread replies stay with the orchestrator on the user's explicit ask.

For a PR request write this checklist first: 1. branch-reviewer (and fix rounds, re-review); 2. the change's own tests green; 3. user-visible text check; 4. commit, push and create the PR, or stop and ask; 5. QA notes (when the project uses them).

## When the pipeline does not apply

- **Small fix** (one function, obvious expected result): skip the subagents, write the test first and show it red in the report. This is the one place where the orchestrator writes a test itself. **Never** for anything under "Never a small fix" in `AGENTS.md`: run the full pipeline however short the change.
- **No behavior** (copy, layout, styling, theme, wiring, artwork): skip steps 1 and 5. Run `developer` and `code-reviewer`, or edit directly for a trivial edit. `./Scripts/check.sh --build` must pass. A direct edit does not skip `docs-reviewer` when the change is user-visible; the shortcut: `grep` the docs for the old text and, if nothing mentions it, write "docs: no mention of the changed text" in the report; if a doc does mention it, updating it is a trivial fix, then run `docs-reviewer`.
- **Adapters to outside services** (parsers, API clients, importers): tests use recorded fixtures and cover malformed, empty and missing-field input; no test touches the network. A source error never turns into a plausible-looking default value.
- **Schema / migration / protocol work:** the developer follows the matching protocol named in `AGENTS.md`; the pipeline wraps it, it does not replace it.
- **Audit of existing code:** `whole-project-audit.md`.
- **Generated files:** never hand-edited; the developer regenerates them with the project's script only when their source changed.

## Final report (to the user, once)

- **Checklist** with each step's outcome.
- **Fixed by the orchestrator:** trivial fixes made without an agent, and whether a review saw them.
- **Tests:** the list and what each checks; the red result; isolation per test (as `testing.md` names it); the command to run them.
- **Implementation:** files changed, one line each; the change's own tests (the filters run), the whole suite and the full check result.
- **Code review / Docs review / Test review:** rounds used, fixed and open findings (docs: or "skipped: no user-visible change").
- **Dropped findings** (no bug, no empty assertion) with the reason.
- **Assumptions** and anything not verified (real device, live service, signed build, sync). These are the open items of **Questions** in the backlog file, which is linked.
