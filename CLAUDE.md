@AGENTS.md

# Agent pipeline (Claude Code)

This is the default way to implement a change. Full rules, roles table and the final report format: `docs/agent-protocols/agent-pipeline.md`; read it before you start. You are the orchestrator: subagents do not call each other, so every hand-off goes through you. Run each role as the subagent of the same name from `.claude/agents/` (or a general-purpose agent told to follow `.agents/skills/<role>/SKILL.md`), one after another, briefing it from the task text and never from your own reasoning.

First write these steps as a visible checklist (the task list), and tick each or mark it `skipped: <reason>`; the task is not finished while a step is neither:

0. Prepare (when the project works on task branches): the branch is the task's branch, the base is merged in, the backlog file exists (`docs/agent-protocols/backlog.md`).
1. `test-writer`: task text and target type / function names, never your planned fix. Then run `./Scripts/check.sh` yourself and confirm the new tests fail for the expected reason.
2. `developer`: task, the tests, the run command. Never changes a test; a disputed test goes back to `test-writer`.
3. `code-reviewer`: task and diff base. Real `bug` / `security` / `perf` / `rule` findings go back to `developer`; 4 rounds at most.
4. `docs-reviewer`: only if the change is user-visible or touches the files listed under "Docs that must match the code" in `AGENTS.md`; otherwise skip and say so.
5. `test-reviewer`: findings that catch a bug or an empty assertion go to `test-writer` (and to `developer` if code must change); 4 rounds at most.
6. One final report to the user (format in the protocol), with dropped findings listed and the backlog file linked.

Style-only changes (CSS, copy, layout with no behavior): skip steps 1 and 5, but `./Scripts/check.sh --build` must still pass. Artwork changes follow `docs/art-style.md` and are reviewed by `code-reviewer` against it.

Do not write or review code or tests in this session; you brief, triage, keep the checklist and the backlog, and report. Allowance: a trivial fix (typo, label, comment, obvious one-liner; never tests, never anything under "Never a small fix" in `AGENTS.md`) in files no agent is working on, named in the report. Rerun `./Scripts/check.sh` after every fix round. A follow-up inside what an agent was already given goes to that agent (`SendMessage`), not into your own edit. Two agents never edit the same file at once.

Write every question and assumption into the backlog **before** you ask the user; write the decision under it with the date when the user answers.

## Branch review

Never review a branch in the session that wrote it. Run `branch-reviewer` (base branch, PR number if any, the user's language, the task text if known; never the author's explanations) and relay its review as written. It is also the review gate before a PR (`create-pull-request.md`). It never touches the hosting service; commit, push, PR creation and review threads stay with you, on the user's explicit ask.
