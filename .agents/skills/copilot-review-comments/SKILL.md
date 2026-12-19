---
name: copilot-review-comments
description: >-
  Triages pasted GitHub Copilot (or similar bot) review comments. Use when the user pastes bot findings and asks to check, verify or fix them. Analyze each comment against the full branch delta; the list is not a checklist.
---

# copilot-review-comments

Read and follow `docs/agent-protocols/copilot-review-comments.md` end to end. It is the source of truth; this skill only starts it. Git rules in `AGENTS.md` apply: no commit, push or branch deletion without an explicit ask in the same message.
