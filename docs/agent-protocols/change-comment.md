# Comment on the user's changes

Use when the user asks for a comment that describes **their** changes, especially a cleanup or finish of another developer's work. Typical phrasing: "comment on my changes", "what I fixed after the developer", "why I redid this", "напиши комментарий о моих правках", "что я поправил". The reader is the developer who wrote the original change; the comment lets them see what was cleaned up after them and why.

## What to compare

1. The user's commits and working-tree edits on this branch.
2. The other developer's commits that those edits adjust.
3. Ignore unrelated commits already on the base branch.

## Output

A short comment in **English** the user can paste as a reply to that developer. List the concrete fixes, not a product description of the feature: for each, what was wrong in the developer's version and what the user put in its place. Include UI details when they are the point (icons, alignment, spacing, which control is shown in which case). Do not open with a summary of the feature and do not turn it into release notes. Do not present leftover debug assignments as intentional; call them out separately. Do not commit, push or edit the PR unless the user also asked for that in the same message.
