# Evaluation pairs for the rating experiment 2 (owner and artist write the truth)

File: `Scripts/rating/pairs_v2.json`, a JSON list. Each item:

| field | meaning |
| --- | --- |
| `a` | place id (`wd:Q...`) that should be ranked **higher** in `globalRating` |
| `b` | place id that should be ranked **lower** |
| `kind` | `within` (same category, e.g. two airports) or `cross` (different categories, e.g. Eiffel Tower vs Heathrow) |
| `split` | `tune` (may be used to adjust weights) or `holdout` (never used for fitting; only read for the final score) |
| `source` | who wrote it: `owner`, `artist`, `agent-draft` (draft by the agent, to be corrected) |
| `note` | one line why |

Target: 150 to 200 pairs, mostly `cross`. Keep a real `holdout` share (suggested 40%), and never move a pair from `holdout` to `tune`
after seeing scores. The 40 pairs currently in the file are **agent drafts** (all `cross`, all `tune`); correct, delete or replace them.
Ties count as a fail. `kind` is checked against the catalog types and a mismatch is reported as a warning.

Score: `python3 Scripts/rating/score_pairs.py --catalog <catalog.json>` prints pass rate for within/cross x tune/holdout.
The scorer has no fitting code; `tune_pairs()` is the only function a fitting step may call and it never returns `holdout` pairs.
The old 40 pairs (`pairs.json`) stay as a reference check only.
