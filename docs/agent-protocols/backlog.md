# Backlog

Where questions, decisions, problems and ideas live, so that nothing exists only in a chat. Two shapes, picked per project by `Backlog` in `AGENTS.md`; a project may use both.

| Mode | File | Use when |
| --- | --- | --- |
| `product` | `support/BACKLOG.md` (+ optional `support/FEEDBACKS.md`, `support/ideas/<topic>.md`) | An app or product with one long-lived line of work: iPhone / Mac apps, sites, libraries. Items outlive any branch. |
| `branch` | `docs/backlog/<branch>.md` | Work arrives as tickets, each on its own branch and PR (web platforms, client work). The file belongs to the task and is committed with the branch. |
| `both` | the branch file for the task, the product file for what outlives it | A product that also takes ticket-sized branches. |

Who writes: the **orchestrator**, without being asked. Subagents never edit these files; they report questions and assumptions in their final message and the orchestrator writes them in. The final report links the file and its "Assumptions" are the open Questions.

## Rules (both modes)

- **Question first.** Write a question into **Questions** as soon as it comes up, **before** asking the user, together with every assumption an agent or the orchestrator made where the task text was silent. Stamp it `(asked YYYY-MM-DD)`.
- **Decision under the question.** When the user (or the task owner) answers, tick it and add `Decision (owner, YYYY-MM-DD): <what and why, one or two lines>` under it. A decision is never only in the chat.
- **Never delete an item.** Tick it, or strike it through (`~~...~~`) with the reason. A fixed item says where (`file`, commit, test name).
- **Stable IDs.** A product item gets an ID once (`AREA-n`, for example `UPD-3`, `CK-2`, `BKP-1`) and keeps it; branch items are numbered `Q1`, `Q2`...
- **Items are checklists:** `[ ]` to do, `[~]` in progress or decision pending, `[x]` done. Kinds: 🐞 bug, ✨ feature, 🧹 chore. Newest at the top of each section.
- **"TO check" for the owner.** What an agent cannot verify (a real device, iCloud, a signed build, a live service, a visual) is written as a `[ ] TO check:` sub-item under the done item, with the exact steps. The owner ticks it.
- **Reviews feed it.** A real review finding that is not fixed in this round becomes an Issue; a `Low` finding the user defers becomes an Issue or, if the user asks for it, a tracker issue (`skipped-pr-items.md`).

## Mode `product`: `support/BACKLOG.md`

Header line and legend, then these sections in this order (see `support/BACKLOG.md` in the kit):

1. **Open questions for the owner**: decisions only the owner can take; each names the item it blocks in brackets, for example `[UPD-1]`, and states the options and the default. The orchestrator lists these at the top of the final report when any are open.
2. **Audit / work sections** (`## Audit 2026-12-18`, `## Next release`, one per piece of work): a one-paragraph header (who reviewed, how many rounds, check result, what is **not** verified), then items grouped by letter (`### A. Data loss`, `### B. ...`). Each item: ID, one line of what and where, `DONE <date> (<files>)` when finished, and the "TO check" sub-items.
3. **Ideas / parked**: things not decided and not now. A long idea gets its own file `support/ideas/<topic>.md` and one line here linking it.
4. **Done**: shipped items, moved here when a release goes out (one line each, with the version).

`support/FEEDBACKS.md` (optional): one entry per piece of tester or user feedback, newest at the bottom. Each entry: source and date (no personal data), the original text, status (`new`, `planned`, `declined`, `done`), notes, link to the backlog item, and the drafted reply when one was sent. Screenshots go in `support/illustrations/`.

## Mode `branch`: `docs/backlog/<branch>.md`

Created by the orchestrator in step 0 when work on the branch starts; committed with the branch like any other change.

```md
# <branch>: <task title>

Source: <issue / ticket link>   Base: <base branch or the PR this builds on>

## Questions

- [ ] Q1. <the question, one or two lines> (asked YYYY-MM-DD)
- [x] Q2. <the question> (asked YYYY-MM-DD)
  - Decision (owner, YYYY-MM-DD): <what was decided and why>

## Issues

- [ ] <a problem found: bug, gap, risk, review finding left open, test environment state>
- [x] <a fixed problem> — fixed in <commit / file>

## Features

- [ ] <a piece of the task still to build>
- [x] <a built piece> — <commit or files>
```

- **Questions** hold every assumption made where the task text is silent: names, rules, ordering, scope, defaults. The tests and the code are built on the answers.
- **Issues** hold problems found on the way. Tick one when it is fixed or dropped and say how.
- **Features** is the task broken into pieces; tick each when it is built **and** its tests are green. For staged work (several entities, several PRs) add a Stage line to Questions with the owner's order.

## Both modes: when a branch ends

When the branch is merged or abandoned, the orchestrator copies every still-open Issue, Feature and Question of the branch file into `support/BACKLOG.md` (a new item with an ID and a link to the PR) so nothing is lost with the branch. A branch file is never deleted.

## Choosing the mode in a new project

Ask only one thing: does the work arrive as tickets with their own PRs (`branch`), or as one ongoing line of work (`product`)? Start with `product`; add `branch` the first time a ticket-sized branch needs its own decision log.
