---
name: create-pull-request
description: >-
  Opens or updates a pull request for the current branch with gh. Use when the user asks to create, open or update a PR (create PR, update PR, gh pr create, gh pr edit). Always runs a full branch review first and the Proceed-or-ask gate; text per pr-description-format.
---

# create-pull-request

Read and follow `docs/agent-protocols/create-pull-request.md` end to end. It is the source of truth; this skill only starts it. Git rules in `AGENTS.md` apply: no commit, push or branch deletion without an explicit ask in the same message.
