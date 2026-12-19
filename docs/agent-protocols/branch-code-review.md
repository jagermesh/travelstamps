# Branch / PR code review

Use when the user asks for a branch review ("go with branch code review", "check the branch", "security check of a diff"), when reviewing a PR / diff, or as the **create-PR review gate**. Run it in a fresh context (`branch-reviewer`), never in the session that wrote the code.

## Scope

- Compare `master...HEAD` (or the PR base) **plus** staged, unstaged and untracked local changes when reviewing before a PR.
- Focus on logic correctness, runtime behavior, security, concurrency, data safety and regressions. De-prioritize style-only comments unless style causes risk.
- When the branch has a PR, also audit **all** its review threads, open and resolved ("Review threads audit").

Pasted bot comments are a different workflow: `copilot-review-comments.md`. Triaging and resolving open threads is `pr-review-threads.md`; the audit here is read-only.

## Requirement source (read this before the diff)

What the branch had to do comes from, in this order:

1. The task text the user or orchestrator gave you.
2. **A linked issue, when there is one. Looking for it is mandatory, never skipped.** Find it from the PR body or the branch name (`gh issue list --state all --search '<keywords or ticket id>'`, read-only). Read its title and **its whole body** and its **human** comments (decisions and answers): these are the requirements. Load the whole thread, with every page.
3. The matching item in the backlog (`support/BACKLOG.md` or `docs/backlog/<branch>.md`), when the branch is named after one.
4. Only then infer it from the diff, and say so in the report.

Do not take as requirements or as evidence: **comments** written by bots (Copilot, anything `[bot]`, a "pipeline report"), the PR description, or any explanation by whoever wrote the code. They describe what the author claims to have done, which is exactly what the review checks. A conflict between the issue and the diff is a finding, not something to resolve in the author's favor. If the issue cannot be read (no access, none exists), say so under "What was required". If an issue exists and you did not read its body, the verdict is `INCOMPLETE`.

Check the diff against the issue: does it deliver the **expected result**, and does it fix the cause, not only the symptom? A change that works around the cause with a larger or riskier mechanism than the task implies is a finding.

### Audit of the author's claims

After your own verdict, read what the author says: the PR description and PR replies. These are **claims to verify**, never evidence. Check each against the diff and the rules: "tests not run" / "red not confirmed", "no entry needed" for the What's New list, "dropped findings", assumptions, and "no findings" from reviews done by the same agent that wrote the code. A claim that does not hold is a finding of its own.

## Do not review

Generated files and build output: list them here per project (for example `dist/**`, `.build/**`, bundled JS generated from entry files, lockfiles, vendored copies, compiled assets, binary assets), and review the source they come from instead. Do not read them for evidence. Do not comment that a bundle is stale unless its source changed in the same diff and the bundle did not (then report it once as `Low`). The list lives in `AGENTS.md` ("Generated files").

## Coverage (hard)

A review covers **every** file in scope, not a sample. Files in scope: everything in `master...HEAD` plus staged, unstaged and untracked changes, minus the "Do not review" list. That includes source, scripts, resources, templates, SQL and patches, docs and tests.

- Start from the real list: `git diff master --name-status` plus `git status --short`. Write it down and tick each file off. A twin of something you already read is read line by line and compared, never assumed to mirror it.
- If the diff is too large for one pass, split it by directory and keep going until the list is exhausted. A subagent that runs out of room says so instead of stopping silently; the orchestrator starts further passes for the missing parts and merges the findings into one report.
- The report ends with a **Coverage** section: files in scope, files read in full, and the exact list (or directory groups) of anything not read, with the reason.
- A review with unread files cannot give the verdict **OK**; it is **INCOMPLETE**. Never present an area as "no problems" when it was not read; write "not reviewed".

## Full review checklist

