# Agent protocols

Long checklists for multi-step work. **This folder is the source of truth**: do not copy the steps into skills, editor rules or chat memory. How to use: match the request to a row, open that file, follow it end to end.

| When | Open |
| --- | --- |
| **Implement a change** with independent agents: test writer, developer, code reviewer, docs reviewer, test reviewer | [agent-pipeline.md](agent-pipeline.md) |
| **Writing or changing tests**: framework, isolation, fixtures, what needs no test | [testing.md](testing.md) |
| **Backlog**: questions, decisions, issues, ideas; the product file and the per-branch file | [backlog.md](backlog.md) |
| **Audit existing code** or a whole project; "what is wrong / untested" | [whole-project-audit.md](whole-project-audit.md) |
| Branch / PR **code review** against the base | [branch-code-review.md](branch-code-review.md) |
| Create / update a **PR** | [create-pull-request.md](create-pull-request.md) |
| The **text of a PR description** | [pr-description-format.md](pr-description-format.md) |
| Pasted **Copilot / review-bot** comments to check or fix | [copilot-review-comments.md](copilot-review-comments.md) |
| **Check the PR for problems**: open review threads, then close them | [pr-review-threads.md](pr-review-threads.md) |
| **Skip a finding and create an issue** (`pr:skipped`) | [skipped-pr-items.md](skipped-pr-items.md) |
| **Comment on my changes**: what the user fixed after the developer | [change-comment.md](change-comment.md) |
| **QA change list** (optional) | [qa-change-list.md](qa-change-list.md) |
| **Release** (optional) | [release.md](release.md) |

## Layout (what lives where)

| Path | Role |
| --- | --- |
| `AGENTS.md` (repo root) | Always-on rules for every agent: git, English comments, tests first, checks, backlog mode, the project's own hard rules, review focus, stop-and-ask triggers, the trigger-to-protocol map. |
| `CLAUDE.md` (repo root) | `@AGENTS.md` plus the orchestrator's short form of the pipeline. |
| `docs/agent-protocols/` | The checklists. One file per workflow. Humans and any agent can follow them. |
| `.claude/agents/*.md` | The subagents (`test-writer`, `developer`, `code-reviewer`, `docs-reviewer`, `test-reviewer`, `branch-reviewer`). Thin: each points at its skill. |
| `.agents/skills/*/SKILL.md` | The role procedures, plus thin auto-trigger adapters for the protocols above. `.claude/skills` is a symlink to `.agents/skills`: edit only `.agents/skills`. Description = when it fires. Body = "read the protocol". No duplicated steps. |
| `support/BACKLOG.md` or `docs/backlog/` | The backlog (mode in `AGENTS.md`). |
| `scripts/check.sh` | The one check command every role runs. |

## Adding a workflow

1. Write the full checklist as `docs/agent-protocols/<name>.md`.
2. Add a row to the table above and a row to `AGENTS.md`.
3. When an agent should auto-start on a phrase, add `.agents/skills/<name>/SKILL.md` (thin).
4. Never paste the checklist into the skill. If the improvement is useful to every project, make it in the `agentic` kit first and copy it back (`scripts/diff-project.sh`).
