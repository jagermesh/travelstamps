# Catalog builder

`Scripts/build_catalog.py` builds `Scripts/data/catalog.json` from Wikidata SPARQL (Python 3, standard library only).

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

## Featured flag (`rps_featured`)

The legacy featured flag was deleted (owner decision 2026-12-23): `catalog.json` carries no `feat` key and no featured count in `counts`. What the app calls featured is the column `places.rps_featured` of `roampass.sqlite`, NOT a `catalog.json` key: it is computed when the database is built (`catalog_db.refresh_rps_featured`, called by `catalog_db.py build`, `save_places` and `rps_import.py import`, so `python3 Scripts/build_app_db.py` always leaves it in step with the ratings): 1 iff the place's best score over its rows in `rps` (any of the four contexts) is >= `RPS_PROGRESS_THRESHOLD` = 7.0 (`Scripts/catalog_db.py`, inclusive, the one named constant), else 0 (a place with no ratings is 0). `catalog_db.py verify` re-derives it from the `rps` rows. `ai_featured`, `ai_rating` and `ai_confidence` stay in `catalog.json` as data but the app uses none of them.

Interest tags: places of an optional interest carry `"interests"`, an array of raw values in Interest order (`lighthouses`, `castles`, `mountains`, `diveSites`, `caves`, `capitals`, `cities`, `beaches`, `skiResorts`, `sacredPlaces`, `airports`, `entertainmentParks`, `zoosAndGardens`, `museums`, `lakes`, `waterfalls`, `unesco`, `regionalCities`: 18, `INTEREST_ORDER` in `build_catalog.py`, the Core `Interest` order); the key is omitted when a place has none. A place may have several (e.g. `["capitals","cities"]`). The legacy single `"interest"` string is no longer written (the Core still reads it). `build_catalog.py` sets the tags from the subtype and job candidates (`lighthouse` -> `lighthouses`, `castle` -> `castles`; the castle subtype also covers palaces and forts) and the `capitals` tag from the capitals job (`capital_rows`): the P36 capital (current, not deprecated rank) of every sovereign state (P31 Q3624078, not dissolved), at most 3 per state (most sitelinks first). Existing capitals keep their id, kind and subtype (pinning) and only gain the tag; new capitals get kind landmark, subtype `capital`, biome `city`. The featured flag of an interest place follows the normal rule (best RPS >= 7, no special case), so only the well-rated ones are base-featured; the rest are shown only when the user turns the interest on.

US ski resorts (owner decision 2026-12-23): every Wikidata ski resort in the USA is in the catalog and tagged `skiResorts`, with no sitelink threshold and no per-country cap (`us_ski_items` in `Scripts/interest_sets.py`: instances of Q130003 or a subclass with P625 and P17 = Q30, or with no P17 but a P131 chain into the US; ended resorts dropped by the usual P576 check; `US_SKI_EXCLUDE` lists, with a reason each, the items that are not downhill resorts: museum, indoor hall, heli-ski, cross-country-only, ski jump, defunct; Boyce Park (Q4952256) is there too, an old regional park that only loses the tag and stays in the catalog under its `regional_park` job; Massanutten has no ski-resort item and is an owner landmark on its CDP item Q1374774). US ski resorts that Wikidata places in no division (P17 = Q30 but no P131 / P276, e.g. Snow Summit, Kirkwood) get their `region` (state) in `build_catalog.py` from `Scripts/us_ski_regions.py`: the Natural Earth admin-1 unit (public domain, the file `build_outlines.py` caches in `Scripts/.cache-outlines/`) that contains the coordinate; a point in no unit stays without a region and is listed in the build log (2026-12-24: 15 places, none left empty). Other countries keep the curated list `SKI_CURATED` plus the sitelink rule. Existing places keep id, kind, subtype and details and only gain the tag; new ones get subtype `ski_resort`, biome `mountain`, no ratings (no `rps` rows, not featured) until the next rating run. Run `build_catalog.py`, `apply_opinions.py`, `details_for_new.py`, `build_app_db.py`.

Category membership never depends on popularity (next section). Sitelink, population, traffic and per-country limits in the collection jobs only limit the search for NEW places.

`build_catalog.py` keeps existing places' name, kind, subtype, biome, region, regions and categories (pinning), so rebuilds only add. Mountain elevation (`elevationMeters`, preferred-rank value else the median) comes from Wikidata through `build_details.py`.

## Category membership (owner decision 2026-12-26)

`Scripts/category_rules.py` runs after `catalog_fixes` and before `landmarks_exclusions`, both in `build_catalog.build()` and in `Scripts/apply_catalog_fixes.py` (offline). It only adds categories and never reads sitelinks, population, ratings or flags.

