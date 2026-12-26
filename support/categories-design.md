# One attribute: Category (design, 2026-12-23)

> **Implemented 2026-12-23** (all steps, owner decisions D1-D14 accepted). The old pair API, `hasBaseGroup`, the `PlaceGroup` / `Interest` typealiases and the old Core overloads are removed; the live description is `docs/architecture.md`, "Categories". Kept for tests that still use them: `Place.group`, `Place.interest`, `Category.interest`. This file is the historical design (sections 1 and 3 describe the code BEFORE the change).

Owner request: "base groups must not exist: one attribute, category/interest; an object may belong to several categories. A simple, clear, clean structure before launch." Design only: no code, tests, data or git were touched. Owner questions are in section 4 and are NOT decided here.

Owner remarks recorded in the session (background for section 4): a visit never depends on rating (visiting a country, state, province etc. gives a visit to any place of any rating); category PROGRESS counts only rated places (`isFeatured`, RPS >= 7), with a visited place always counted on both sides (already how `Progress.summary` works).

## 1. Current model (10 lines)

1. Two concepts share one enum: `PlaceGroup` (24 raw values) = 5 base groups + 19 interest groups (`Place.swift:10-37`); `Interest` (19 cases, same raw values as the interest groups, `Place.swift:41-49`) is the stored form.
2. Base group is DERIVED, never stored: `Place.baseGroup` from `kind` + `subtype` (`Place.swift:95-106`); `hasBaseGroup` is false for subtype city / capital / airport (`Place.swift:68`).
3. Interests are STORED per place: `Place.interests: [Interest]` (catalog DB table `place_interest`, `CatalogDatabase.swift:147,229`; JSON key `interests`). `rps` rows are keyed by `PlaceGroup` raw value for BOTH kinds (`CatalogDatabase.swift:182-186`).
4. Membership: `Place.groups(enabled:hiddenBase:)` = base group only if `isFeatured && hasBaseGroup && !hiddenBase`, plus every ENABLED interest regardless of `isFeatured` (`Place.swift:72-77`). `isShown` has the same asymmetry (`Place.swift:84-93`).
5. So the featured flag gates base groups but not interests on the map, in `featuredCount`, `Place.groups` and Journey chips (`CatalogLookup.swift:279-292,387-402`; `PlaceMapView.swift:383,409`). Explore lists/chips (`categoryPlaces`, `restOfPlaces`) ignore the flag for both (`Catalog.swift:388-410`, `CatalogLookup.swift:296-312`).
6. Settings stores ONE string, `enabledGroups` (comma-separated `PlaceGroup` raw values; iCloud key-value store + UserDefaults, `AppSettings.swift:36,70,111-124`). `interests` and `hiddenBase` are computed from it (`AppSettings.swift:43-46`): `hiddenBase = baseGroups - enabled`. Default on: nationalParks, landmarks, cities. Legacy "worldHeritage" is read as `unesco` (`AppSettings.swift:98`).
7. Every Core query takes the pair `interests:` + `hiddenBase:` (about 25 signatures: `Catalog.swift:152-229,388-399`, `CatalogLookup.swift`, cache keys `BucketKey`, `CategoryListCache.Key`), though `Progress.summary`, `Awards.compute`, `ActivityJournal.build` ignore both (only `.regionalCities` in `interests` switches the Cities layer, `Progress.swift:41-46`).
8. Progress merges them already: `Place.progressGroups(citiesLayer:)` = base group (if any) + award interests + regionalCities if layer on (`Progress.swift:85-92`); denominators use `isFeatured`, visited places always join (`Progress.swift:35-38`, `Catalog.swift:282-306`).
9. Awards: `interest.<raw>.N/.all` for the 18 `Interest.awardInterests`; `firsts.<base raw>` + `firsts.worldHeritage` (= unesco) are base-group based; Curiosity = `PlaceGroup.curiosityGroups` (5 base + 18 = 23) (`Awards.swift:182-232,335-347`, `Place.swift:22-25`). Remembered completions (`CompletionLedger`) store award ids only.
10. Known inconsistencies: Journey chips / share card call `groups(enabled: all, hiddenBase: [])`, so a visited NON-featured national park gets no base chip but a non-featured castle gets its interest chip (`DashboardSnapshot.swift:88-89`, `PlaceShareAction.swift:125`, `OnboardingView.swift:391`); `hiddenBase` only matters for featured-only queries (typed search ignores it); `Place.group` falls back to `.landmarks` for cities for display.

