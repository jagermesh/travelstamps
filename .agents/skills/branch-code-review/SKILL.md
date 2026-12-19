---
name: branch-code-review
description: >-
  Reviews the current branch, PR diff or local changes. Use when the user asks for a branch review, PR review, code review, or to check a diff before push. Pasted bot comments use copilot-review-comments. Run it as the branch-reviewer subagent in a fresh context, never in the session that wrote the code.
---

# branch-code-review

Read and follow `docs/agent-protocols/branch-code-review.md` end to end. It is the source of truth; this skill only starts it. Git rules in `AGENTS.md` apply: no commit, push or branch deletion without an explicit ask in the same message.