- `category_rules.json`: a landmark of a profile subtype whose Wikidata P31 matches a listed class, with no conflicting class, gets the category (lighthouses, castles, mountains, caves, beaches, sacredPlaces, entertainmentParks, zoosAndGardens, museums, lakes, waterfalls; airports by class on any subtype). A `city` without `capitals` / `cities` gets `regionalCities`. A new generic landmark takes the profile subtype of its class.
- `category_decisions.json`: reviewed single places (`add`, `keep` = the rule must not assign). `skiResorts` and `diveSites` have no class rule and come only from editorial lists. A `catalog_fixes` / `overrides.json` `interests` value is final.
- `category_facts.json`: P31 by stable id (CC0 snapshot). The builder adds new ids; `--refresh` updates known ones.
- `iconic_cities.json`: the 136 Iconic cities as an editorial set.
- Candidates the classes do not confirm keep their categories and are printed.

## Boundaries (geo.json)

`Scripts/build_geo.py` writes `Scripts/data/geo.json` (GeoJSON FeatureCollection; one Feature per place that really has a polygon, top-level `id` = the place id, `properties.src`; Polygon / MultiPolygon only, coordinates rounded to 5 decimals, Douglas-Peucker simplified at 75 m, slivers under 0.02 km2 dropped, about 6 MB budget; places without a polygon use a radius computed in Core). The app tests the device position against it on the device. Sources (nothing else is used; no OpenStreetMap, no Protected Planet / WDPA):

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
  subtype `city`, biome `city`; featured only when they reach `rps_featured` (best RPS >= 7).

## Overrides, museums, lakes, UNESCO, airports, classification

- `Scripts/overrides.json` (written by `Scripts/admin`, version 1: `places`, `aliases`, `ignoredDuplicateGroups`) is read by `apply_overrides.py`
  from `build_catalog.build()` after `dedupe_places` and the airport tagging. `retired` keeps a tombstone in `places`; aliases are merged
  into the catalog `aliases` map (chains resolved); retired places are handled by the builder (there is no featured override any more).
  A missing file or empty maps change nothing. Always run `apply_opinions.py` after a build.
- `museum_set.py` (tag `museums`, subtype `museum`), `lake_set.py` (tag `lakes`, subtype `lake`, `LAKE_EXCLUDE` for non-lakes),
  `regional_cities.py` (tag `regionalCities`), `unesco_layout.py` + `unesco_layout.csv` (tag `unesco` on every World Heritage place and a
  normal kind/subtype from the reviewed layout; low-confidence and flagged rows stay `world_heritage`), `classification_fixes.py`
  (modern/living cities typed as city or capital, ancient sites kept archaeological_site) and the airport rule (every `airport` subtype
  place is tagged `airports`) all run in the builder; none are hand-edited in `catalog.json`.
- Summaries are no longer capped (owner decision 2026-12-15): the cached MediaWiki extract (exintro, up to 4 sentences, longest 1,359 characters) is used as is; `make_summary` only drops a trailing fragment that does not end a sentence (none occur).

