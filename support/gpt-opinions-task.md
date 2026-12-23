# Task for GPT: finish the place opinions (gpt-6.2)

Repository: Roampass (`/Users/jagermesh/projects/iphone-apps/trailstamp`). Work only in `Scripts/opinions/`. Do not touch anything else. No git commands.

## Goal

Every place of the catalog must have a `gpt-6.2` opinion next to the `claude-sonnet` one. About 2,200 places are missing it (1,527 older places plus the places added on 2026-12-22). Their batches already exist as `Scripts/opinions/input/batch-NNNN.tsv`, but `Scripts/opinions/gpt-6.2/batch-NNNN.json` is missing for them.

## What to do

1. Start now with every batch that exists. The owner's Claude side is adding more batches (0093 and later) for audit phase 3; when the owner says so, repeat steps 2 to 6 once more for those new batches only.
2. List the input batches that have no answer yet: every `input/batch-NNNN.tsv` without `gpt-6.2/batch-NNNN.json` (same number).
3. For each such batch, take `Scripts/opinions/PROMPT.md` verbatim plus that one TSV and rate every row exactly as the prompt says: your own judgement of how famous and worth visiting the place is in the world, in its country and in its category. Do not use the number of Wikipedia language editions or population as a measure; judge by real fame. Do not edit the prompt and do not look at the Claude answers (the opinions must stay independent).
4. Save the answer as one pure JSON array in `Scripts/opinions/gpt-6.2/batch-NNNN.json` (same number, no code fences, no commentary). One object per row, with `id`, `f`, `rg`, `rgc`, `rc`, `rcc`, `conf` (and optional `n`).
5. Run `python3 Scripts/opinions/merge.py gpt-6.2`. Fix and re-run only the batches it reports as invalid.
6. Report how many places now have a GPT opinion and how many are still missing.

## Do not

- Change `PROMPT.md`, the input TSV files, the Claude files or the catalog.
- Run `./Scripts/check.sh`, the app build, or any git command.
- Add hints (popularity, featured flags, art) to the prompt.

After this the owner's Claude session recomputes the featured list and updates the test bands.
