# Trailstamp architecture

## Concept
A global passport: the user marks national parks, regional (state/provincial) parks, other protected areas and landmarks as visited, and collects a stamp and a sticker for each. The catalog ships inside the app; only the user's own visits live in iCloud, so deleting the app loses nothing.

## Layout (same shape as Tomarium / Gameography)
- `Trailstamp/Core/`: plain Swift, no SwiftUI, no SwiftData. Compiled by the app target and by `Package.swift` (target `TrailstampCore`, tests in `Tests/TrailstampCoreTests/`).
- `Trailstamp/Store/`: SwiftData models + CloudKit container, mapping to Core value types. App target only.
- `Trailstamp/UI/`: SwiftUI screens, `StickerArt`, `StampView`, `Theme`.
- `Trailstamp/Resources/`: assets, `PrivacyInfo.xcprivacy`, `catalog.json` (bundled, read-only).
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

Place IDs are stable strings: `wd:Q…` (Wikidata QID) when available, otherwise `tsp:<slug>` assigned once and never reused. The catalog builder must keep IDs stable between releases; a removed place keeps a tombstone entry (`retired: true`) so old visits still resolve.

## Scope (Home / Global)
`Scope { home, global }`. One Core function `Catalog.places(in scope:, homeCountry:)` is the only place that filters by country. Home = places whose `countryCode == homeCountry` (places spanning countries list all codes in `countryCodes`; home matches any). Every screen takes the scope from one shared setting (the switcher at the top of Dashboard and Search; changing it in one changes the other). `homeCountry` is stored in iCloud (`NSUbiquitousKeyValueStore`, last writer wins) with the device region as the first-launch default.

## User data and CloudKit
SwiftData with `ModelConfiguration(cloudKitDatabase: .private("iCloud.com.jagermesh.trailstamp"))`. Constraints this imposes, enforced for every model: no `@Attribute(.unique)`, every property optional or with a default, relationships optional. Models:

- `VisitEntity`: `id: UUID`, `placeID: String`, `visitedAt: Date?` (nil = "date unknown"), `note: String`, `inscription: String` (short text the user adds to the stamp; empty = none), `stampSeed: Int` (chosen once at creation so the stamp looks the same on every device), `createdAt`, `updatedAt`.
- Photos are a later feature (use `.externalStorage`); not in v1.

Core mirrors this as `Visit` (value type) so logic is testable without SwiftData.

**Conflicts.** CloudKit gives last-writer-wins per record; we do not hand-resolve. Because uniqueness cannot be enforced, two devices can create two visits for one place. Core's `VisitResolver` collapses duplicates on read: group by `placeID`, keep the visit with the earliest `createdAt` as primary, take the earliest non-nil `visitedAt`, the longest non-empty `note` and `inscription` (ties: latest `updatedAt`). The store may delete the non-primary duplicates afterwards. "Mark as not visited" deletes all visits of that place. A visit whose `placeID` is not in the catalog is kept and shown as "Unknown place (update the app)", never deleted.

Production note: the CloudKit schema must be deployed to Production in the CloudKit Dashboard before App Store release. A SwiftData model change after release is a migration: stop and ask the user (AGENTS.md trigger a).

## Stamps and stickers
See `docs/art-style.md`. A stamp is a template shape x ink color x text, rendered by code, varied by `stampSeed`. A sticker is code-drawn art chosen by the place's biome (and, later, hand-drawn per iconic place in the same grammar). Stickers appear in Search rows, on the Place detail page and in the Dashboard grid (collected = full color, not collected = outlined silhouette).

## Monetization seam (stub only)
Core has `Entitlements` with `isAvailable(_ feature: ProFeature) -> Bool`. v1 returns `false` for all Pro features (`friendFeed`, `printedBook`, `stickerPrints`, `extraStampThemes`). A `ProPreviewView` lists what Pro will offer and a button labeled "Subscribe" that shows "Not available yet". No StoreKit code, no purchase flow, no product IDs yet. Reaching the preview: Settings and a small banner on Dashboard.

## Catalog sources and licensing
Primary: Wikidata (CC0) via SPARQL in `Scripts/build_catalog.py`, filtered by instance-of (national park, state park, national forest, national monument, nature reserve, World Heritage Site, a sitelink-count threshold for landmarks). US federal/state park lists may add NPS / PAD-US public-domain data. Do not import OpenStreetMap data (ODbL attribution obligations) or scrape sites. Names may be localized; coordinates rounded to 4 decimals. The builder writes `catalog.json` and a report of counts per country and kind; tests check invariants (unique IDs, ISO country codes, valid kinds, coordinate ranges, retired tombstones).

## Dashboard and Search
Dashboard: scope switcher, a summary (visited / total in scope), one section per non-empty kind with progress and a grid of stickers/stamps, tap opens Place detail. Search: scope switcher, text field, category chips (All / National / Regional / Nature / Landmarks), rows with sticker, name, country and a visited check. Place detail: large sticker, the stamp when visited, Visit / Unvisit, date, note, inscription, map link.
