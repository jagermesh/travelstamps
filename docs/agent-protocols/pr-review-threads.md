# PR review threads

Use when the user asks to check the PR for problems, look at Copilot (or other reviewer) issues on the PR, or close review threads ("check the PR", "look at the Copilot issues", "close the threads"). This is **not** a branch code review: do not run `branch-code-review.md` unless the user also asked to review the diff. Pasted comments with no PR to update stay in `copilot-review-comments.md`; do not resolve threads for a paste unless the user also asked.

## Git (hard)

Checking a PR does **not** allow a commit or a push. Do not `git add`, `commit`, `push`, amend, rebase or force-push as part of this protocol: not so that a `Fixed:` reply is true, not so that a bot's re-review sees the change, not as cleanup. A code fix stays in the working tree, unstaged, until the **same user message** explicitly asks to commit or push. Show the diff and stop for review. While a fix exists only in the working tree, do **not** reply `Fixed:` and do **not** resolve the thread: reply `Open — local fix, waiting for review:` and leave it open. Resolve it only after the change is on the branch in a commit the user asked for.

## Find the threads

1. Use the current branch's open PR (`gh pr view`). No PR: say so and stop.
2. Load **unresolved** review threads, including later pages. Bots and humans both count; an outdated thread is in scope while unresolved.
3. Group duplicates (the same claim on the same code); triage the claim once.

## Triage

For each claim follow `copilot-review-comments.md`: what it says is broken, why, and what the branch actually does. Then:

- **Fix** only an adequate finding, in the working tree only. The thread stays open until the edit is in a commit the user asked for.
- **Skip** when the comment is wrong, already fixed, describes a behavior the branch removed on purpose, or its file is not in this branch's diff against the base. Do not change code to match it; do not edit an untouched file.
- **Ask** when the intent is unclear. Leave the thread open.
- **Skip and track** only when the user says so ("skip this and create an issue"): `skipped-pr-items.md`. The thread gets a `Skipped:` reply that names the issue, then it is resolved.

If the comment's only mismatch is an older PR description, leave the code and update the PR description and test plan to match the current behavior.

## Comment on every thread (hard)

**Never** resolve a thread silently. Every triaged thread (fixed, skipped or asking) gets a reply on that thread **before** resolve (an Ask stays open but still gets a reply). Why: bots re-scan the PR; a silent resolve often brings the same finding back; the reply is the durable record of the decision.

Post with GraphQL (REST `POST …/pulls/comments/{id}/replies` is unreliable): `addPullRequestReviewThreadReply` (`pullRequestReviewThreadId` `PRRT_…`, `body`); to edit our earlier reply `updatePullRequestReviewComment` (`PRRC_…`); then `resolveReviewThread` (Fix / Skip only). At most 8 threads per mutation; a larger one fails with `Resource limits for this query exceeded` after the first ones succeed.

Lead with the decision, then one short reason tied to this branch:

| Decision | Lead with | Include |
| --- | --- | --- |
| Fix, still uncommitted | `Open — local fix, waiting for review:` | what changed in the working tree; thread stays open |
| Fix, already in a commit the user asked for | `Fixed:` | what changed (file / behavior), enough for a re-review to see the claim addressed |
| Skip | `Skipped:` / `Intentional:` / `Already handled:` | why the claim is wrong or out of scope for this PR; if by design, say so and ask not to re-flag it |
| Ask | `Open — need a product decision:` | the concrete choice; the thread stays open until the user answers |

No long diffs and no internal protocol names in the reply. English.

### When the decision changes later

If the outcome changes (Fix reverted, Ask becomes Skip, Skip becomes Fix): **update** our existing reply so it matches the final decision (no stale "Fixed" or "will do X"); add a new reply only when an update is impossible or a second distinct decision needs a timestamp; re-resolve or reopen to match. A silent resolve after a decision flip is not allowed.

## Tests (hard)

Before finishing, run the tests of the changed code on the current branch (`swift test --disable-xctest --filter <TestName>` or `./Scripts/check.sh`); they must be green. If one fails, fix it or stop and report the error. Missing coverage for a behavior change in the PR is a problem to report even when no thread mentions it (`testing.md`).

## Close threads

After the edits (or the decision not to edit), and **after** the replies: resolve every triaged thread that was skipped and every fix already in a commit the user asked for, outdated duplicates included. Leave open every fix that exists only in the working tree and every thread you ask the user about.

## Output

What you fixed in the working tree (and that it is not committed); what you skipped and why; what you are asking about; how many threads you commented on or closed, on which PR (note a reply updated after a decision change).
