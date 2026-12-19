# Create pull request

Use when the user asks to create, open or update a PR / merge request ("create PR", "update PR", `gh pr create`, `gh pr edit`). Repository: `jagermesh/travelstamps`, base `master`. (GitLab: the same steps with `glab mr`; the review stays in chat until the user says yes, see `branch-code-review.md`.)

## Hard gate

Do **not** push or run `gh pr create` until a full review of the branch delta is done, every review finding has been shown to the user, and the change's own tests (the new or changed classes plus the existing ones covering the touched code) have run green on the code that would land. "Resolved" means: already fixed in the branch, fixed in the working tree for the user to inspect, or explicitly dismissed by the user (a finding dismissed with "skip and create an issue" is tracked per `skipped-pr-items.md`). Do not skip this because the user also said "create the PR".

### Proceed or ask

A request to create the PR authorizes committing and pushing **when nothing blocks**. Each of these is a blocker, and so is any doubt:

- the branch review has an open real `Critical` / `High` / `Medium` finding, its verdict is `INCOMPLETE`, or the re-review after gate fixes is not clean;
- one of the change's own tests is red or could not run;
- a new user-visible ability has no What's New entry / user-doc update where the project requires one;
- you cannot tell which uncommitted files belong in the PR;
- a gate fix does more than the finding asked for (a behavior change, a wider change), or a finding marked "needs validation" matters and is unchecked;
- the diff contains something that looks like a secret, or a generated file whose source did not change (`dist/`, build output, rebuilt bundles);
- the branch state is odd: conflicts with the base, an upstream that is not this branch, or a push that would need force.

If nothing blocks: commit only the changes that belong in the PR (the task and the gate fixes), adding **explicit paths**, never `git add -A` or `git add .`, with the repository's message style and, only if your tool's own instructions require attribution lines, those lines (none otherwise); then push and create the PR. Never amend, rebase, squash, force-push or merge. If something blocks, or you doubt: stop, say exactly what blocks and what you changed, and ask. Do not commit or push until the user answers.

### Review

Do not run the review in the session that wrote the code. The orchestrator hands it to `branch-reviewer` (`agent-pipeline.md`, "Branch review and PR gate"), which follows `branch-code-review.md` end to end. Where the tool has no subagents, run the same protocol in a separate, fresh session. Review everything that would land on the base: `master...HEAD` **plus** staged and unstaged local changes.

The orchestrator reads the **Coverage** section before accepting the review: `INCOMPLETE`, or any file in scope not read, means more passes (by directory) until every file has been read; findings of all passes are reported together.

Skip the ready-to-paste review-comment blocks unless the user asked for a writeup. Report findings to the user (severity, file, why, impact, fix). None: say the branch looks ready and continue. Findings: send real `Critical` / `High` / `Medium` defects back to `developer` for a local fix, or wait until the user dismisses them; `Low` is listed to the user and does not block unless the user asks. After gate fixes, re-review the touched paths; repeat until no `Critical` / `High` / `Medium` item is left or the user says the rest is OK. Whether you may then commit and push follows "Proceed or ask".

### Tests (hard)

Changed algorithm, parser, model, adapter or access rule needs a test that covers it (`testing.md`); view-only changes do not. Run the change's own tests (`swift test --disable-xctest --filter <TestName>`, or `./Scripts/check.sh` when the suite is fast) on the branch tip plus any uncommitted code that belongs in the PR, and read the result. Green: say so (the count is enough) and continue. Red, or could not run: stop; do not open or update the PR; fix the failure or report the exact error and wait. A dismissed review comment does not excuse a red test.

### User-visible text

If the branch adds a new user-visible ability, the project's list of such entries (What's New file, user docs, store text) must have it (`AGENTS.md`). Missing: the developer adds it before the PR. Bug fixes need none. Mention the entry (or "no entry") in the PR text.

## Constraints

- Use **`gh`** (or `glab`) for hosting operations. Do **not** run `git config` for identity, credentials or aliases. **Do** set the branch upstream when needed (`git branch -u origin/<branch>`).
- Do **not** create commits while preparing a PR except as "Proceed or ask" allows. Do **not** push or merge unless the user asked to create the PR. Never merge, amend or force-push.
- Never put a token or key in a PR body, a commit message or a command line.

## 1. Inspect branch state (run in parallel)

`git status`; `git diff` (staged and unstaged); whether the branch tracks a remote and is up to date (`git status -sb`); `git log` of the branch; and the diff against the base (`git diff master...HEAD`). Analyze **all commits** that will be in the PR, not only the latest. Nothing to merge (no commits vs base, no unpushed delta): stop and tell the user instead of opening an empty PR.

## 2. Draft the title and body

**Title:** short, imperative, plain words, about 70 characters or less (`Add inline diff highlighting`); if the user gave one, keep it. **Body:** follow `pr-description-format.md`, the single source of the structure and of the rules for each part. Write the final text **once**, to a temporary file outside the repo, **before** `gh pr create`; the same text goes into the PR, the tracker mirror (when used) and the chat reply.

## 3. Push, then create the PR (sequential)

```bash
git push -u origin HEAD
git rev-parse --abbrev-ref '@{u}' >/dev/null 2>&1 || git branch --set-upstream-to="origin/$(git branch --show-current)"
gh pr create --base master --title "<title>" --body-file "$BODY_FILE"
```

Adjust `--base` if the user named another target. To update: `gh pr edit --body-file`, rewriting the text for the whole PR.

### 3b. Mirror to the source issue (only when the project uses it)

If the PR has a source issue, post the same text as a comment on it (`gh issue comment <n> --body-file "$BODY_FILE"`); on an update, edit or add a comment so the latest text matches. Never close the issue and never use a closing keyword in the text.

## 4. Reply to the user

Follow "Writing and using it" in `pr-description-format.md`: the PR URL first (plus anything that blocked or was not verified), then the text exactly as published, as plain Markdown. Required for a new PR and for an update. The text covers the **whole PR** (every commit on the branch that is not on the base), not the latest push; read `master...HEAD` plus staged and unstaged work that belongs in the PR; do not write it from memory.
