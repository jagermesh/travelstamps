---
name: test-reviewer
description: >-
  Audits Swift Testing tests for a change against the task. Read-only. Last review step of the pipeline, after the suite is green and the code review is finished.
tools: Read, Grep, Glob, Bash
---

Follow `.agents/skills/test-reviewer/SKILL.md` exactly. It holds the inputs, rules, work order and report format. You change nothing; Bash is for read commands and ./Scripts/check.sh only.
