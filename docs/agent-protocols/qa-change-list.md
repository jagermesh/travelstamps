# QA change list (optional)

Use when the user asks for a **QA-facing list of what changed** ("for QA", "what changed for QA", "QA notes"), and after creating or updating a PR in projects that keep a QA block in the PR text (`pr-description-format.md`).

## Scope (hard)

QA notes are always for the **whole PR**: every commit that would land on the base (`master...HEAD`), plus staged and unstaged work that belongs in it. Never limit them to the latest commit or the latest cleanup; a follow-up push still gets notes for the entire branch. Do not guess from memory: read the full delta and describe only what is in it.

## Output

- **What changed:** short bullets a tester can act on: where to click, what they will see now, what was fixed, what stays the same. Name screens, menu paths and labels as the user sees them, not files or functions.
- **Extra checks / edge cases:** roles and permissions, empty and large data, other languages, devices, the neighbors most likely to regress.
- Add a second language block only if the project's `AGENTS.md` says so; both blocks carry the same content.
- **Standalone request** (no PR): reply with **only** the QA section(s), Markdown, copy-paste ready, not wrapped in a code fence. **After creating or updating a PR:** the QA notes are part of the full PR text; reply with that full text.
- If the user asks for a file, write a `.md` file in the working tree and leave it unstaged; never put QA notes under the user docs.
