---
name: pr-review-threads
description: >-
  Checks open review threads on the current branch's PR, from Copilot or anyone else. Use when the user asks to check the PR for problems, look at Copilot issues on the PR, or close review threads. Replies on every thread before resolving; never commits or pushes unless the same message asks.
---

# pr-review-threads

Read and follow `docs/agent-protocols/pr-review-threads.md` end to end. It is the source of truth; this skill only starts it. Git rules in `AGENTS.md` apply: no commit, push or branch deletion without an explicit ask in the same message.
