# Plan: one bundled SQLite database (2026-12-22)

Owner decision: catalog, details and the contextual ratings (RPS) live in ONE SQLite database, in tables. Plan only, nothing is built. Source: read-only review of the code.

## Facts
- `catalog.json`: 7.9 MB, 22,634 places, 216 countries, 59 aliases. Decoded whole at launch (`Store/CatalogLoader.swift:22`, `Catalog.decode(from:)`); `Catalog.init` builds the in-memory `CatalogLookup` (folded-name buffers for search, group lists, ordered-list cache).
- `details.sqlite`: 20 MB (git LFS), tables `meta(key, value)` and `details(id PK, json)`, 22,513 rows. Already opened read-only through `import SQLite3` in `Core/DetailsCatalog.swift` (`SQLiteDetailsStore`), builds in the SwiftPM target `RoampassCore` on iOS 17 / macOS 14.
- Art is NOT in the catalog (HEIC/PNG files plus `styles.json`): not touched.
- `geo.json` (2.4 MB), `outlines.json` (0.4 MB), `stories.json` (17 KB) are separate files.

## 1. Schema (file `roampass.sqlite`, schema 2)
- `meta(key PK, value)`: schema, built, catalogVersion, ratings_version, counts.
- `places` (WITHOUT ROWID, PK id): name, name_fold, kind, subtype, biome, lat, lon, pop, city, country (primary), feat, ai_featured, ai_rating, ai_confidence, ai_review, retired, umbrella, country_only; rare arrays (regions, regionCountries, films, filmYears, `ai` opinions) stay JSON text in `extra`. Indexes (retired, umbrella), (country).
- `place_country(place_id, country, ord)` PK (country, place_id); `place_interest(place_id, interest, ord)` PK (interest, place_id).
- `countries(code PK, name, regional_label, has_national_parks)`; `aliases(dropped_id PK, kept_id)`. Retired places and umbrellas stay flags on `places` (tombstones keep their id).
- `rps(scope, country, grp, place_id, score)` WITHOUT ROWID, PK (scope, country, grp, score DESC, place_id); scope 0 global, 1 country, 2 group, 3 country+group; unused keys ''. About 70k rows, 2-3 MB. Query `WHERE scope=? AND country=? AND grp=? ORDER BY score DESC` is a pure index scan. Unknown = no row, never 0.
- `details(place_id PK, json)`: PlaceDetails JSON kept unchanged (deep, versioned, own tests).

## 2. What reads the files today
- Swift: `Store/CatalogLoader.swift`, `Store/DetailsLoader.swift`, `Core/Catalog.swift` (`decode(from:)` stays for tests; add `init(database:)`), `Core/CatalogLookup.swift` (keep the in-memory index), `Core/DetailsCatalog.swift` (generalise to a shared database handle), `Core/Place.swift` (row init), `Core/CheckInAreas.swift`.
- Build: `Scripts/generate_project.py` (resource keys), `.gitattributes` (LFS rule for the new file), `Scripts/check.sh` (optional integrity check).
- Scripts: 42 Python files touch catalog.json or details.sqlite, most read and rewrite catalog.json. Plan: one module `Scripts/catalog_db.py` (`load_places()` / `save_places()`); real changes only in `build_catalog.py`, `build_details.py`, `details_store.py`.
- Tests: 9 files read the real files (CatalogDataTests, CatalogHistoricalDataTests, CatalogMultiRegionTests, CatalogQualityTests, CatalogRegionDataTests, FeaturedDataTests, CheckInAreaTests, DetailsDataTests, DetailsSQLiteTests); about 35 files build a Catalog from JSON. Keep `Catalog.decode(from:)` so those stay unchanged.

## 3. Risks
- Launch time: the in-memory index build dominates and stays; measure before and after.
- User data is untouched (visits refer to ids only). Aliases and retired tombstones must be copied exactly; a check asserts same ids, counts and decoded places, JSON vs database.
- One ~30 MB binary replaces a 7.9 MB text file: LFS needed, no readable diffs. Keep a text export for review.
- Scope/umbrella/Russia rules stay in the single Core function; SQL only orders.

## 4. Stages (tests green at each)
1. Scripts only (small): `catalog_db.py` builds the database from catalog.json + details.sqlite, verifies counts and round trip.
2. Core, tests first (medium): database handle, `Catalog.init(database:)`; tests: database Catalog equals JSON Catalog on real data; corrupt / missing / wrong-schema cases.
3. Core, tests first (small): details from the combined file.
4. Store (small): loaders, `generate_project.py`, `.gitattributes`; app builds; check launch time.
5. Scripts (medium): move the 42 scripts to `catalog_db.py`; then drop catalog.json and old details.sqlite.
6. Ratings, tests first (medium): `rps` table, Core store with the four queries; EXPLAIN shows no sort step; needs the rating session's output (format: place_id, scope, key, score).
7. Explore, tests first (medium): order by rps, remove featured-first from `orderedShown`; Featured stays only for map and progress badges.
8. In scope (owner, 2026-12-22): geo, outlines and stories move into the database too (tables keyed by place id; readers `GeoBoundaries`, `OutlineArt`, `StoryIndex` change; BadgeArt/RankArt styles.json stay files). Runs after stages 2-4, tests first for the Core readers.