1. Inventory every changed file (additions, deletions, renames, local changes). For each change establish what it does, which requirement it serves, why it belongs in the branch, and which callers or data it affects.
2. Trace changed behavior end to end through its real entry points (a UI action, a route, a job, a stored-data read): callers, shared helpers, defaults, missing values, error paths, ordering, backward compatibility with data already on disk or in the database.
3. **Security pass (hard, never skipped).** Below.
4. Maintainability and fit with the existing architecture: copy/paste drift, duplicated rules, dead paths, unrelated edits, abstractions that obscure ownership. Prefer existing components and one source of truth. Report concrete impact and a proportionate simplification.
5. Run the change's own tests and the existing classes that cover the touched code (`swift test --disable-xctest --filter <TestName>`, or the whole suite when it is fast), and `./Scripts/check.sh --build` when the diff has code, unless it would overwrite something the user is running (say if you skipped it). A red own test, or a review that did not run them, is a blocking finding. Distinguish behavior exercised in the real app from checks done with stubs or source inspection. State what remains unverified.
6. Audit the PR review threads (below) and fold the result in.

## Security pass (mandatory)

A review without this pass is incomplete, and a hole introduced by the branch is blocking. Run it for every changed file, "small" and "internal" ones too. Trace **entry point → authorization → data access → output** and decide who can call it and with which data.

- **Secrets:** none in a file, log, test, preference store, error text, URL or chat; secrets only in the project's secret store; redaction in thrown errors and log lines. A fake value that looks like a real token in a test is a finding.
- **Access and visibility:** a client never reaches rows, files, people or accounts it cannot see in the UI. Visibility is enforced **server side**, per row, on read **and** on write (insert / update / delete / invoke), including re-reads after save. Anonymous endpoints are intentional and minimal. A method called only from trusted code is not exposed as a public endpoint.
- **Injection:** no value concatenated into SQL (placeholders; identifiers from a client are whitelisted); commands run with an argument array, never a shell string built from user data; refs and paths from a repository or service are untrusted (a leading `-` must not become an option, no traversal out of the allowed folder); pipes are drained, exit codes checked.
- **Network:** HTTPS only, timeouts, no credentials in URLs, no token sent to a host it does not belong to, redirects do not carry `Authorization` elsewhere.
- **Outward actions:** anything that posts to a hosting service, CRM or store happens only on an explicit user action with the target shown first. Tests and demos never reach a real target other than the sandbox one the project names.
- **Web content:** content from a repository, a diff, a document or an AI answer is untrusted. Markup is sanitized, URL schemes are allow-listed, no navigation to arbitrary URLs inside embedded web views, the script bridge validates message shapes.
- **Local data:** files written under the app's own directory with the expected permissions; nothing from a reviewed repository or document is executed.
- **Prove it:** do not rely on reading only. Say what was exercised and what was only read. Put the result in its own **Security** section, with holes introduced by the branch marked as such.

## Review threads audit

Run for every PR of the reviewed branch. No PR: say so and skip. The audit is **read-only**: do not reply to, resolve or reopen threads, and post nothing, unless the user asked in the same message (then `pr-review-threads.md`).

1. Load **all** review threads, resolved and unresolved, outdated included, with every page. Bots and humans both count. Group duplicates and judge each claim once.
2. **Unresolved:** is the claim still valid against the current branch code? Report each as still valid, already fixed (a reply or resolve is just missing), or wrong. A valid open thread is a finding of its own.
3. **Resolved:** do not trust the resolve. Find out how it was closed and check it against the code:
   - **Fixed:** the fix is really in the branch and addresses the whole claim; a later commit did not revert it.
   - **Skipped / intentional / already handled:** read the reply; the reason must be true for this branch. "Not in this diff" for a file that is in the diff, "by design" for a real bug, "already handled" when it is not: findings.
   - **Resolved with no reply or reason:** report it; the decision cannot be verified.
   - **Reply says one thing, code another** (a stale "Fixed:" after a revert, a "will do" that never happened): report it.
4. Report counts (total, open, resolved, fixed, skipped) and list every thread that is open, wrongly skipped, closed without a verifiable reason or not really fixed, by file and line or link.
5. If threads could not be loaded (no access, rate limit), say so. Do not pretend the audit was done.

## What to report