Named art no longer needs an override (the app's featured flag is `rps_featured`, computed from the ratings; see "Named art" below).

## Waterfalls (tag `waterfalls`, subtype `waterfall`)

- `waterfall_set.py`: decided ONLY by Wikidata P31 = waterfall (Q34038) or a subclass, never by the name ("Falls" in a name proves nothing).
  Notable = sitelinks >= 10, or height >= 50 m with sitelinks >= 4; best first, at most 40 per primary country, 600 overall; existing catalog
  waterfall items are always kept. New waterfall-only places are added only if popular (sitelinks >= 60, then the Cities-layer rule); whether they count as featured is decided later by `rps_featured`.
- Guard (hard rule): a place whose subtype is city, capital or airport, or that carries cities / capitals / regionalCities, is never retyped to
  waterfall nor tagged `waterfalls`, whatever Wikidata says. Parks, reserves and other protected areas that are also waterfall items keep their
  own type and get no waterfall tag (listed in `Scripts/admin/imports/falls-audit.csv`).
- Only generic landmarks (landmark, monument, tourist_attraction, canyon, cave without a caves tag) are retyped to waterfall.
- `INTEREST_ORDER`: ... museums, lakes, waterfalls, unesco, regionalCities. The admin tag list, `apply_overrides.py` and the builder accept `waterfalls`.
## AI opinion ratings (`apply_opinions.py`)

`Scripts/apply_opinions.py` (run by hand after `build_catalog.py`) writes `"ai": {"claude": [f, rg, rgc, rc, rcc], "gpt": [...]}` on every
place found in `Scripts/opinions/claude-sonnet.json` / `gpt-6.2.json` (f as 0/1, ratings as in the source; conf and n are not copied). A missing file is skipped, a place
without an opinion omits that model key (or `ai`). Deterministic and idempotent; only the `ai` key is touched. Order of a full refresh: `build_catalog.py`, `apply_opinions.py`. The app decodes the opinions as data only (nothing reads them at run time); the flag derived from them, `ai_featured`, is data too and is not used by the app either (the app's featured flag is `rps_featured`).

`apply_opinions.py` also writes four keys on EVERY place from the preset `balanced-7500` (`Scripts/opinions/ai_featured.config.json`), recomputed each run
through `Scripts/opinions/ai_featured.py` (never from the preview file; a missing model file is dropped from the model list): `ai_featured` (always present;
UNESCO is not forced; there is no manual override), `ai_rating` and `ai_confidence` (2 decimals) and `ai_review` (true only when needs review).
Last run (2026-12-20: 21,879 places, ai_featured 7,984, opinions claude 21,879, details.sqlite 21,781 records; the figures in this paragraph are the 2026-12-17 snapshot): ai_featured 7,886 of 21,407 places (the Russia exclusion was removed 2026-12-15; Russian places are scored like any other and are hidden from the Global list by the app's scope rule), ai_review 4,053, 187 overrides, details.sqlite 21,312 records, opinions claude 21,407 / gpt 20,335 (the 1,072 places added after the GPT run are Claude-only: film locations, owner landmarks, blog towns, museums, rule-B cities); deterministic and idempotent (same catalog hash after repeated runs of `apply_opinions.py`). The preview file `Scripts/opinions/ai_featured-preview.json` (regenerated by `python3 Scripts/opinions/ai_featured.py`, analysis only, never read by the app or by `apply_opinions.py`) has one row per place with `ai_rating`, `ai_confidence`, `ai_featured` (final, overrides included, equal to the catalog), `score_featured` (the score result alone, before overrides) and `needs_review`.

`Scripts/ai_featured_exclusions.json` (explicit rules; currently NO rules, the Russia rule was removed 2026-12-15; a rule `countryCodesContain` would match when `countryCodes` contain the code, also multi-country places, any kind or subtype) can set `ai_featured` to false after the score; `ai_rating`, `ai_confidence`, `ai_review` and `ai` are not affected. Rule format: version 1, `rules[]` with `countryCodes`, optional `subtypes` / `interests` (no list = every place of that country), `ai_featured: false`, `note`. Rule fields: `countryCodes` (exact match) or `countryCodesContain` (all listed codes present).

Occupied Ukrainian territories belong to Ukraine (owner decision): every place whose region is Donetsk, Luhansk, Zaporizhzhia or Kherson Oblast, the Autonomous Republic of
Crimea or Sevastopol gets `countryCodes` exactly ["UA"] (`OCCUPIED_UA_REGIONS` in `build_catalog.py`; `OCCUPIED_UA_IDS` lists region-less places such as Berdiansk Spit). It generalises the Crimea rule.

## Outlines for award medals (`build_outlines.py` -> `Scripts/data/outlines.json`)

`python3 Scripts/build_outlines.py` (about 10 s; `--check` runs only the Ukraine point-in-polygon test). Source: Natural Earth 1:10m `ne_10m_admin_0_countries` and `ne_10m_admin_1_states_provinces` (public domain), downloaded from naciscdn.org into `Scripts/.cache-outlines/` (git-ignored, never bundled). Pure standard library (`Scripts/outlines_shp.py` reads the shapefiles). Not wired into the app.

```
{"version":1,"quant":1000,"source":"...",
 "countries":    {"FR": SHAPE, ...},                    // 193 UN member states, ISO alpha-2 (list in the script)
 "continents":   {"africa":SHAPE,"asia":..,"europe":..,"northAmerica":..,"oceania":..,"southAmerica":..},
 "subdivisions": {"US":{"Alaska":SHAPE,...},"CA":{...},"AU":{...}}}   // keys = catalog `region` names
SHAPE   = {"ar": width/height, "p":[POLYGON,...], "tiny"?: true, "c"?: [lon,lat]}
POLYGON = [RING, hole RING, ...]      RING = [x0,y0,x1,y1,...] ints 0..1000, implicitly closed
```

Coordinates are normalized to the shape's own bounding box (x left to right, y from north=0 to south=1000); draw with width/height = `ar`. Projection: per shape equirectangular with cos(mid-latitude) correction; Albers equal-area conic for the US country and the contiguous states, a separate Albers for Alaska (Hawaii is equirectangular). Antimeridian shapes (Russia, Fiji, ...) are unwrapped. Only the main land cluster is kept (overseas territories and far islands are dropped), rings under 0.04% of the cluster area are dropped (the largest ring always stays), Douglas-Peucker caps a ring at 200 (country), 170 (region) or 320 (continent) points. `tiny: true` (land area under 2500 km2) shapes also carry `c` = centre `[lon, lat]` so the UI can draw a marker. Continents are the union of member shapes per `Roampass/Core/Continent.swift`, without Russia in Europe and Asia; Antarctica has none. US states exclude District of Columbia; CA `Quebec` is the catalog spelling; AU has the 6 states plus NT and ACT.
Disputes: Natural Earth defaults, except Crimea and Sevastopol (filed under Russia by Natural Earth) are moved into Ukraine, matching the catalog; Donetsk, Luhansk, Zaporizhzhia and Kherson are already Ukraine. Kosovo, Taiwan, Palestine, Vatican and Western Sahara are not UN members and have no country outline (they remain in the continent outlines).

## details.sqlite (the single details store; there is no details.json step any more)

`Scripts/data/details.sqlite` is read by every script (the app reads only `Roampass/Resources/roampass.sqlite`) (`Scripts/details_store.py` is the only reader/writer: `load()` returns id to record, `save(records)` writes it). `build_details.py`, `details_for_new.py` and `fill_details.py` read and write it directly; `Scripts/rating/*` and the admin tool read it (admin via `node:sqlite`, read-only). Summaries have no character cap: the cached MediaWiki extract (exintro, up to 4 sentences, longest 1,359 characters) is used as is, and `make_summary` only drops a trailing fragment that does not end a sentence (none occur).
```
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID;     -- schema="1", count, built (ISO date)
CREATE TABLE details(id TEXT PRIMARY KEY, json TEXT NOT NULL) WITHOUT ROWID;    -- json = one PlaceDetails object
```
page_size 8192 (4096 would double the file because records over 1 KB spill into mostly empty overflow pages), journal_mode=DELETE, VACUUM, rows in sorted id order. `save()` leaves the file byte for byte untouched when the records did not change (so `built` only moves on a real change) and the rebuild is deterministic. `python3 Scripts/build_details.py [--no-network]` rebuilds from the caches in `Scripts/.cache-details/`; a place the fresh build cannot produce (for example records added by `fill_details.py`) keeps its existing record, and ids no longer in the catalog are dropped. The old `details.json` is not read by anything and may be deleted once the owner agrees.

## `countryOnly` (optional place key)

Optional boolean `countryOnly: true` (absent = false) on places that stay featured on merit (`ai_featured` is untouched) but must be shown only when their own country is selected, never in the Global list: the restricted-access holy sites of Mecca and Medina. The ids live in `Scripts/country_only.json` (`ids`: `[id, name]` pairs); `apply_opinions.py` (run by hand after `build_catalog.py`) sets the key on exactly those places and removes it from every other place on each run, so the file is the only place to edit. Russia is not handled here (a code rule in the app). Current ids (proposal, 8): wd:Q5806 Mecca, wd:Q428858 Al-Masjid Al-Haram, wd:Q216894 Mount Arafat, wd:Q850602 Hira, wd:Q35484 Medina, wd:Q486080 Prophet's Mosque, wd:Q276569 Quba Mosque, wd:Q2334553 Masjid al-Qiblatain. Kaaba, Mina, Muzdalifah, Uhud and Al-Baqi are not in the catalog.

## Film locations (tag `filmLocations`, catalog key `films`, details `filmTitles`)

Owner rule 2026-12-15: ONE catalog place per location, never one entry per film. A place can be the filming location of several films; it is visited by place id (so for every film and for its other interests), and each film title is searchable separately.
- Selection (frozen, own derived data): `Scripts/film/film_locations.json`, built by `python3 Scripts/film/build_film_locations.py` (network, Wikidata CC0 only) from P915 "filming location" of films/series with at least 30 sitelinks plus the hand-curated, Wikidata-verified `Scripts/film/curated_seed.py` (every QID is looked up by label, coordinates, country and class are checked; failures are dropped and listed). Concrete points only: no country, state, region or whole city, no studios, no islands over 150 km2, no mountain ranges, rivers, peninsulas, villages. Owner exclusions: Sycamore Gap Tree, Hotel Sidi Driss, Popeye Village. One owner title exclusion: the Harry Potter TV series (Q117662601) is dropped from Windsor Great Park only (`OWNER_DROPPED_TITLES` in `build_film_locations.py`; the bare label misleads; Wikidata P915 lists the series there, not the films). 452 titles (452 with a year) on 344 places. Each entry carries up to 6 titles by film popularity (a series-level title replaces its film-level titles, exact duplicates removed) with the film's Wikidata QID and IMDb id (P345, validated `^tt\d{7,9}$`, null when Wikidata has none).
- Builder (`Scripts/film_set.py`, job `filmLocations` in `build_catalog.py`): existing places keep kind, subtype and interests and gain the tag `filmLocations` (last in the interest order); new places go through the normal pipeline (kind landmark, subtype from the Wikidata class: castle/fortress -> castle, archaeological site, bridge, tower, skyscraper, cathedral, mosque, temple, everything else landmark; palaces, country houses and chateaux stay landmarks), with countries, region, biome, coordinates and `pop` as usual; no art (generic category art). A place that is a city, capital, airport or carries cities/capitals is never tagged. Film places may be ruins, so the "dissolved" filter does not apply to them. A place whose Wikidata label exists only as the language-neutral `mul` label (Hoover Dam, and Machala which had lost its English label) is resolved by `build_catalog.details_mul` (label service, en then mul): the builder asks again for every existing catalog place or selected film location that `details()` (English label only) did not return, so a label migration on Wikidata can never make a place disappear (place ids are stable; a retired tombstone would hide the place, which is not wanted here).
- Catalog key `films`: plain title strings (max 6, popularity order, no duplicates), only on tagged places, for search and display. Optional parallel `filmYears` `[Int]`, same length and order as `films`, 0 = unknown, key omitted when no title has a year (the year is NOT inside the title string, so search text is unchanged). Details: `filmTitles` `[{title, qid, imdb, year}]` (max 6, imdb null = no IMDb link) plus a Wikidata CC0 source on the record, written by `python3 Scripts/apply_film_details.py` through `details_store.py` (IMDb is only linked out as https://www.imdb.com/title/<id>/, nothing from IMDb is stored). Order of work: `build_catalog.py`, `details_for_new.py`, `apply_film_details.py`, `apply_opinions.py`.
- Featured: the new places have no AI opinions, so `ai_featured` is false (explicit) and `ai` is absent; a place that carries an enabled interest is shown through that interest regardless of the featured flag (`Place.isShown`), so they list when Film locations is on. Their featured state is `rps_featured`, like every place.

## Owner landmarks (`ownerLandmarks` job) and the forced-include mechanism

- **File and purpose.** `Scripts/owner_landmarks.json` (`places: [{qid, name, subtype?, interests?}]`) lists landmarks the owner wants that no Wikidata class rule selects (famous squares, plazas, streets: Times Square, Trafalgar Square, Red Square, ...). `Scripts/owner_landmarks.py` is the builder module and `build_catalog.py` runs it as the job `ownerLandmarks`. It queries the listed QIDs (coordinates required), adds NEW places as kind `landmark`, subtype `landmark`, with NO interest tag, unless the entry carries the optional `subtype` and `interests` (e.g. towns: `city` + `regionalCities`, peaks: `mountain` + `mountains`; both are validated against the catalog's known subtypes and `INTEREST_ORDER` and an unknown value stops the build; they apply ONLY to places new to the catalog, an id already in the catalog keeps its own); existing places are untouched (name/kind/subtype stay pinned). Items with only a `mul` label are handled by the `details_mul` fallback, and they are exempt from the "dissolved" filter.
- **How to add an id.** Append `{"qid": "Q…", "name": "…"}` to `owner_landmarks.json` (verify label, coordinates and class on Wikidata first: not a station, not a homonym), then run `python3 Scripts/build_catalog.py && python3 Scripts/details_for_new.py && python3 Scripts/apply_film_details.py && python3 Scripts/apply_opinions.py`. The id is `wd:Q…`, stable. Details records come from `details_for_new.py`.
- **Russia.** Russian places are in the catalog like any other (the app hides them from Global browse by a scope rule), so Red Square is listed too.
- **Opinions.** A new place has no opinion until the model files are regenerated for it (Scripts/opinions) and `apply_opinions.py` runs again; until then it carries the placeholder `ai_rating` 0.0, `ai_confidence` 0.0, `ai_review` true and `ai_featured` false.
- **No forced includes.** The `feat` override of `Scripts/overrides.json` was removed 2026-12-23; `ai_featured` is data only and has no override.

### Film release years (`Scripts/film/film_years.py`)
`year` of each film / series title = the earliest year of P577 (publication date) and P580 (start time, series) on the title's own Wikidata item (CC0), never guessed; a year before 1888 or after the current year + 2 is reported and left unknown. One batched SPARQL query (cached in `Scripts/.cache-film/years.json`) writes `year` (int or null) into each film entry of the frozen `film/film_locations.json`; re-run it after `build_film_locations.py` (which rewrites that file). `film_set.apply()` writes `filmYears` into catalog.json; `apply_film_details.py` writes `year` into details `filmTitles`. A series shows its start year (not a range). Two different items may share a title (the Harry Potter film series 2001 and the 2026 TV series): each place carries the one it was selected with.

### Blog towns and the bulk story import (`Scripts/blog/`, 2026-12-16/17)
- `Scripts/blog/probe_blog_towns.py` (network, Wikidata CC0, cached) looks up candidates for the towns and places named in the blog's stories: the Wikidata search API (`wbsearchentities`, cache `Scripts/.cache-film/blog-search.json`) plus one batched SPARQL query for sitelinks, coordinates, country and class. It writes `Scripts/blog/blog_candidates.json` (candidates per name, never a decision) and prints them; the choice of the id is made by hand, checked against country, coordinates and class, and the chosen ids go into `owner_landmarks.json`. Unresolved names stay unresolved (no guessing).
- `Scripts/blog/attach_stories.py <stories.tsv>` (offline) is the bulk import: a TSV of `url<TAB>title` (one line per blog story) is mapped to catalog place ids by the URL slug (table `BY_SLUG` in the script: the most specific catalog place a story is about, several places allowed) and rewrites `Scripts/stories.json` completely (author "Everymilestory.com", lang en). Every slug must be in the table; then run `python3 Scripts/build_stories.py`. Result 2026-12-17: 62 stories, 73 entries on 72 places.

## More museums (`Scripts/museum_extra.py`, job `museumsExtra`)
The base museum layer (`museum_set.py`) needs 15 sitelinks and caps each country at 45, so New York State had 9 museums and Virginia none. `museum_extra.py` adds, by notability = number of Wikipedia language editions (Wikidata CC0, same museum classes and the same museum-name test): Europe with at least 12 sitelinks (floor 8 in the query, max 25 per country, cap 300), New York City (P131* Q60, at least 6), Virginia statewide (at least 4) and four named museums (Corning Museum of Glass, George Eastman Museum, The Strong National Museum of Play, Buffalo AKG Art Museum). 283 museums were added on 2026-12-17 (plus the three Richmond museums via `owner_landmarks.json`: The Valentine, Virginia Museum of History & Culture = Wikidata item Q7934315 "Virginia Historical Society", renamed through `name_fixes.json`, and the Black History Museum and Cultural Center of Virginia). The chosen ids are FROZEN in `Scripts/museum_extra_selected.json`; the builder job re-emits exactly those from the previous catalog (offline, identical on every rebuild, existing names and subtypes pinned; an imported label that starts lowercase is capitalised). To extend: run `python3 Scripts/museum_extra.py` (probe: counts by threshold per region, network, cached), call `select_new` in a Python shell for the places not yet in the catalog, append the chosen ids to `museum_extra_selected.json`, then run the usual pipeline and score the new ids (`snapshot.py --only-ids`, a Claude batch, `merge.py`).

## Name fixes (`Scripts/name_fixes.json`)
`{"names": {"Q...": "Corrected name"}}` loads into `NAME_OVERRIDES` in `build_catalog.py` and applies after the pinning of existing names (owner-approved odd-name fixes; 54 entries, the last one `Musée Marc-Chagall`). Edit the file, rebuild; ids never change.

## Cities layer, rule B (`Scripts/cities_pop.py`, job `citiesPop`, 2026-12-17)
Owner rule: worldwide cities with population (P1082) of at least 200,000 and at least 10 sitelinks (owner decision 2026-12-20, widened from 300,000 / 20 of 2026-12-17) that no earlier city rule selected (Buffalo, Seattle, Detroit, Glasgow, Antwerp, ...). Probe: `Scripts/probe_cities_pop.py` (network, cached) + `Scripts/probe_cities_report.py` (offline tables; report in `support/cities-probe.md`). Filters: living (no P576), administrative areas excluded by name (metro areas, provinces, municipalities, districts, boroughs), English label required, same name and country as an existing catalog place skipped (Bremen, Phrae). The selection is frozen in `Scripts/cities_pop_selected.json` (832 ids: the original 460 plus 370 added 2026-12-20 and the owner exceptions Bradford and Peterborough; 62 suburbs and districts are excluded with reasons in the file comment; the skipped ones with no English label are listed in its comment); the builder job queries exactly those ids (cached) and NEW places get kind `landmark`, subtype `city`, tag `regionalCities`; existing places are untouched. P1366 ("replaced by") on Japanese core cities is not treated as a dissolution for these ids. Russian cities carry RU (the app's scope rule keeps them out of Global), Sevastopol, Makiivka and Kryvyi Rih carry UA. To extend: re-run the probe, add ids to the file by hand, run the usual pipeline and score the new ids (`snapshot.py --only-ids`, Claude batch, `merge.py`). Result: 460 new cities (IN 69, BR 64, US 43, JP 37, CN 33, PH 23, KR 19, PK 17, MX 13, DE 12), 38 of them `ai_featured` by the opinions (Claude only; scores from sitelinks band plus a few tourism boosts, country rank for the country ratings).

## Fun facts in the details (`Scripts/collect_facts.py` + `Scripts/apply_facts.py`, 2026-12-18)
- **Collect (network, Wikidata CC0 only, resumable).** `python3 Scripts/collect_facts.py` fetches the claims of every `wd:` place with wbgetentities (50 ids per request, 1.2 s apart, generic User-Agent, gzip, Retry-After honoured) and keeps only the fun properties (population, inception, opened, heritage, area, elevation, height, length, floors, visitors, architect, style, founder, named after, nickname, motto, highest point, prominence, collection size, instance of and a few candidates) with their qualifiers (point in time, start, end, scope, method) and the English labels of linked items. Cache: `Scripts/.cache/facts/` (about 12 MB, git-ignored). About 61 minutes, 616 requests. `Scripts/facts_report.py` (offline) writes the coverage report `support/facts-probe.md`.
- **Apply (offline, deterministic, idempotent).** `python3 Scripts/apply_facts.py [--dry]` merges the cache into `details.sqlite`; a second run changes nothing. New optional keys: `population` + `populationYear` (cities and capitals only; dated 1900..2027; preferred rank else latest; statements scoped to a part, or labelled metropolitan / urban area / agglomeration, are skipped; a city without a usable dated figure gets none), `inceptionPrecision` ("century" or "millennium"; `inceptionYear` then follows Wikidata's convention, the century number is ceil(year / 100), BCE years are negative), `openedYear`, `namedAfter` (capitalised labels only, at most 2, 60 characters, never the place's own name), `architect` and `architecturalStyle` (at most 2), `heightMeters`, `floors`, `lengthMeters` (bridges), `prominenceMeters` (mountains), `highestPoint` (parks), `nickname` (English, at most 80), `motto` (at most 80). Per-subtype rules are the sets at the top of the script. Skipped as dry: dissolved, dedicatedTo, products, significantEvent, participantIn.
- **Existing fields.** Kept as they are, with two owner rules: `areaSquareKm` below 0.05 km2 is dropped (396 records), and `inceptionYear` is filled when missing (437) or replaced by an EARLIER year (16: the older store accepted 1000..2100 only; BCE and early years come from here). `elevationMeters` is filled when missing (none were), `annualVisitors` and `unescoYear` are untouched (the store keeps no year for visitors, so "newer" cannot be judged).
- **Result:** population 3,963 cities, architect 921, style 756, namedAfter 2,314, openedYear 1,410, heightMeters 661, floors 86, lengthMeters 129, prominenceMeters 188, highestPoint 248, nickname 70, motto 95, inceptionPrecision 232. Every record that got a field already lists Wikidata with its entity URL in `sources`. details.sqlite grew from 18,579,456 to 19,013,632 bytes.

## Named art (`Scripts/sync_art_overrides.py`)
A place with named art (`Art/places/wd_Q<digits>.png`, seasonal variants ignored) needs no override any more. `python3 Scripts/sync_art_overrides.py` (offline, read-only) exits 1 for art whose id is not a catalog place or a merged alias (rename the file) and lists, as information, the named-art places that are not `rps_featured` in `roampass.sqlite`. Workflow after the artist adds pictures: `sync_art_overrides.py`, `optimize_art.py`.

Exceptions: `Scripts/art_not_featured.json` lists places that keep their named art (shown when found by search) but are deliberately not featured; `sync_art_overrides.py` does not list them. Entry: `wd:Q134279` Luhansk (owner, 2026-12-19).

## Travel stories (`Scripts/stories.json` -> `Scripts/data/stories.json`)
Links to a travel blogger's review of a place, opened in an in-app Safari sheet from the place page. Data: `Scripts/stories.json` = `{"version": 1, "stories": {"wd:Q123": [{"title", "author", "url", "lang"}]}}` (ordered, at most 5 per place, https only, no duplicate URL per place, non-empty title and author). `python3 Scripts/build_stories.py` (offline) validates it against `catalog.json` (the place must exist and not be retired; an alias id is mapped to its canonical id and reported as a warning) and writes the id-sorted `Scripts/data/stories.json`, or lists every problem and exits 1 without writing.
How to add a story: open the admin tool (`node Scripts/admin/server.js`), find the place, use the "Travel stories" card (Add story, fill title, author, https URL, language, Save stories), or edit `Scripts/stories.json` by hand and run `python3 Scripts/build_stories.py`. The first entry is Schwyz (`wd:Q68155`) by Everymilestory.com, blog "Everymilestory.com" (https://everymilestory.com).
Licence note: we link out only; no text or images of the linked pages are copied or stored. The blogger's written permission is kept by the owner. If it is withdrawn, delete the entries and run the build script.

## City of a landmark (`city`)

`Scripts/city_for_places.py` (Wikidata CC0, network only here, cached in `Scripts/.cache`, generic User-Agent, 2 s pace) writes the optional string `city` into
`catalog.json` for featured places of building/site subtypes (museum, landmark, castle, cathedral, bridge, tower, ... see `TARGET_SUBTYPES`); never for
city/capital places or open land (parks, lakes, mountains, wilderness). The located-in chain (P131, P276 for the item itself) is walked up to 5 levels;
preference: a city/town class ancestor that is also a catalog city/capital, then the nearest city/town class, then municipality/locality. English label, else
`mul`; units whose name says Municipality/County/District/Province/Borough/Region are never used. Dropped when the label equals the place name or the
city lies more than 50 km from the place; when the chain has no city, the nearest catalog city of the same country within 5 km is used. Rebuilds only add:
`build_catalog.pin_from_previous` keeps an existing `city`. Run it after `apply_opinions.py` (it needs `ai_featured`): `python3 Scripts/city_for_places.py --report`.
Run on 2026-12-19: 2,395 of 3,247 targets.

`Scripts/optimize_art.py` writes the bundled HEIC copies at max width 1280 px, quality 75 (owner decision 2026-12-19; `Roampass/Resources/PlaceArt` is about 0.93 GB, it was 1.3 GB at 1600 / 80). The mirror is git-ignored; changing the numbers needs the old mirror moved away, because outputs newer than their source are skipped.

Third catalog package (2026-12-25): the same table and runner also carry its two card changes (no `unesco` tag on `wd:Q692174`; `wd:Q5661721` renamed to John Tanner Park, with the optional catalog key `formerNames` keeping the old name searchable under the same id).

Fourth package (2026-12-25, `catalog-fourth-20261225` and `identity-176`): the same table removes the secondary `regions` of six US ski areas, tags the 78 approved ski resorts `skiResorts` (no per-country cap) and removes that tag from nine town / mountain cards that duplicate a resort card. The wrong `shortDescription` of `wd:Q5175791` is removed by the `dropValue` section of the details blocklist.

## Places outside the computed Landmarks category (`Scripts/landmarks_exclusions.json`)
Owner decision 2026-12-25: `Scripts/landmarks_exclusions.py` (end of `build_catalog.build()` and `apply_catalog_fixes.py`) sets the optional catalog key `noLandmarks: true` on the listed ids (1,347 plus 70 that require `skiResorts`), only when the computed category is landmarks and the place keeps another one; skipped ids are printed. The Core (`Place.kindCategory`) and `rps_import.base_group` honour it, so the landmarks interest ratings of these places are dropped from the database (`--drop-invalid`). To change the set edit only that file, then run `python3 Scripts/apply_catalog_fixes.py`.

## Details blocklist (`Scripts/details_blocklist.json`)
Fields that must never be bundled for a place (owner decisions), as `{"drop": {"<place id>": ["<field>", ...]}}`; next to `drop`, `{"set": {"<place id>": {"<field>": <value>}}}` holds replacement values. `Scripts/details_blocklist.py` applies it just before
every `details.sqlite` save (`build_details.py`, `details_for_new.py`, `fill_details.py`), so a rebuild cannot bring the field back. Entry so far: `wd:Q157065` (Kerch)
`website` (kerch.rk.gov.ru, occupation authority), removed 2026-12-19.

Details blocklist, part 2 (2026-12-19): the blocklist now also lists the occupation-authority or pro-occupation websites of Horlivka, Feodosiia, Bilohirsk, Simferopol, Yevpatoriya, Meotyda National Nature Park, Crimean Nature Reserve, Donetsk, the Balaklava naval museum complex, Chersonesus, Khan's Palace and Sevastopol. A general safeguard in `details_blocklist.py` drops a `website` under `rk.gov.ru`, `sevastopol.gov.ru`, `crimea.ru`, `dnronline.su`, `gov-lnr.ru`, `lnr.gov.ru`, `dnr.gov.ru`, `donetsk.ru`, `zaporizhzhia.gov.ru` or `kherson.gov.ru` for places with countryCodes exactly `["UA"]` in Crimea, Sevastopol, Donetsk, Luhansk, Zaporizhzhia or Kherson regions; Ukrainian `.gov.ua`/`.ua` sites are never touched.
Orphan records (2026-12-21): `details_blocklist.apply` also drops records of ids that are not active catalog places (aliased-away or retired).
Tiny areas (2026-12-20): `details_blocklist.apply` also drops any `areaSquareKm` under 0.05 for every record, so serial parts added by `details_for_new.py` (30 building-sized areas) stay out after a rebuild, matching the rule `apply_facts.py` already had.

## Serial multi-country nominations (`Scripts/serial_parts.py`)
Owner decision 2026-12-20: serial cultural/industrial nominations over several countries are split into parts; nature and transboundary single areas stay one place.
`python3 Scripts/serial_parts.py --freeze` (network, Wikidata CC0, cached) finds the parts of the 14 umbrellas (`SERIES`: P527 of the umbrella or P361 of the part; coordinates, an
English label and exactly one P17 country with an ISO code required; parts with no sitelink are skipped unless the series would keep fewer than 3; two items of one site within
1 km keep the one with more sitelinks; identical names in a series and country get the located-in place appended) and freezes at most 15 per series in
`Scripts/serial_parts_selected.json` (hand-editable). Rebuilds are offline: `owner_landmarks.collect` merges the frozen parts into its entries (NEW places get the series subtype and the
`unesco` tag, existing places only the tag; ids never change), and `build_catalog` writes `"umbrella": true` on the 14 umbrella ids (`serial_parts.umbrella_ids()`).
`Q846901` is an alias of `Q98769058` (overrides.json `aliases`). Frozen 2026-12-20: 105 selected parts (8 already in the catalog), 97 new places on the 14 umbrellas. Parts need an opinion batch (`Scripts/opinions/claude-sonnet`), no override, no art.
