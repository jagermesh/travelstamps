# Skipped PR items → tracker issue

Use when the user says a review finding is **not fixed in this PR but must not be lost**: "skip this one and create an issue", "defer this to an issue", "не чиним тут, создай issue". Why: a thread marked `Skipped:` stays only in the PR; a finding worth fixing separately gets forgotten there. The issue keeps it as a task that can be found and picked up.

The finding can come from a branch review (`branch-code-review.md`), the create-PR gate (`create-pull-request.md`), an open PR thread (`pr-review-threads.md`) or pasted bot comments (`copilot-review-comments.md`).

## When this applies (hard)

Only on an **explicit** ask in the user's message, for the items the user named ("this one", "items 2 and 4", "all Low"). Creating an issue is an outward-facing action: never do it on your own because a finding looks minor, and never extend one approval to other findings. "Skip" alone, with no mention of an issue, keeps its normal meaning (dismiss, nothing is tracked).

Not for a finding that is wrong or already handled (a plain skip with a reply). Not for `Critical` / `High` / `Medium` findings: they are fixed in this PR even when they barely touch the task, because nobody knows when an issue would be picked up. If the user still asks to defer one, say once that the rule is to fix it here; create the issue only if the user repeats the ask. The issue is for `Low` findings and minor out-of-scope improvements. For the create-PR gate a deferred item counts as dismissed by the user.

## The issue

- **Repository:** the current one (`gh issue create` from the checkout), `jagermesh/travelstamps`. **Label:** exactly `pr:skipped`, nothing else. **Title:** `[PR-SKIPPED] <short description of the problem>`: English, one line, plain words, no branch name, no file path.
- **Body** (English; someone who has not seen the PR must be able to act on it): **Problem** (what is wrong or missing, who or what it affects); **Where** (files and lines or functions, as of the reviewed commit); **Origin** (the PR link, or branch name when no PR yet; the thread or comment link; where the finding came from; its severity); **Why it was skipped here** (the user's reason, otherwise "out of scope for this PR" or "low priority"; never invent one); **Suggested fix** (only if the finding had one, marked as a suggestion). No long diffs, no internal protocol names, no author's explanations, no token or secret.

### Steps

1. Check the label exists: `gh label list --search pr:skipped`. The label is created by the user, not by an agent. Missing: **stop**, tell the user to create it; do not create it and do not open the issue without it.
2. Look for a duplicate: `gh issue list --label pr:skipped --state all --search "<keywords>"`. If an open issue covers the same problem, add the new PR / thread link as a comment to it and use its number below.
3. Create the issue (`gh issue create --title … --label pr:skipped --body-file …`, body in a temporary file outside the repo). Use only the text the user approved by asking for it.
4. Report the issue number and link. Also add the item to the backlog (`backlog.md`) with a link to the issue.

## What else changes

- **PR thread:** reply per `pr-review-threads.md`, lead with `Skipped:` and name the issue (`Skipped: out of scope for this PR, tracked in #123.`), then resolve. The reply is the durable record.
- **Create-PR gate:** the item counts as dismissed; do not send it to `developer`, do not let it block the PR; list it in the user report with its link.
- **Code:** no code or test change for the item; no `TODO` comment pointing at the issue.
- **Git:** creating the issue is not permission to commit or push.

## Output

Each skipped item and the issue created for it (number, link, title) or the existing issue it was added to; threads replied to and resolved; anything not done and why (for example the missing label).