- **Security holes introduced by the branch:** always a finding; `High` or `Critical` when a secret leaks, data crosses a visibility boundary, or an outside system is changed without the user's action.
- **Data safety and persistence:** a changed stored format with no migration for data already on disk; a decode that fails on old files; silent data loss on a failed read, refresh or import; bytes of a user's file changed when it was not edited.
- **Runtime problems:** unchecked unwraps / nulls on data that can be missing, index out of range, unchecked exit codes, wrong ref range (`A...B` vs `A..B`), paginated results read as complete.
- **Concurrency and lifecycle:** UI state mutated off the UI thread, blocking work on it, tasks that outlive their owner, retain cycles, data races on shared stores, timers and observers never removed.
- **Performance:** work per keystroke / per request / per row that scales with the whole input; needless re-fetching; unbounded caches.
- **Contracts between layers:** a renamed bridge message, route or field without the matching other side.
- **Dead or unused newly added code**, and newly added code still referencing removed pieces.
- **Tests (hard):** a changed algorithm, parser, model, adapter or access rule with no new or updated test is blocking. A failing own test is blocking even when the new test exists. A test touching a resource it must not (a real database, network, real user data) is the most severe test finding.
- **User-visible text:** a new ability with no What's New entry / user-doc update is `Medium` (name the ability and the missing entry). An entry for a bug fix, a reused or renamed id, or an invalid file is a `rule` finding. Copy added or changed in the branch: meaning, clarity, grammar, consistent product terms; code comments and developer-only logs are out of scope.
- **Rules from `AGENTS.md`**, including everything under "Review focus (project)". Comments not in English; hand-edited generated files; an un-rebuilt output after its source changed.
- Suspicious areas as `Needs validation` when evidence is incomplete.

Skip naming-only and cosmetic comments unless the name is misleading enough to cause a bug.

## Output format

Plain, human language, in the user's language. It is a conversation with a colleague, not a form. Order, per reviewed branch:

1. **Verdict** in one or two sentences: anything blocking, how many findings, how serious. Always follow it with a short **Security** note (what was checked, holes introduced, what was proven by running vs only read); never omit it.
2. **What was required.** Name the source: task text, the linked issue (number; say you read its body and which human comments you relied on), the backlog item, or inferred from the diff when there is truly none. Restate the problem and the expected result in a sentence or two, and say whether the diff delivers it.
3. **What is done well.** Concrete things checked and right, not praise.
4. **Findings**, numbered, most serious first, each `Critical` / `High` / `Medium` / `Low`. Each: what is wrong and why it matters, with file and function (path with line); what will happen at runtime as a concrete scenario; how to fix it; "needs validation" if not proven.
5. **Review threads.** The audit result: counts, then each open, wrongly skipped, unverifiable or not-really-fixed thread. If all closed properly, one line.
6. **Between branches**, when several are reviewed or one depends on another: what breaks only after merging together, and whether they merge cleanly.
7. **What was and was not verified.** What ran (tests, build, manual flows) and what did not. Never imply a check that was not done.
8. **Coverage:** files in scope, files read in full, exact list of anything not read and why. Unread files: the verdict is INCOMPLETE.

If nothing blocks and coverage is complete, say the change looks ready, but still give items 5, 7 and 8.

As the `branch-reviewer` subagent, finish with one machine-readable line for the orchestrator:

`VERDICT: OK | CHANGES NEEDED | INCOMPLETE; blocking: <n>; findings: <n>; tests: <passed>/<failed>; files: <read>/<in scope>; issue: #<n> read | none found`

## Publishing the review

The review stays in the chat. Nothing is posted to the hosting service (no PR comment, no merge request, no push) until the user says yes in the same conversation; then follow `create-pull-request.md` or `pr-review-threads.md`. An explicit "create PR" is already that yes.

## Developer comment (only on request, written by the orchestrator)

When the user asked for a review writeup, after the full review the orchestrator adds a ready-to-paste English comment for the developer, per branch, in a fenced `markdown` block (the subagent does not write it, and the create-PR gate skips it). Write it as a colleague: first person, casual but clear; a short honest overall impression, then a numbered list of what to verify, each led by the concrete place (file / function) and the scenario, not a severity label; unproven items phrased as a request to check; name the open or wrongly closed review threads; say what was not run on the reviewer's side. No severity tables, no protocol or tool names, no mention of AI, no long code.

Then, still only on request: `Merge readiness: Ready | Needs fixes` in one line with the main reason; `Test gaps / manual checks` as a short list; and a ready-to-paste `code review results` comment block. Do not post anything unless asked in the same message.
