# Catalog builder

`Scripts/build_catalog.py` builds `Roampass/Resources/catalog.json` from Wikidata SPARQL (Python 3, standard library only).

    python3 Scripts/build_catalog.py            # build, reusing cached responses
    python3 Scripts/build_catalog.py --refresh  # re-download everything
    python3 Scripts/build_catalog.py --verify   # print the English label of every class QID used

Raw responses are cached in `Scripts/.cache/` (gitignored). The script paces requests (2 s), retries with backoff on 429/5xx and falls back to country batches when a query times out. At the end it prints counts per kind, per country (top 15) and the file size.

After a run: `./Scripts/check.sh --filter CatalogDataTests`.

Rules: English labels only; coordinates from P625 rounded to 4 decimals; countries from P17 via ISO code P297 (codes sorted, so the first code is alphabetical, not a ranked "primary"); classes are listed in `JOBS` at the top of the script; an item matching several classes keeps the highest tier (national, regional, protected, landmark). Place IDs are `wd:Q...`. Places removed in a later run must be kept as `retired: true` tombstones (not automated yet).

Licence: Wikidata data is CC0 (public domain dedication); no attribution is required. No OpenStreetMap data and no scraped pages are used.

Region and popularity: every place gets `region` (first-level administrative division: the ancestor on the P131 chain whose own P131 is a current country; "metropolitan France" is looked through; with several candidates the one with most sitelinks wins; territories with their own ISO code use their own name) and `pop` (Wikipedia sitelink count, omitted when 0). The file also carries `generatedAt` and `counts`. Class selection and IDs are unchanged, so existing place IDs stay stable.

Multi-region places also get `regions` (2..6 names: the primary `region` first, then the other first-level regions found on any P131 chain, sorted); the key is omitted for single-region places.

Multi-country places (`countryCodes` has 2+ entries) with regions also get `regionCountries`, an object mapping each name in `regions` (or `region`) to its ISO 3166-1 alpha-2 code (e.g. Niagara Falls: `{"New York": "US", "Ontario": "CA"}`), computed by `Scripts/region_countries.py` (also run at the end of `build_catalog.py`, or standalone) from the region item's Wikidata country (P17 -> P297). A region whose country cannot be determined unambiguously (no matching ancestor, conflicting values, a code not in `countryCodes`, e.g. the West Bank) is omitted from the mapping, never guessed; single-country places never carry the key.

## Featured flag (`apply_featured.py`)

    python3 Scripts/apply_featured.py

Rewrites `catalog.json` in place: every non-featured place gets `"feat": false` (appended as the last key), featured places carry no key, and `counts.featuredCount` is set. Scoring and selection are shared with `Scripts/rank_probe.py` through `Scripts/featured_lib.py` (see `docs/ranking-probe.md`); inputs are `catalog.json` plus `details.json` (read once, retried if the crawler is mid-rewrite). Offline, idempotent (existing `feat` keys are dropped and recomputed), atomic (temp file + rename), serialization identical to `build_catalog.py` output (compact, UTF-8, trailing newline), and it refuses to run on a catalog with fewer than 12,000 places. Re-run it after `build_catalog.py` or after `details.json` changes; the featured set shifts slightly as details grow.

Interest tags: places of an optional interest carry `"interests"`, an array of raw values in Interest order (`lighthouses`, `castles`, `mountains`, `diveSites`, `caves`, `capitals`, `cities`); the key is omitted when a place has none. A place may have several (e.g. `["capitals","cities"]`). The legacy single `"interest"` string is no longer written (the Core still reads it). `build_catalog.py` sets the tags from the subtype and job candidates (`lighthouse` -> `lighthouses`, `castle` -> `castles`; the castle subtype also covers palaces and forts) and the `capitals` tag from the capitals job (`capital_rows`): the P36 capital (current, not deprecated rank) of every sovereign state (P31 Q3624078, not dissolved), at most 3 per state (most sitelinks first). Existing capitals keep their id, kind and subtype (pinning) and only gain the tag; new capitals get kind landmark, subtype `capital`, biome `city`. The `feat` flag of an interest place is computed by the normal rules (no special case), so only the popular ones are base-featured; the rest are shown only when the user turns the interest on.

Interests: the catalog holds all the popular places of an interest (lighthouses: sitelinks >= 11 (~55); castles >= 30; mountains and volcanoes >= 40; caves >= 15), but the `interest` tag goes only to the super-popular tops, by a global sitelink threshold with no per-country caps (`TAG_MIN_SITELINKS` in `build_catalog.py`): lighthouses >= 13 (~30), castles >= 38 (~110), mountains and volcanoes >= 55 plus the 14 eight-thousanders and the Seven Summits (~105), caves >= 30 (~40). Everything else stays an ordinary place with the normal featured rules. `build_catalog.py` keeps existing places' name, kind, subtype, biome, region and regions (pinning), so rebuilds only add places. Mountain elevation (`elevationMeters`, preferred-rank value else the median) comes from Wikidata through `build_details.py`.
