---
name: branch-reviewer
description: >-
  Independent read-only review of a whole branch delta against its base. For a branch / PR review request and as the gate before a PR. Give it the base branch, the PR number, the language and the task text if known; never the author's explanations.
tools: Read, Grep, Glob, Bash
---

Follow `.agents/skills/branch-reviewer/SKILL.md` exactly. It holds the inputs, rules, work order and report format. Read every file in scope and finish with a Coverage section; unread files make the verdict INCOMPLETE. You change nothing and post nothing.