## 2. Proposed unified model

### 2.1 Types (no data change)

- ONE concept: `enum Category: String` (working name; alternative `Topic`). Exactly the 24 current raw values in the current declaration order, so `rps` rows, `enabledGroups`, `firsts.*`, `interest.*`, theme and art keyed by raw value stay valid. Migration trick: `typealias PlaceGroup = Category` and `typealias Interest = Category` while code moves, removed at the end.
- Properties on `Category` (all derived, no storage): `isDerivedFromKind` (the 5 former base groups; replaces `baseGroups`), `hasAwards` (23, false only for `regionalCities`; replaces `Interest.awardInterests`), `curiosity` set (= `hasAwards`, 23; replaces `curiosityGroups`), `title`, `symbol`, `footnote` (already on `PlaceGroup`, `Theme.swift:267`).
- `Place.categories: [Category]` (pure membership, canonical = `Category.allCases` order): `[kind/subtype category if the place has one] + decoded interests`. No flags, no settings, no featured test inside it. City / capital / airport: no kind-derived category (as `hasBaseGroup == false` today). Catalog JSON, `roampass.sqlite` (`place_interest`, `rps`) and CloudKit are NOT touched; the decoded `interests` list becomes the stored part of `categories` (the field name `interests` stays as the JSON/DB key only).
- `Place.primaryCategory(enabled:)` replaces `group(enabled:)` / `group` for labels, tint, map pin: first enabled specific (interest) category, else the kind-derived one, else nil (today `.landmarks` fallback for cities, display only; see D9).

### 2.2 ONE visibility rule

`visible(place, enabled) = place.categories ∩ enabled != empty` (`Place.isShown(in:)`), and the category rows/chips of a place are `place.categories ∩ enabled` (`Place.categories(in:)`). The set `enabled: Set<Category>` is passed as ONE parameter everywhere (replaces `interests:` + `hiddenBase:`). Whether the featured flag additionally narrows ONE specific surface (map pool, chip counts, popular) is an owner decision (D1-D3); whatever is chosen is a single `Bool`/option applied to every category identically, never per category type. Progress and awards stay independent of `enabled` (as documented today) except the Cities layer (`regionalCities`), see 2.4.

### 2.3 How the former base groups and regionalCities fit

