# Roampass architecture

## Concept
A global passport: the user marks national parks, regional (state/provincial) parks, other protected areas and landmarks as visited, and collects a stamp and a sticker for each. The catalog ships inside the app; only the user's own visits live in iCloud, so deleting the app loses nothing.

## Layout (same shape as Tomarium / Gameography)
- `Roampass/Core/`: plain Swift, no SwiftUI, no SwiftData. Compiled by the app target and by `Package.swift` (target `RoampassCore`, tests in `Tests/RoampassCoreTests/`).
- `Roampass/Store/`: SwiftData models + CloudKit container, mapping to Core value types. App target only.
- `Roampass/UI/`: SwiftUI screens, `StickerArt`, `StampView`, `Theme`.
- `Art/places/`: original postcard PNGs, bundled as one folder resource by the project generator.
- `Roampass/Resources/`: assets, `PrivacyInfo.xcprivacy`, `catalog.json` (bundled, read-only).
- `Scripts/`: `generate_project.py` (Xcode project), `build_catalog.py` (catalog from open data), `check.sh` (tests; `--build` adds a simulator build).

## Places and categories
Core types: `Place`, `PlaceKind`, `CountryProfile`, `Scope`.

`PlaceKind` is a tier, not a US term:

| Kind | Dashboard group | Meaning |
| --- | --- | --- |
| `national` | National Parks | national-level parks (US National Parks; Japan, Kenya, … national parks) |
| `regional` | Regional Parks | one level below the country: US State Parks, Canadian provincial parks, German Landschaftsparks … |
| `protected` | Nature & Protected Areas | everything protected that is neither of the above: national forests, monuments, seashores, wilderness, reserves, sanctuaries |
| `landmark` | Landmarks | sights: UNESCO sites, monuments, towers, bridges, ruins |

`Place.subtype` keeps the local term (`national_forest`, `state_park`, `world_heritage`, …) for display. `CountryProfile` (in the catalog) gives per-country labels (`regionalLabel` = "State Parks" for US, "Provincial Parks" for CA) and `hasNationalParks`. A group with zero places in the current scope is hidden. A country with no national parks simply shows no National group: its reserves go to `protected`.

`Place.region` (optional, JSON `region`: state / province / canton), `Place.regions` (JSON `regions`, default empty, encoded only when non-empty: every first-level region of a place spanning several), computed `Place.allRegions` (`regions` if non-empty, else `[region]`, else empty) and `Place.popularity` (JSON `pop`, default 0) are optional catalog keys; old catalogs decode. Search (`Catalog.places` `query`) matches the folded name or any folded element of `allRegions` (stored joined by 0x1F in one byte buffer, so a query never matches across two regions). `Catalog.popular(in:homeCountry:kind:limit:excluding:)` returns non-retired places by popularity desc, then folded name, then id, with the same scope / kind rules as `places`; the index keeps a popularity-sorted position array for it.

Featured places: `Place.isFeatured` (JSON `feat`; absent = true, written only when false) marks the places shown in browse lists and counted in progress. Non-featured places stay in the catalog and in search (`places(..., featuredOnly: false)`, the default); `places` / `groups` with `featuredOnly: true` and `popular` use featured places only. `Progress.summary` totals and per-kind totals count featured places only, and kinds without featured places are not listed; visits to non-featured places (distinct, in scope, not retired) are `extraVisited` and not in `visited`. `Scripts/apply_featured.py` writes the flag into `catalog.json`.

Passport booklet (`PassportPages.build(visits:catalog:)`): unlocks at `PassportPages.unlockThreshold` = 1 distinct visited non-retired catalog place (`remainingToUnlock = max(0, threshold - visited)`; locked = no pages). Pages hold up to 6 stamps of one country (a place goes to its first country code), split into numbered pages per country. Countries are ordered by their earliest dated visit (countries with only undated visits last, then by code); stamps by visit date (undated last), then folded name, then id. Duplicate visits of a place count once, using the earliest dated one. No scope: all countries are shown.

