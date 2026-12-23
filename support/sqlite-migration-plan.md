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
