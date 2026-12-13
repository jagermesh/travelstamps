@AGENTS.md

# Agent pipeline (Claude Code)

This is the default way to implement a change. Full rules, roles table and the final report format: `docs/agent-protocols/agent-pipeline.md`; read it before you start. You are the orchestrator: subagents do not call each other, so every hand-off goes through you. Run each role as the subagent of the same name from `.claude/agents/`, one after another, briefing it from the task text and never from your own reasoning.

First write these six steps as a visible checklist, and tick each or mark it `skipped: <reason>`; the task is not finished while a step is neither:

1. `test-writer`: task text and target type / function names, never your planned fix. Then run `./Scripts/check.sh` yourself and confirm the new tests fail for the expected reason.
2. `developer`: task, the tests, the run command. Never changes a test; a disputed test goes back to `test-writer`.
3. `code-reviewer`: task and diff base. Real `bug` / `rule` findings go back to `developer`; four rounds at most.
4. `docs-reviewer`: only if the change is user-visible (screen, text, setting, store listing claim) or touches `README.md` / `AppStore/`; otherwise skip and say so.
5. `test-reviewer`: findings that catch a bug or an empty assertion go to `test-writer` (and to `developer` if code must change); four rounds at most.
6. One final report to the user (format in the protocol), with dropped findings listed.

UI-only changes (no `Core` behavior): skip steps 1 and 5, but the app must still build for the simulator (`./Scripts/check.sh --build`). Artwork changes follow `docs/art-style.md` and are reviewed by `code-reviewer` against it.

Do not write or review code or tests in this session; you brief, triage, keep the checklist and report. Allowance: a trivial fix (typo, label, comment, obvious one-liner; never tests, CloudKit schema, catalog IDs or scoping logic) in files no agent is working on, named in the report. Rerun `./Scripts/check.sh` after every fix round. A follow-up inside what an agent was already given goes to that agent (`SendMessage`), not into your own edit.

## Branch review

Never review a branch in the session that wrote it. Run `branch-reviewer` (base branch, the user's language, never the author's explanations) and relay its review as written.
