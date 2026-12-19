# PR description format

The single source of truth for the text an agent publishes about a change. **One text, written once, used everywhere, identical in each place:** the PR body, the comment mirrored on the source issue (when used), and the reply in the chat after creating or updating the PR. Never write a shorter or different variant for the chat. `create-pull-request.md` says when and how to publish it; this file says **what it looks like**.

## Structure (hard)

Exactly these parts, in this order, headings verbatim. Optional parts are kept or dropped for the whole project in `AGENTS.md`, never per PR.

```markdown
<source issue URL; plain link, no closing keyword; omit the line when no issue is found>

## Summary
- Problem or goal: ... (who is affected)
- Now: ... (what users see and can do)
- Unchanged: ...
- Documentation: ...          <!-- optional part -->

## What's New                 <!-- optional part: projects with a What's New list or release notes -->
The new entry (id and title), or "No entry: no new user-visible ability."

## QA notes (English)         <!-- optional part: projects with a QA team; see qa-change-list.md -->
### What changed
### Extra checks / edge cases

## Test plan
- [ ] Open <screen>, do <workflow>; verify <expected behavior>.

## Technical details
- Code: ...
- Data / integrations / persistence: ...
- Tests: ...
- Risks and gaps: ...
```

## Rules per part

- **Source issue:** the plain URL of the issue the branch implements; no `Closes` / `Fixes` keyword.
- **Summary:** the whole change in plain language for someone who does not read code; derive it from the diff, the commit messages and the linked issue or backlog item. **Problem or goal:** what was wrong or wanted and who is affected. **Now:** what users see and can do, with a concrete example. **Unchanged:** what is deliberately not affected, when that is not obvious. **Documentation:** the user docs written or updated, or "none needed". No file, type or function names here.
- **What's New:** name the entry added (id and title) or say none was needed. A bug fix has none.
- **QA notes:** per `qa-change-list.md`: bullets a tester can act on, written for the whole PR; "Extra checks" lists edge cases and what to watch for in regression.
- **Test plan:** a short checklist of behavior to verify **by hand in the running product**: manual scenarios, expected outcomes and edge cases (empty data, offline, no account, a detached HEAD, a first launch). Not a transcript of developer sanity checks; do not list routine commands (`test`, `build`, `git diff --check`). If automated tests matter, describe the behavior covered, not the shell command.
- **Technical details:** for the PR reviewer; everything technical the Summary leaves out. Types and files that carry the change and why this approach; changes to stored formats, outside-service calls, secrets, permissions or SQL, called out explicitly even when there are none ("none"); regenerated outputs and which source changed; new settings; rollout risks; tests added and what they cover; decisions worth a second opinion; known gaps (what was not verified, for example "not tried against the real service").

## Writing and using it

- Write the final text **once**, to a temporary file outside the repo, before `gh pr create`. Use that file for `gh pr create` / `gh pr edit` and as the text of the chat reply. Do not retype it.
- **Reply in the chat:** first the link (`PR: <url>`, anything that blocked or was not verified), then the text **exactly as published**, as plain Markdown, not in a code fence, so it can be copied as is.
- When the PR is updated, rewrite the whole text for the whole PR, not a changelog of the latest push.
- Language: the PR text is English unless the project says otherwise; a translated QA block, if the project uses one, follows the same structure.
