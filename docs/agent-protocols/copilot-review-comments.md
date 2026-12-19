# Copilot / review-bot findings

Use when the user pastes GitHub Copilot (or similar bot) review comments and asks to check, verify or fix them. Open threads on the PR itself (fetch, fix, close) are `pr-review-threads.md`. This is **not** a branch code review and **not** the create-PR gate; do not run `branch-code-review.md` unless the user also asked for it.

## Do not

- `git add` / `commit` / `push` / amend / rebase. A Fix is a working-tree edit; the user reviews it before any commit. "Check" or "fix it" is not permission to commit.
- Treat the pasted list as a checklist to implement in order, or severity labels (`High` / `Medium`) as permission to edit.
- Invent a helper, an extra API or a persisted-format change to satisfy a comment that misunderstood the design.
- "Fix" a false finding and then walk it back.

## For each comment (before any edit)

1. **What** it claims is broken: the actual runtime path, not the file:line snippet.
2. **Why** the bot thinks so: which invariant, ownership rule or caller it assumes.
3. **What the branch actually does:** the **full** delta, not the one hunk. New types, defaults, other callers and comments in the same branch often already answer it.

Then decide:

- **Fix** only if the finding is adequate given **all** changes in this branch and the existing architecture.
- **Skip** if the bot misunderstood the design, described code that was already changed, invented something the branch deliberately lacks, or the fix would make the code lie to match the comment.
- **Skip** a comment whose file is not in this branch's diff against the base (do not edit that file), and a comment about a generated file (look at its source instead).
- **Ask** if the intent is unclear.
- **Skip and track** only when the user says so: `skipped-pr-items.md`.

The PR description and test plan are not a spec that overrides the code. If a comment says the description requires a control and the branch later uses another on purpose, keep the code and update the description and test plan, but only when this workflow is already updating that PR; a paste with no PR stays a skip.

## Tests

After a fix that changes behavior, add or update the test first (`testing.md`) and run the related tests (`swift test --disable-xctest --filter <TestName>`).

## Output

What you fixed (only the adequate findings); what you skipped, and why; what you are asking about.
