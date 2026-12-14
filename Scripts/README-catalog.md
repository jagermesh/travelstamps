# Catalog builder

`Scripts/build_catalog.py` builds `Trailstamp/Resources/catalog.json` from Wikidata SPARQL (Python 3, standard library only).

    python3 Scripts/build_catalog.py            # build, reusing cached responses
    python3 Scripts/build_catalog.py --refresh  # re-download everything
    python3 Scripts/build_catalog.py --verify   # print the English label of every class QID used

Raw responses are cached in `Scripts/.cache/` (gitignored). The script paces requests (2 s), retries with backoff on 429/5xx and falls back to country batches when a query times out. At the end it prints counts per kind, per country (top 15) and the file size.

After a run: `./Scripts/check.sh --filter CatalogDataTests`.

Rules: English labels only; coordinates from P625 rounded to 4 decimals; countries from P17 via ISO code P297 (codes sorted, so the first code is alphabetical, not a ranked "primary"); classes are listed in `JOBS` at the top of the script; an item matching several classes keeps the highest tier (national, regional, protected, landmark). Place IDs are `wd:Q...`. Places removed in a later run must be kept as `retired: true` tombstones (not automated yet).

Licence: Wikidata data is CC0 (public domain dedication); no attribution is required. No OpenStreetMap data and no scraped pages are used.

Region and popularity: every place gets `region` (first-level administrative division: the ancestor on the P131 chain whose own P131 is a current country; "metropolitan France" is looked through; with several candidates the one with most sitelinks wins; territories with their own ISO code use their own name) and `pop` (Wikipedia sitelink count, omitted when 0). The file also carries `generatedAt` and `counts`. Class selection and IDs are unchanged, so existing place IDs stay stable.

Multi-region places also get `regions` (2..6 names: the primary `region` first, then the other first-level regions found on any P131 chain, sorted); the key is omitted for single-region places.

## Featured flag (`apply_featured.py`)

    python3 Scripts/apply_featured.py

Rewrites `catalog.json` in place: every non-featured place gets `"feat": false` (appended as the last key), featured places carry no key, and `counts.featuredCount` is set. Scoring and selection are shared with `Scripts/rank_probe.py` through `Scripts/featured_lib.py` (see `docs/ranking-probe.md`); inputs are `catalog.json` plus `details.json` (read once, retried if the crawler is mid-rewrite). Offline, idempotent (existing `feat` keys are dropped and recomputed), atomic (temp file + rename), serialization identical to `build_catalog.py` output (compact, UTF-8, trailing newline), and it refuses to run on a catalog with fewer than 12,000 places. Re-run it after `build_catalog.py` or after `details.json` changes; the featured set shifts slightly as details grow.