## 5. Open questions for the owner
1. Geo / outlines / stories: DECIDED, they move too (stage 8).
2. Rating column: score only, or also a stored rank?
3. Keep a text export (JSON or SQL dump) in git for review?
4. File name: keep `details.sqlite` or new `roampass.sqlite`?
5. Keep `Catalog.decode(from:)` (JSON) for tests and tools? (recommended yes)

## Progress
- Stage 1 (scripts): done, `Scripts/catalog_db.py` build / verify / export.
- Stage 2 (catalog from the database): done, `Catalog(databaseAt:)`; the `rps` table fills `Place.rps`.
- Stage 3 (details from the combined file): done 2026-12-22, `SQLiteDetailsStore(combinedDatabaseAt:)` and `DetailsCatalog(combinedDatabaseURL:)` (schema 2, table `details(place_id, json)`); the schema 1 path is unchanged.
- Stage 4 (app switch): done 2026-12-22. `CatalogLoader` and `DetailsLoader` read `Roampass/Resources/roampass.sqlite`; `generate_project.py` bundles it instead of `catalog.json` and `details.sqlite` (both stay on disk); `.gitattributes` has the LFS rule; `Scripts/build_app_db.py` builds the file (catalog + details + `rps` import + verify). Not yet: stage 5 (scripts still write `catalog.json`; after any change to it re-run `build_app_db.py`), stage 6 (Explore ordering by `rps`), stage 7, stage 8 (geo, outlines, stories stay files).
- Stage 5 (scripts): done 2026-12-23, `Scripts/catalog_io.py` (`load_catalog`, `load_places`, `load_build_input`, `serialize`, `save_catalog`, `refresh_db`). READ-only scripts (about 40: reports, probes, audits, `rating/`, `opinions/`, `film/`, `build_details.py`, `build_stories.py`, `build_geo.py`, `sync_art_overrides.py`, ...) read from `roampass.sqlite`; the writers (`build_catalog.py`, `apply_featured.py`, `apply_opinions.py`, `apply_catalog_fixes.py`, `city_for_places.py`, `region_countries.py`) still read `catalog.json` (key order of places is not stored in the database, so a DB read would change the written bytes) and write it through `save_catalog`, which refreshes the database with `build_app_db.py` after a change. `catalog.json` and `details.sqlite` stay on disk (deleting them is the owner's call). Left on `catalog.json` by design: `rating/*` and `opinions/snapshot.py` defaults (outputs pin its SHA-256; they take a `roampass.sqlite` path via `--catalog`), `build_catalog.py` previous-state reads, `serial_parts.py` and `audit_resolve.py` (frozen lists, `--catalog=` base), `featured_lib.py` (input of `apply_featured.py`).
- Stage 8 (geo, outlines, stories): done 2026-12-23 (tests first: `BundledDataTablesTests.swift`). `roampass.sqlite` (schema stays 2, additive) has the tables `geo` (572), `stories` (73 rows, 72 places), `outlines` (270: 193 + 6 + 71) and the meta rows `outlines_version` / `outlines_quant`, written by the one `build_app_db.py` build from `geo.json`, `stories.json`, `outlines.json` (a row the readers would skip fails the build; `catalog_db.py verify` compares the tables with the files). Core: `GeoBoundaries(databaseAt:)`, `StoryIndex(databaseAt:)`, `OutlineGeometry(databaseAt:)` share the read-only immutable open of `Catalog(databaseAt:)`; `OutlineShape` / `OutlineGeometry` moved to `Core/OutlineGeometry.swift`. `CheckInService`, `StoryLoader` and `OutlineGeometry.load` read the database; `generate_project.py` no longer bundles the three JSON files (they stay on disk; deleting them is the owner's call; BadgeArt / RankArt `styles.json` stay files).
- Review tails of stages 5 and 8: done 2026-12-23. Every writer of `geo.json`, `stories.json`, `outlines.json` and `details.sqlite` ends with `catalog_io.refresh_after(...)` (one notice line, a failed refresh only warns); `catalog_io` warns once per process when any of the five inputs is newer than the database and differs by content (new additive meta rows `catalog_sha256`, `details_sha256`, `geo_sha256`, `stories_sha256`, `outlines_sha256`, schema stays 2; mtime fallback when a row is missing); `catalog_db.py verify` derives all expected counts from the files; `save_catalog` closes its file; `prune_retired_details.py` writes `details.sqlite.bak-YYYYMMDD` first.
