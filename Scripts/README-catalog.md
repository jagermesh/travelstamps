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

Interest tags: places of an optional interest carry `"interests"`, an array of raw values in Interest order (`lighthouses`, `castles`, `mountains`, `diveSites`, `caves`, `capitals`, `cities`, `beaches`, `skiResorts`, `sacredPlaces`, `airports`, `entertainmentParks`, `zoosAndGardens`: 13, `INTEREST_ORDER` in `build_catalog.py`); the key is omitted when a place has none. A place may have several (e.g. `["capitals","cities"]`). The legacy single `"interest"` string is no longer written (the Core still reads it). `build_catalog.py` sets the tags from the subtype and job candidates (`lighthouse` -> `lighthouses`, `castle` -> `castles`; the castle subtype also covers palaces and forts) and the `capitals` tag from the capitals job (`capital_rows`): the P36 capital (current, not deprecated rank) of every sovereign state (P31 Q3624078, not dissolved), at most 3 per state (most sitelinks first). Existing capitals keep their id, kind and subtype (pinning) and only gain the tag; new capitals get kind landmark, subtype `capital`, biome `city`. The `feat` flag of an interest place is computed by the normal rules (no special case), so only the popular ones are base-featured; the rest are shown only when the user turns the interest on.

Interests: the catalog holds all the popular places of an interest (lighthouses: sitelinks >= 11 (~55); castles >= 30; mountains and volcanoes >= 40; caves >= 15), but the `interest` tag goes only to the super-popular tops, by a global sitelink threshold with no per-country caps (`TAG_MIN_SITELINKS` in `build_catalog.py`): lighthouses >= 13 (~30), castles >= 38 (~110), mountains and volcanoes >= 55 plus the 14 eight-thousanders and the Seven Summits (~105), caves >= 30 (~40). Everything else stays an ordinary place with the normal featured rules. `build_catalog.py` keeps existing places' name, kind, subtype, biome, region and regions (pinning), so rebuilds only add places. Mountain elevation (`elevationMeters`, preferred-rank value else the median) comes from Wikidata through `build_details.py`.

## Boundaries (geo.json)

`Scripts/build_geo.py` writes `Roampass/Resources/geo.json` (GeoJSON FeatureCollection; one Feature per place that really has a polygon, top-level `id` = the place id, `properties.src`; Polygon / MultiPolygon only, coordinates rounded to 5 decimals, Douglas-Peucker simplified at 75 m, slivers under 0.02 km2 dropped, about 6 MB budget; places without a polygon use a radius computed in Core). The app tests the device position against it on the device. Sources (nothing else is used; no OpenStreetMap, no Protected Planet / WDPA):

- `wikidata-p3896`: Wikidata property P3896 (geoshape) -> Wikimedia Commons `Data:*.map` pages. Only maps whose own `license` field is exactly `CC0-1.0` and that do not cite OpenStreetMap are used; any other map licence is rejected. Credit in details `sources`: "Wikidata geoshape (Wikimedia Commons)", CC0 1.0.
- `nps`: National Park Service Land Resources Division boundary data (public ArcGIS FeatureService `nps_boundary`, layer 2). It is a US Government work and public domain under 17 U.S.C. section 105 (owner decision 2026-12-14). Credit in details `sources`: "National Park Service", licence "US Government work, public domain". Units are matched to catalog places by name similarity and position.
- Natural Earth (public domain) is not used: its parks layer only repeats the 61 NPS units.

`build_details.py` reads geo.json and appends the matching source to the details `sources` of every place with a polygon, so run build_geo.py before the last build_details run. Raw downloads are cached in `Scripts/.cache-geo/`.

## Duplicates, aliases, stamp subtypes, region choice, Cities layer (2026-12-14)

- **Duplicates** (`dedupe_places.py`, run at the end of `build_catalog.build`): rule A (same normalised name, same primary
  country, < 3 km; "two famous places with one name" groups and Mont Ventoux are left alone) and strict rule B (a
  world_heritage inscription whose name tokens equal a better-known physical place within 2 km: the inscription is dropped).
  Only pairs among the 15,075 ids in `Scripts/dedupe_scope.json` (the catalog the owner approved) are considered, so places
  added later (Cities layer) are never merged. Earlier decisions are kept via the previous catalog's `aliases`.
  Dropped places leave `places`; `catalog.json` gets a top-level `"aliases": {"wd:Qdropped": "wd:Qkept", ...}` (sorted by QID,
  no chains, a dropped id is never also in `places`). Keeper: art, then tags, then sitelinks, then lowest QID. Tags move to the
  keeper.
- **Stamp subtypes** (`reclass_subtypes.py`): existing places only (no additions). Subtype `cathedral` for places whose P31 is
  cathedral / basilica / minor basilica (and church building / abbey church when not a monastery or a tower); subtype `tower` for
  tower / observation / clock / lattice towers. Skyscrapers, temples (pagodas), mosques and OVERRIDES are untouched.
- **Region choice** (`region_choice.py`): for places in several first-level divisions, `region` is the division whose Wikidata
  geoshape (P3896, licence exactly CC0-1.0, no OpenStreetMap mention) contains the place's coordinate; otherwise the nearest
  outline when every candidate has one; otherwise unchanged. `regions[0]` is always `region`, the rest sorted.
- **Cities layer** (`regional_cities.py`, tag `regionalCities`): admin centres (P36) of every current first-level division,
  cities with population >= 1,000,000, the hand-curated `TOURISM_CITIES`, and `WH_CITY_TAGGED` (world_heritage entries that
  are cities: tagged, not duplicated). Places that already carry `capitals` or `cities` keep exactly those tags. New places:
  subtype `city`, biome `city`; featured only when they reach the country's top-35% score (`apply_featured.py`).