Map (`Catalog.mapItems(in:cellSize:kinds:featuredOnly:visited:)`, used by the Map tab): non-retired places inside a `MapBounds` (min > max longitude wraps the antimeridian) become `MapItem`s. With `cellSize` > 0 places are grouped on a fixed grid (`floor(coord / cellSize)`, independent of the box; ids `cluster:<ix>:<iy>`, so a cluster keeps its id while the box moves and only counts members inside the box); a one-member cell is a plain pin (`placeID == id`). A cluster sits at the mean of its members, its kind is the most frequent member kind (ties: declaration order), `visitedCount` counts visited members. `cellSize` <= 0 gives no clustering. Results are sorted by (latitude, longitude, id); an empty `kinds` set gives none. The index (places sorted by latitude in flat arrays) is built lazily once and is thread-safe. `Catalog.mapExtent(of:)` is the plain min/max box of the given non-retired places (nil when none).

Milestones (`VisitMilestones.after(marking:visitedBefore:catalog:)`): after the user marks a place, Core returns the captions it earned, in order: `firstStampEver`, `newCountry(code, ordinal)` (the marked place's first country code is not covered by any known non-retired visited place, which covers all its codes; the ordinal counts distinct first codes after marking) and `placeCount(n)` at 5, 10, 25, 50, 100, 250, 500, 1000 distinct places. Unknown and retired places are ignored. The UI shows the captions for a few seconds; nothing is stored.

Generic artwork (`Climate.swift`): `Climate` (polar, boreal, temperate, subtropical, tropical) comes from absolute latitude (<23 tropical, <35 subtropical, <50 temperate, <66 boreal, else polar; NaN temperate, out-of-range polar); `Place.climate` uses it. Files are named `<biome>_<climate>_<NN>.png|heic` (`GenericArtName.parse`, variant 1...99). `GenericArtChoice.pick` maps the catalog biome to an art category (river/waterfall to canyon, grassland/savanna to plains, island/beach to coast; cave, historic and monument map to themselves; unknown biomes have none), uses the exact climate if it has variants, else the nearest available climate (ties go to the one nearer temperate; wanted temperate with equidistant neighbours picks the colder). The variant is `list[fnv1a64(placeID UTF-8) % count]`, so a place always shows the same picture.

Place IDs are stable strings: `wd:Q…` (Wikidata QID) when available, otherwise `tsp:<slug>` assigned once and never reused. The catalog builder must keep IDs stable between releases; a removed place keeps a tombstone entry (`retired: true`) so old visits still resolve.

## Scope (Home / Global)
`Scope { home, global }`. One Core function `Catalog.places(in scope:, homeCountry:)` is the only place that filters by country. Home = places whose `countryCode == homeCountry` (places spanning countries list all codes in `countryCodes`; home matches any). Every screen takes the scope from one shared setting (the switcher at the top of Home, Explore and My Passport; changing it in one changes the others). `homeCountry` is stored in iCloud (`NSUbiquitousKeyValueStore`, last writer wins) with the device region as the first-launch default.

## User data and CloudKit
The only CloudKit call outside SwiftData sync is `CKContainer.accountStatus()`, read in Settings to explain the iCloud message; it concerns the user's own iCloud and sends no app data. If CloudKit cannot start, `PersistenceSetup.fallbackReason` records why and Settings shows it as a caption. CloudKit is gated on `ubiquityIdentityToken` only (not the iCloud Drive ubiquity-container API, since the app declares only the CloudKit service).

SwiftData with `ModelConfiguration(cloudKitDatabase: .private("iCloud.com.jagermesh.roampass"))`. Constraints this imposes, enforced for every model: no `@Attribute(.unique)`, every property optional or with a default, relationships optional. Models:

- `VisitEntity`: `id: UUID`, `placeID: String`, `visitedAt: Date?` (nil = "date unknown"), `note: String`, `inscription: String` (legacy stamp text, preserved in storage; empty = none; not displayed by the round Passport stamp), `stampSeed: Int` (chosen once at creation so the stamp looks the same on every device), `createdAt`, `updatedAt`.
- Photos are a later feature (use `.externalStorage`); not in v1.

Core mirrors this as `Visit` (value type) so logic is testable without SwiftData.

**Conflicts.** CloudKit gives last-writer-wins per record; we do not hand-resolve. Because uniqueness cannot be enforced, two devices can create two visits for one place. Core's `VisitResolver` collapses duplicates on read: group by `placeID`, keep the visit with the earliest `createdAt` as primary, take the earliest non-nil `visitedAt`, the longest non-empty `note` and `inscription` (ties: latest `updatedAt`). The store may delete the non-primary duplicates afterwards. "Mark as not visited" deletes all visits of that place. A visit whose `placeID` is not in the catalog is kept and shown as "Unknown place (update the app)", never deleted.

Production note: the CloudKit schema must be deployed to Production in the CloudKit Dashboard before App Store release. A SwiftData model change after release is a migration: stop and ask the user (AGENTS.md trigger a).

## Stamps and stickers
See `docs/art-style.md`. A collected Passport stamp is a code-drawn round `VisaStamp`, with country-stable ink and rotation varied by stable place ID and `stampSeed`. The legacy template model remains available to the separate standalone frame kit. A postcard and die-cut sticker share our original finite-resolution AI-generated bundled PNG artwork when available, loaded by stable place ID and known aliases; otherwise they use scalable native vector artwork. Dedicated fallback scenes are registered by stable place ID for the 64 US national parks, including known aliases and parks absent from some catalog releases; all other places use complete deterministic biome illustrations. Visited and unvisited postcards both remain full color. A visited checkmark is separate from the artwork. Round stamps render transparent ink over passport paper, fit the place name and location to arcs (shortening only the rendered label if necessary), and center a date or biome engraving. This does not alter stored visit data. Native vector fallback and stamp renderers are scale-independent; PNG originals retain their finite-resolution source files for possible future printing. No print export or ordering functionality is implemented.

## Monetization seam (stub only)
Core has `Entitlements` with `isAvailable(_ feature: ProFeature) -> Bool`. v1 returns `false` for all Pro features (`friendFeed`, `printedBook`, `stickerPrints`, `extraStampThemes`). A `ProPreviewView` lists what Pro will offer and a button labeled "Subscribe" that shows "Not available yet". No StoreKit code, no purchase flow, no product IDs yet. Reaching the preview: Settings and a small banner on Dashboard.

## Catalog sources and licensing
Primary: Wikidata (CC0) via SPARQL in `Scripts/build_catalog.py`, filtered by instance-of (national park, state park, national forest, national monument, nature reserve, World Heritage Site, a sitelink-count threshold for landmarks). US federal/state park lists may add NPS / PAD-US public-domain data. Do not import OpenStreetMap data (ODbL attribution obligations) or scrape sites. Names may be localized; coordinates rounded to 4 decimals. The builder writes `catalog.json` and a report of counts per country and kind; tests check invariants (unique IDs, ISO country codes, valid kinds, coordinate ranges, retired tombstones).

## Home, Explore, Passport and Settings
Home: scope switcher, compact scoped statistics, recently collected full-width postcards, a category directory with scoped progress, and suggested unvisited places. Explore: shared scope switcher, search, category chips (All / National / Regional / Nature / Landmarks), and the same vertical single-column, full-width artwork cards as Home and category screens. My Passport: all resolved visits grouped into country pages, with two columns of round earned stamps; tapping opens a place. Listing cards and the Map card carry a blur "Mark as visited" button that morphs into an inline Yes / No confirmation before marking (the place page marks directly and removes through a confirmation bar). Place detail: a full-bleed postcard, collected sticker when visited, Visit / Unvisit, date, note, map link. The legacy stored inscription is not edited on this screen or displayed on the round Passport stamp. Stamps are displayed in My Passport. Settings retains preferences, other visits, and the Pro preview.
