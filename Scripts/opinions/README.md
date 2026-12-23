# Blind expert opinions on the default (app `rps_featured`) set

Goal: ask language models, with no access to our data, which places a well-travelled person would consider worth a passport stamp. The answers are one more criterion next to our own data and can be compared between models. Every model gets exactly the same files. The opinions are our own editorial data; nothing is sent from the app.

Everything here uses only the Python 3 standard library.

## File layout

```
Scripts/opinions/
  snapshot.py  merge.py  compare.py  PROMPT.md  README.md
  input/MANIFEST.json            catalog sha256, place count, batch list with ids
  input/batch-0001.tsv ...       id, name, country, region, kind, subtype, category (nothing else)
  <model>/batch-NNNN.json        one model's answers, one file per batch
  <model>.json                   merged, validated answers (merge.py)
  compare-report.md, compare.json
```

## Workflow

1. Snapshot (about 5 seconds): `python3 Scripts/opinions/snapshot.py`. It reads `Roampass/Resources/catalog.json` read-only and writes about 70 batches (the `category` column is derived deterministically from the subtype and, for generic subtypes, the catalog tags; the mapping is in `snapshot.py` and `PROMPT.md`; UNESCO and regional cities are layers, never a category) of at most 350 rows, grouped by country (a country larger than a batch is split by subtype; places with several countries go to the first country). It refuses to overwrite an existing snapshot unless you pass `--force`.
2. Give a model `PROMPT.md` verbatim plus one `input/batch-NNNN.tsv`. It returns one JSON array. Save it as `Scripts/opinions/<model>/batch-NNNN.json` (same number). One batch takes a model roughly 2 to 6 minutes; 70 batches run in parallel (say 8 at a time) take about 30 to 60 minutes in total.
3. Validate and merge (about 1 second): `python3 Scripts/opinions/merge.py <model>`. It checks that all of `f`, `rg`, `rgc`, `rc`, `rcc`, `conf` are present (`f` in {0,1}, `conf` in {1,2,3}, the four ratings numbers 0-10 with decimals allowed, rounded to one digit), `n` up to 80 characters, no unknown keys, ids exactly equal to the input batch in the same order, no duplicates. It lists invalid and missing batches by name; redo only those and run merge again. It writes `Scripts/opinions/<model>.json` (deterministic, no timestamps); the exit code is 1 while anything is missing, but valid batches are still merged (use `--strict` to write nothing unless complete).
4. Compare (a few seconds): `python3 Scripts/opinions/compare.py claude-sonnet other-model` (merged file names, with or without `.json`; a single model works too). It writes `compare-report.md` and `compare.json`: distributions of f, the four ratings and conf; agreement between models (f percent agreement and Cohen kappa; Spearman and mean absolute difference for each of rg, rgc, rc, rcc); agreement of each model with the app's featured flag (`rps_featured` of `roampass.sqlite`) (confusion matrix, named-art overrides) and Spearman of rg, rgc, rc against the v2 globalRating, categoryRating, countryRating from `Scripts/ratings/v2/ratings.json` when present (rcc has no v2 counterpart); the 60 most disputed places (f disagreement plus rg differences); agreement by subtype and for the top 15 countries; and the places every model marked conf=1 ("unknown to models").

## Running the same batches with another vendor's model

Use the same `input/` folder and `PROMPT.md` and a different `<model>` folder name. Do not edit the prompt, or the models stop being comparable. A simple loop idea with any CLI or API client of your own:

```
for f in Scripts/opinions/input/batch-*.tsv; do
  n=$(basename "$f" .tsv)
  cat Scripts/opinions/PROMPT.md "$f" | your-model-cli > "Scripts/opinions/gpt-x/$n.json"
done
python3 Scripts/opinions/merge.py gpt-x
```

If a reply contains code fences or commentary, strip them before saving; merge.py accepts only a pure JSON array. Re-run only the batches merge.py reports.

## New places later

Write the new ids (one per line) to a file and run `python3 Scripts/opinions/snapshot.py --only-ids new-ids.txt`. It appends addendum batches with the next numbers and updates `MANIFEST.json`. Then run only the new batches for every model and merge again. (If the catalog changed meanwhile, the manifest records the newer sha; per-batch shas are kept in the manifest.)

## Privacy

The batches contain only public catalog data (place names, countries, categories). No personal data, no user data, no our-own ratings or flags are in them. The only thing sent to a model vendor is that public list.

## Blindness

Batches deliberately omit popularity, ratings, the featured flag, art flags, interests and descriptions, so the opinion is independent. Do not add such hints to the prompt.

## ai_featured preview (analysis only)

`python3 Scripts/opinions/ai_featured.py` (about 1 second) combines the merged model files `claude-sonnet.json` and `gpt-6.2.json` into one score and compares several presets. It reads the catalog and `Scripts/overrides.json` read-only and writes `ai_featured-report.md` and `ai_featured-preview.json` (id to ai_rating, ai_confidence, ai_featured, optional ai_review; the preset named under `recommended`). Nothing else is changed.

All tuning lives in `ai_featured.config.json` (`defaults` plus named `presets`, deep-merged): rating weights (rg, rgc, rc, rcc), the weight of the model's `f`, confidence weights (conf 3, 2, 1), the sentinel rule (`mode` `exclude` treats the GPT rg 1.0 / rgc 1.5 pair as conf 0, `keep` treats it as a real value), the unknown rule (`unknown`: a model with conf 1 or the GPT sentinel gets weight 0 when the other model knows the place, so the confident model decides alone), calibration (`calibration.mode`: `none`, `percentile` per model, or `offset` per category so both models share the same mean on commonly known places), the needs-review rule, and the selection (`threshold`, or `targetCount` to derive the threshold; `minPerCountry` and `minPerCategory` exist but are 0, there are no quotas, empty countries and categories are only listed for manual checking). Manual `feat` overrides always win. UNESCO, named art and the app's `rps_featured` flag are never inputs; they only appear as information in the report.

Each preview row holds `ai_rating`, `ai_confidence`, `ai_featured` (final, manual `feat` overrides included, equal to the catalog), `score_featured` (the score result alone, before overrides: by score plus minimum guarantees; `ai_featured` true with `score_featured` false means the place is in only through an override), `needs_review` and `review_reason`. The app and `apply_opinions.py` never read this file. The preview file also carries `needs_review` and `review_reason` per place (no model knows the place; such places are never featured by score, nothing is deleted). Ties on the cut-off are never split: places with the same score (2 decimals) are taken or left out together, so the real count can differ from `targetCount` by a few dozen. Presets marked superseded (hard quotas) or diagnostic (rg and rc only) are for comparison only.

## Exclusions applied by the catalog

`Scripts/apply_opinions.py` applies the optional rules in `Scripts/ai_featured_exclusions.json` after the score and before manual overrides. The list is currently empty: Russian places are scored like any other (the Russia exclusion was removed 2026-12-15) and are hidden from the Global list by the app's scope rule, not by data. With the preset `balanced-7500` the catalog now has ai_featured 7,886 of 21,407 places (2026-12-17; 7,508 on the first 20,339 places, 7,336 with the old exclusion).
