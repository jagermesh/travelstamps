# Whole-project audit (existing code)

Use when the user asks to audit a project or an area ("find what is wrong", "what is untested", "check security / performance / data safety"), or before a release of code that never had a review. This is not a branch review (`branch-code-review.md`) and not the per-task pipeline; it reuses the same roles on code that already exists.

## Flow

1. **Split into areas** that a reviewer can read in full: for example the app shell, the editor / UI layer, the pure logic, build and release scripts, the update and network code (a security area of its own), the persistence layer. One line per area with its files. Record the split in the backlog (`Audit <date>` section, `backlog.md`).
2. **Review in parallel (read-only).** One `code-reviewer` per area, each reporting `bug` / `security` / `perf` / `rule` / `nit`, with `file:line`, a concrete scenario, "needs validation" when unproven, and the **tests that are missing** for each finding. Parallel is allowed here only because reviewers change nothing; each lists the files it read and did not read. One `test-reviewer` for the existing suite: what is covered, what has only a happy-path test, which behaviors have none, a prioritized coverage-gap list.
3. **Triage** (pipeline rule 3). Write every real finding into the backlog as an item with an ID, grouped by kind (data loss, security, wrong behavior, performance, cleanup). Questions only the owner can answer go to **Open questions for the owner**, with the options; do not decide them.
4. **Fix rounds, area by area.** For each real finding: `test-writer` first (red, confirmed by you), then `developer`, then `code-reviewer` on the touched paths. One developer per big shared file at a time. 4 rounds per pair.
5. **Gaps with no finding** (just missing coverage) go to `test-writer` for **characterization tests**: they assert what the code **must** do per its own documentation (README, guide, comments, names), not what it does now. A characterization test that fails on current code is a finding: report it with the evidence and send it to step 3; never loosen the assertion.
6. **Final report** as in `agent-pipeline.md`, plus: areas and who read what, the finding counts per class, what the audit did **not** cover, and the check result. Items that need a real device, a live service or the owner's eyes are `TO check` sub-items.

## Rules

- Prefer a measured number to a guess for `perf` (a small script or the test harness timing, on a realistic input); label guesses "needs validation".
- An audit finding that changes stored data or its format is an owner decision (`AGENTS.md`, stop and ask), not a fix round.
- The audit's output is the backlog section and the report; do not leave a free-standing "review.md".