- Nothing special remains: the five former base groups are ordinary categories whose membership is computed from kind/subtype rather than read from `place_interest`. `hiddenBase` disappears from every API; "hidden" simply means "not in `enabled`".
- `regionalCities`: an ordinary category flagged `hasAwards == false`: off by default, no award series, not in Curiosity, progress ring only while enabled (today's rule via `layer`), `popular` still ignores it (today `Catalog.swift:196-200`).
- Firsts: keep the six fixed ids (`firsts.nationalParks`, `.stateAndRegionalParks`, `.natureReserves`, `.worldHeritage` (= unesco), `.historicSites`, `.landmarks`), driven by a static list `Category.firstsOrder`, not by "is a base group". No new `firsts.*` ids.

### 2.4 Stored keys read / written, schema

| Key | Store | Today | After |
| --- | --- | --- | --- |
| `enabledGroups` | iCloud key-value + UserDefaults (NOT SwiftData/CloudKit schema) | read/write comma list of `PlaceGroup` raw values, "worldHeritage" read as `unesco` | UNCHANGED format and key; read as `Set<Category>`; unknown raw values dropped as today; written in `Category.allCases` order |
| `interests` (old) | key-value | ignored | still ignored |
| `homeCountry`, `scopeChoice`, `scope`, `recentCountries`, badge style key | key-value / UserDefaults | | untouched |
| completions ledger (award ids) | `CompletionLedger` | `countries.all`, `continents.all`, `curiosity.all`, `interest.<raw>.all` | untouched; ids stay (see 2.5) |
| `Visit` / `VisitEntity` | SwiftData + CloudKit | place id, dates, check-in | untouched (never held a group) |

No new key, no removed key, no schema change, so no CloudKit Console re-deploy. `hiddenBase` was never stored (derived), so nothing to migrate: a user who switched Historic sites off keeps it off because it is simply absent from `enabledGroups`.

### 2.5 Ids that must stay stable

`firsts.<raw>` (six, incl. `firsts.worldHeritage`), `interest.<raw>.<N>` and `.all` for the 18 award categories (thresholds `Awards.swift` unchanged), `curiosity.all`, `curiosity.next`, `countries.*`, `continents.*`, `places.*`, `checkins.*`, `supporter.trailCompanion`, collection ids. `BadgeArt.interestParts` parses the `interest.<raw>.N` id (`BadgeArt.swift:142`) and `AwardsView.swift:482-517` maps firsts / interest suffixes to `PlaceGroup` raw values: both keep working because raw values are unchanged. Curiosity stays 23 (so `curiosity.all` is not invalidated).

### 2.6 Settings UI

> DONE 2026-12-23: the word "Categories" is used in the app (Settings section, buttons, Journey "Top categories", share card caption).

The "Interests" card (`SettingsView.swift:131-163`) already lists all 24 groups alphabetically with one toggle each, Select all, Reset to defaults: structurally it is already the unified model. Change = copy only (section title, "Select all interests", "Reset interests to defaults", footnote) once the owner picks the user-facing word (D6); no layout change. `AppSettings`: `enabledGroups` -> `enabledCategories` (key string stays `"enabledGroups"`), delete computed `interests` and `hiddenBase`.

## 3. Migration / compat table

### 3.1 Core API (old -> new)

| Old | New |
| --- | --- |
| `PlaceGroup`, `Interest` | `Category` (typealiases during migration) |
| `PlaceGroup.interest`, `Interest.group` (`Theme.swift:384`) | removed (identity) |
| `PlaceGroup.baseGroups` | `Category.kindDerived` (used only by firsts order / docs) |
| `PlaceGroup.curiosityGroups`, `Interest.awardInterests` | `Category.awarded` (23 / 18+5 split no longer needed; Awards loop skips the 5 for `interest.*` series via `isKindDerived`) |
| `PlaceGroup.groups(enabling:)`, `groups(enabling:hiddenBase:)` | `Category.ordered(_ enabled:)` |
| `Place.group` (`Place.swift:56`) | `Place.primaryCategory(enabled:)` / `categories.first` |
| `Place.group(enabled:)` | `Place.primaryCategory(enabled:)` |
| `Place.hasBaseGroup` | removed (`categories` lacks the kind-derived entry) |
| `Place.groups(enabled:hiddenBase:)` | `Place.categories(in:)` |
| `Place.isShown(enabled:)`, `isShown(enabled:hiddenBase:)` | `Place.isShown(in:)` |
| `Place.progressGroups(citiesLayer:)` | `Place.progressCategories(citiesLayer:)` (same logic on `categories`) |
| `Place.interests`, `interest`, `canonical(_:)` | `Place.categories` (+ decode key `interests` kept) |
| `Catalog.places(kind:…interests:hiddenBase:)` / `places(group:…)` | same names, `enabled: Set<Category>` replaces the pair |
| `Catalog.featuredCount(group:)`, `featuredCount(kind:)` | `enabled:` (semantics per D1-D3) |
| `Catalog.popular(… interests:hiddenBase:)` | `enabled:` (still strips `regionalCities`) |
| `Catalog.restOfPlaces(… interests:hiddenBase:)` | `enabled:` |
| `Catalog.categoryPlaces(group:)`, `(groups:)` | `enabled:`; the "base group switched off gives []" filter (`Catalog.swift:401`) becomes `groups ∩ enabled` |
| `Catalog.interestTotals(visitedIDs:)` | `categoryTotals` (same counts; today awarded categories only: keep 18) |
| `Catalog.progressTotals`, `ProgressCache.progress/interestTotals` | unchanged logic, type rename |
| `Catalog.groups(in:featuredOnly:visitedIDs:)` (returns kinds) | rename `kinds(in:…)` (optional cleanup, name collision) |
| `CatalogLookup` `bucket(kind:)`, `bucket(group:)`, `count`, `chipList`, `rest`, `select`, `interestBucket`, `interestGroupBucket`, `orderedShown`, `bucketIncludingCountryOnly`; `BucketKey`, `CategoryListCache.Key` | one `enabled` field instead of `interests`+`hiddenBase`; the base-vs-interest branches collapse to one membership bucket; per-key caches stay |
| `Progress.summary(… interests:hiddenBase:)` | `layer: Bool` (or `enabled:` and read `.regionalCities`) |
| `Awards.compute` (x2), `newlyCompleted`, `ActivityJournal.build` (`interests:`/`hiddenBase:` ignored) | parameters deleted |
| `Awards.firsts(…hiddenBase:)` | parameter deleted (always `[]` today) |
| `AppSettings.enabledGroups/setGroup/setGroups/defaultGroups/interests/hiddenBase` | `enabledCategories/setCategory/setCategories/defaultCategories`; `interests`, `hiddenBase` deleted |
| `PlaceQuery` (`DashboardSnapshot.swift:115-117`), `AwardsSnapshot.Input`, `DashboardSnapshot.Input` fields `interests`, `hiddenBase` | one `enabled` |
| `PlaceRatings` / `PlaceRatingRows` / `CatalogDatabase` rps maps keyed by `PlaceGroup` | type rename only; `PlaceRatingRows.swift:31` uses `categories` instead of the base-else-first-interest rule |

### 3.2 UI call sites

- `SettingsView.swift:55-163` (list, toggles, copy). `OnboardingView.swift:189,235,266,391`. `RootView.swift:53,85` (`pendingGroup`). `ProgressTabView.swift:33,141-146` (snapshot input, rings). `DashboardView.swift:29,37,125,237-285` (chips, top interests, `groups(enabled: all…)`). `SearchView.swift:115-143,151-160,240-258,286-287,311,347-461,494-576` (filter keys, chips, `worldwideGroups`, `MorePlacesSection`, `shown`, `perKind`). `CategoryChipRow.swift`. `MapTabView.swift:12,63,73,181-191` and `PlaceMapView.swift:35,225-230,281-318,380-410` (map pool, markers, applied-state diff). `PlaceShareAction.swift:125-130`. `PlaceCard.swift:90` (`filmLocations.symbol`). `AwardsView.swift:140-149,482-517`, `AwardInterestsView.swift:15`. `Theme.swift:189-190,267,360-384`. `BadgeArt.swift:142`. `DemoData.swift:91`. Store: `AwardsSnapshot.swift:12-41`, `DashboardSnapshot.swift:30-31,88-98,115-139`.
- Core files beyond `Place`: `Catalog`, `CatalogLookup`, `Progress`, `Awards`, `ActivityJournal`, `PlaceRatingRows`, `PlaceRatings`, `ShareCards` (copy "across N interests"), `CatalogDatabase`.
- Docs that must match: `docs/architecture.md` (lines ~52, 114, 122-128, 171-182, 190), `README.md`, `AppStore/texts.md` ("interests" wording), `docs/art-style.md` if it names base groups.

## 4. OWNER DECISIONS needed

> Outcomes 2026-12-23 (all D1-D14 accepted): D1 lists show all members; D3 chip counts = the length of the list the chip opens (`Catalog.featuredCount(group:enabled:)`, a misleading name kept because tests call it); D2 the map is still a featured-only pool (featured and shown, plus visited), to be replaced by the viewport top-N map.

Each: question, recommendation, consequence. Not decided here.

- D1. What does Explore list per enabled category: all members (as today: lists ignore the rating flag, ordered by rating, unscored last) or only featured (RPS >= 7)? Recommend: all members, rating order, as today. Consequence: no list shrinks; "Popular"/onboarding suggestions stay featured-only.
- D2. Map pool: today base groups show featured places only but interests show EVERY place of an enabled interest. Which single rule for all categories? (a) featured + visited only; (b) all members. Recommend (a). Consequence: caves, lighthouses etc. lose their unrated pins on the map (still in lists/search); the map stays light (perf); one rule, no category-type branch.
- D3. Chip counts and Settings counts: show the number of places the list shows (all members) or featured only? Recommend: equal to what the tapped chip lists (so no mismatch). Consequence: `featuredCount(group:)` is renamed/redefined and the "chip with total <= 1 is hidden" rule (`GroupProgress.isListed`, `SearchView.worldwideGroups` `> 1`) is evaluated on that same number.
- D4. Progress and award denominators: same threshold for every category (featured only, visited always counted) as you said? Recommend yes (already true). Consequence: no code change in rules; documentation only. Also confirm that rings still ignore which categories are enabled (today) rather than following the toggles.
- D5. Do the five former base groups get award ladders (`interest.nationalParks.N`...)? Recommend NO now (new ids, scope growth, Curiosity already covers them, firsts cover the first visit). Consequence: awards remain 18 ladders + 6 firsts + Curiosity 23; adding later is additive.
- D6. User-facing word: "Interests" (Settings title, buttons, share card "across N interests") or "Categories"? Recommend "Categories" (matches your wording and Explore chips). Consequence: copy change in Settings, share card, README, AppStore text; no ids change.
- D7. Keep `regionalCities` as a normal toggle with no awards, off by default, progress ring only while on? Recommend yes. Consequence: one `hasAwards` flag; the Progress "layer" special case stays (it is the only place where `enabled` affects progress).
- D8. Places with no category at all (a city with no interests, airport without tag): stay unlisted except in search and the kind list (today)? Recommend yes. Consequence: they are reachable only by search; a visit counts as `extraVisited`.
- D9. Display fallback for such places (`Place.group` returns `.landmarks` for tint/share card today): keep landmark art/tint via the kind, or show no category label? Recommend: keep tint/art from kind, show no label. Consequence: small UI change in share cards / `PlaceRatingRows`.
- D10. Journey chips, share cards and onboarding use "all categories" membership; today a visited NON-featured national park gets no chip but a non-featured castle does. Should a visited place always show every category it belongs to? Recommend yes (visit never depends on rating). Consequence: a small visible change (more chips for visited unrated parks/landmarks).
- D11. Map pin icon for a multi-category place: today selected chip, else first interest, else kind-derived. Keep? Recommend keep (specific beats generic). Consequence: none.
- D12. Firsts: keep exactly six fixed ids? Recommend yes. Consequence: no new badge ids; the list is a static constant, not a category flag.
- D13. Should "all categories off" stay allowed (Explore shows "No categories selected")? Recommend yes. Consequence: none.
- D14. Rename `PlaceGroup` to `Category` in code now (large diff, 262 references) or keep the type name `PlaceGroup` and only remove `Interest` + `hiddenBase`? Recommend rename via typealias, final removal in the last step. Consequence: either is data-safe; rename costs review noise only.

## 5. Test plan outline

Rule: tests are written first by `test-writer` from the task text; the developer never edits them. Existing tests that pin the old API (counts from grep over `Tests/RoampassCoreTests`, 117 files total):

- `hiddenBase` appears in 38 files; `hasBaseGroup` / `groups(enabled:` / `group(enabled:` / `isShown` / `progressGroups` in 29; `Interest` / `.interests` in 55 (overlapping). Realistically about 40 files need migration, about 12 of them heavily: `InterestHiddenBaseTests` (71 refs, mostly obsolete: becomes "not in enabled"), `InterestAllTests` (64), `CategoryListTests` (45), `InterestMultiTests` (41), `RegionalCitiesTests` (40), `InterestTests` (39), `CatalogFinal20261223VisibilityTests` (38), `UnescoCollectionTests` (35), `RestOfPlacesTests` (33), `CitiesNotLandmarksTests` (31), `ExploreRatingOrderTests` (30), `InterestQueryTests` (28), `NoBaseGroupSubtypeTests` (27), `PlaceGroupTests` (20), `PlaceGroupDataTests`, `FeaturedCategoriesProgressTests`, `RussiaScopeTests`.
- Stay as they are (only compile through typealiases): award id tests (`AwardsTests`, `AwardsExtendedTests`, `InterestAwardsTests`, `RememberedCompletionTests`, `SupporterAwardTests`), rps tests, catalog invariant tests.
- New tests (before code): `Place.categories` equals old base group + interests for every subtype of the table and for city/capital/airport; `Place.isShown(in:)`; `enabled` replaces the pair with identical results for every old `(interests, hiddenBase)` combination (golden equivalence on a fixed fixture catalog: lists, chip counts, map pool per D1-D3); `AppSettings` parse/serialize round trip of `enabledGroups` incl. legacy `worldHeritage`, unknown values, empty string (all off); id stability (all `firsts.*`, `interest.*`, `curiosity.*` ids produced for a fixed visit set equal a recorded list); Curiosity total stays 23; progress totals unchanged on the real catalog; no stored-key change.

## 6. Risks and implementation order

Risks: (1) behaviour changes hidden in "unification" (map pool, chip counts, Journey chips) are user-visible: gated by D1-D3, D10; (2) `CatalogLookup` bucket/cache keys: wrong key = stale lists or perf regression (`CatalogPerformanceTests`, 262 refs touched); (3) `enabledGroups` parse/serialization drift would silently reset user settings (never a small fix: test with recorded strings); (4) award/firsts ids derived from raw values: a rename of a raw value would break earned badges; (5) Explore list snapshot rule (visited never disappears) and the cached `CategoryListCache` must keep working; (6) docs/App Store text must change with D6; (7) large diff across about 40 test files; (8) rps keyed by raw value: no change allowed in `Scripts/catalog_db.py` naming.

Order (each step keeps `./Scripts/check.sh` green; steps touching Core need tests first):
1. Owner decisions D1-D14 recorded in `support/BACKLOG.md`.
2. Tests-first characterisation: golden equivalence tests of the CURRENT behaviour (lists, counts, map pool, progress, awards ids, `enabledGroups` round trip). Green on the old code.
3. Add `Category` with `typealias PlaceGroup = Category`, `typealias Interest = Category`; add `Place.categories`, `primaryCategory(enabled:)`, `isShown(in:)`, `categories(in:)` next to the old API (old API implemented on top). No call site changes.
4. Core queries: add `enabled:` overloads on `CatalogLookup` / `Catalog` (old pair overloads forward: `enabled = interests ∪ (kindDerived − hiddenBase)`); migrate caches keys. Golden tests prove equality.
5. Apply the owner's D1-D3 behaviour in one place (the single rule), with new tests.
6. Progress / Awards / ActivityJournal: delete the ignored parameters; `progressCategories`; firsts via `firstsOrder`; id tests unchanged.
7. `AppSettings`: `enabledCategories`, remove `interests` / `hiddenBase`; stored-string tests.
8. UI migration screen by screen (Store snapshots, Search, Map, Journey, Settings, Onboarding, share), then copy (D6) and docs (`architecture.md`, `README.md`, `AppStore/texts.md`).
9. Migrate the old tests (test-writer), remove the old overloads, typealiases and `hiddenBase`; final `./Scripts/check.sh --build`, docs-reviewer, test-reviewer.
