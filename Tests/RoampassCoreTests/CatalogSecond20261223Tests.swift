import Testing
import Foundation
@testable import RoampassCore

// Owner task 2026-12-23, SECOND package (catalog-second-20261223): 9 changes (Hjalparfoss is deferred) and 2 controls, 11 ids that do not
// overlap the 19 of the first package. Tule Lake wd:Q5944942 also needs the Place.swift support of the first package (it is the sixth id
// of the "historic landmark" tests in CatalogFinal20261223Tests / ...VisibilityTests). Data-bound tests stay red until catalog.json AND
// roampass.sqlite carry the new cards; Core-behavior tests stay red until the code is changed. Nothing here recomputes ratings.

struct CatalogSecond20261223FixtureTests {
    @Test func theEmbeddedPackageHasElevenCardsNineChangesAndTwoControls() {
        #expect(SecondExpect.cards.count == 11)
        #expect(Set(SecondExpect.ids).count == 11)
        #expect(SecondExpect.cards.filter { $0.gate == "preserve" }.map(\.id).sorted() == SecondExpect.controlIDs.sorted())
        #expect(SecondExpect.cards.filter { $0.gate != "preserve" }.count == 9)
        #expect(SecondExpect.cards.filter { $0.gate == "map_check" }.map(\.id) == [SecondExpect.hjalparfoss])
        #expect(SecondExpect.cards.filter { $0.gate == "first_package" }.map(\.id) == ["wd:Q5944942"])
        #expect(SecondExpect.controlIDs.allSatisfy { SecondExpect.card($0).delta.isEmpty })
        #expect(FinalExpect.idSet.isDisjoint(with: SecondExpect.idSet), "the two packages do not overlap")
        #expect(AllPackageIDs.set.count == 30)
    }

    @Test func theSecondVisibilityFileCoversTheSameElevenCards() {
        let rows = VisibilityRow.second
        #expect(rows.count == 44, "11 cards x (before, after) x (full, selection)")
        #expect(Set(rows.map(\.id)) == SecondExpect.idSet)
    }
}

struct CatalogSecond20261223FieldTests {
    @Test(arguments: SecondExpect.ids, FinalCatalogSource.allCases) func everyCardExistsOnce(_ id: String, _ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        #expect(c.places.filter { $0.id == id }.count == 1)
        _ = try FinalCatalog.place(id, source)
    }

    /// Every field named in deltas.json equals `proposed`; `proposed_present: false` means the key is absent.
    @Test(arguments: SecondExpect.appliedIDs, FinalCatalogSource.allCases)
    func everyDeltaFieldEqualsItsProposedValue(_ id: String, _ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(id, source)
        for (field, d) in SecondExpect.card(id).delta.sorted(by: { $0.key < $1.key }) {
            let expected: JSONValue? = d.present ? d.value : nil
            let got = FinalExpect.value(of: field, in: p)
            #expect(FinalExpect.same(got, expected), "\(id) \(source) \(field): expected \(FinalExpect.describe(expected)), got \(FinalExpect.describe(got))")
        }
    }

    /// The whole card equals its target state (proposed; for the deferred Hjalparfoss and the two controls: the current state).
    @Test(arguments: SecondExpect.ids, FinalCatalogSource.allCases)
    func theWholeCardEqualsItsTargetState(_ id: String, _ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(id, source)
        let target = SecondExpect.card(id).target
        for f in FinalExpect.compared {
            let got = FinalExpect.value(of: f, in: p), want = FinalExpect.value(of: f, in: target)
            #expect(FinalExpect.same(got, want), "\(id) \(source) \(f): expected \(FinalExpect.describe(want)), got \(FinalExpect.describe(got))")
        }
        #expect(p.interests.first == p.interests.min { Category.allCases.firstIndex(of: $0)! < Category.allCases.firstIndex(of: $1)! }, "interests are in canonical order")
    }

    /// Fields the package does not change keep their old value.
    @Test(arguments: SecondExpect.appliedIDs, FinalCatalogSource.allCases)
    func fieldsOutsideTheDeltaKeepTheirOldValue(_ id: String, _ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(id, source)
        let card = SecondExpect.card(id)
        for f in FinalExpect.compared where card.delta[f] == nil {
            let got = FinalExpect.value(of: f, in: p), old = FinalExpect.value(of: f, in: card.current)
            #expect(FinalExpect.same(got, old), "\(id) \(source) \(f) is not in deltas.json but changed: was \(FinalExpect.describe(old)), now \(FinalExpect.describe(got))")
        }
    }

    // MARK: Named cases (literal expectations, independent of the embedded package)

    @Test(arguments: FinalCatalogSource.allCases) func hierveElAguaIsALandmarkWithNoInterestKeyAndOnlyTheLandmarksGroup(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place("wd:Q155246", source)
        #expect(p.kind == .landmark && p.subtype == "landmark" && p.biome == .canyon)
        #expect(p.interests.isEmpty && p.interests.first == nil, "the interests key is absent, waterfalls removed: \(p.interests)")
        #expect(p.kindCategory == .landmarks)
        #expect(p.categories(in: Enabled.of(Set(CategorySets.stored), hidden: [])) == [.landmarks])
        #expect(p.isFeatured)
    }

    @Test(arguments: FinalCatalogSource.allCases) func museumOfSarajevoIsRenamedAndTheBranchStaysSeparate(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place("wd:Q700606", source)
        #expect(p.name == "Museum of Sarajevo")
        #expect(p.kind == .landmark && p.subtype == "museum" && p.interests == [.museums])
        #expect(p.countryCodes == ["BA"] && p.latitude == 43.8609 && p.longitude == 18.4276, "the merged card keeps its point")
        // The branch wd:Q123518070 stays a separate Wikidata object: not in the catalog, not merged, no alias.
        let c = try FinalCatalog.catalog(source)
        #expect(c.place(id: "wd:Q123518070") == nil, "the branch must not be added or merged into the card")
        #expect(c.aliases["wd:Q123518070"] == nil && !c.aliases.values.contains("wd:Q700606"))
    }

    @Test(arguments: FinalCatalogSource.allCases) func boqueteIsACityWithRegionalCitiesOnlyAndNoBaseGroup(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place("wd:Q804144", source)
        #expect(p.kind == .landmark && p.subtype == "city" && p.biome == .city)
        #expect(p.interests == [.regionalCities])
        #expect(!p.hasKindCategory)
        #expect(p.categories(in: Enabled.of(Set(CategorySets.stored), hidden: [])) == [.regionalCities])
        #expect(p.categories(in: Enabled.of([], hidden: [])).isEmpty)
        #expect(!p.isShown(in: Enabled.of([])) && p.isShown(in: Enabled.of([.regionalCities])))
    }

    @Test(arguments: FinalCatalogSource.allCases) func tambomachayIsAnArchaeologicalSiteInHistoricSites(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place("wd:Q1360456", source)
        #expect(p.kind == .landmark && p.subtype == "archaeological_site" && p.biome == .historic)
        #expect(p.kindCategory == .historicSites)
        #expect(p.categories(in: Enabled.of(Set(CategorySets.stored), hidden: [])) == [.historicSites])
    }

    @Test(arguments: FinalCatalogSource.allCases) func tuleLakeIsAHistoricMonumentLandmarkInHistoricSitesOnly(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place("wd:Q5944942", source)
        #expect(p.name == "Tule Lake National Monument", "the name stays")
        #expect(p.kind == .landmark && p.subtype == "historical_monument" && p.biome == .historic)
        #expect(p.countryCodes == ["US"] && p.region == "California")
        #expect(p.interests.isEmpty)
        #expect(p.kindCategory == .historicSites && p.hasKindCategory)
        #expect(!p.isFeatured, "Featured is not changed")
        // The shared Place.swift support: historicSites, never natureReserves.
        #expect(p.kindCategory != .natureReserves)
    }

    /// The two cards at the same point are not merged: the former national monument keeps its classification and activity.
    @Test(arguments: FinalCatalogSource.allCases) func theCardsAroundTuleLakeAreUntouched(_ source: FinalCatalogSource) throws {
        let valor = try FinalCatalog.place("wd:Q2593865", source)
        #expect(valor.kind == .protected && valor.subtype == "national_monument" && valor.biome == .forest && !valor.retired)
        #expect(valor.latitude == 41.8894 && valor.longitude == -121.3747 && valor.isFeatured)
        let refuge = try FinalCatalog.place("wd:Q3423298", source)
        #expect(refuge.kind == .protected && refuge.subtype == "wildlife_refuge" && !refuge.retired)
        #expect(try FinalCatalog.catalog(source).aliases["wd:Q5944942"] == nil && FinalCatalog.catalog(source).aliases["wd:Q2593865"] == nil)
    }

    @Test(arguments: ["wd:Q225060", "wd:Q2895643"], FinalCatalogSource.allCases)
    func formerBeachSettlementsAreLandmarksOnTheCoast(_ id: String, _ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(id, source)
        #expect(p.kind == .landmark && p.subtype == "landmark", "\(id): \(p.subtype)")
        #expect(p.biome == .coast)
        #expect(p.kindCategory == .landmarks)
        #expect(p.interests.isEmpty)
        #expect(p.categories(in: Enabled.of(Set(CategorySets.stored), hidden: [])) == [.landmarks])
    }

    /// DEFERRED: the proposed map point (64.1160, -19.8497) is applied only after the owner checks the map.
    @Test(arguments: FinalCatalogSource.allCases) func hjalparfossKeepsItsCurrentCoordinates(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(SecondExpect.hjalparfoss, source)
        #expect(p.latitude == 64.1050 && p.longitude == -19.8369, "\(p.latitude), \(p.longitude)")
        #expect(p.name == "Hjálparfoss" && p.countryCodes == ["IS"])
        #expect(p.kind == .landmark && p.subtype == "waterfall" && p.biome == .canyon && p.interests == [.waterfalls])
        #expect(p.region == "Southern Region" && p.regions == ["Southern Region", "Árnessýsla"])
        #expect(p.categories(in: Enabled.of(Set(CategorySets.stored), hidden: [])) == [.landmarks, .waterfalls])
    }

    @Test(arguments: FinalCatalogSource.allCases) func kingEdwardPointKeepsGbCityAndRegionalCities(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place("wd:Q393878", source)
        #expect(p.countryCodes == ["GB"] && p.kind == .landmark && p.subtype == "city" && p.biome == .city)
        #expect(p.interests == [.regionalCities], "no capitals tag is added")
        #expect(!p.hasKindCategory && !p.isFeatured)
        #expect(p.latitude == -54.2823 && p.longitude == -36.4871)
    }

    @Test(arguments: FinalCatalogSource.allCases) func nezPerceStaysANationalForestInNatureReservesApartFromClearwater(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place("wd:Q7021532", source)
        #expect(p.kind == .protected && p.subtype == "national_forest" && p.biome == .forest && p.countryCodes == ["US"])
        #expect(p.kindCategory == .natureReserves && !p.retired)
        let clearwater = try FinalCatalog.place("wd:Q5130951", source)
        #expect(clearwater.id != p.id && clearwater.kindCategory == .natureReserves && !clearwater.retired)
    }
}

struct CatalogSecond20261223NothingElseMovedTests {
    @Test(arguments: FinalCatalogSource.allCases) func exactlyTwentyFourPlacesAreRetiredAndTheCountsAreUnchanged(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        #expect(c.places.count == CatalogFinal20261223NothingElseMovedTests.placeCount)
        #expect(c.places.filter(\.retired).count == 24, "23 retired places before, plus wd:Q12367079")
        #expect(Set(c.places.filter(\.retired).map(\.id)).contains(SecondExpect.stoneBridge))
        #expect(c.aliases.count == 59)
    }

    @Test(arguments: SecondExpect.ids, FinalCatalogSource.allCases)
    func theFeaturedFlagOfEveryCardIsAsBefore(_ id: String, _ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(id, source)
        let card = SecondExpect.card(id)
        #expect(FinalExpect.same(FinalExpect.value(of: "ai_featured", in: p), FinalExpect.value(of: "ai_featured", in: card.current)))
    }

    @Test(arguments: SecondExpect.ids, FinalCatalogSource.allCases)
    func anOldVisitStillResolvesAndNoAliasIsCreated(_ id: String, _ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let p = try #require(c.place(id: GroupFixture.visit(id).placeID), "a visit to \(id) no longer resolves")
        #expect(p.id == id && c.canonicalID(id) == id)
        #expect(!c.aliases.keys.contains(id) && !c.aliases.values.contains(id))
    }
}

/// wd:Q12367079 Stone Bridge (Tartu): retired = true. Same rules as the 23 existing retired places (CatalogTests, ProgressTests,
/// AwardsTests, ActivityJournalTests): resolves by id, in no active list, not counted anywhere, an old visit is ignored by statistics
/// without changing the counts of other places.
struct CatalogSecond20261223RetiredTests {
    static let id = SecondExpect.stoneBridge

    private func other(_ c: Catalog) throws -> Place {
        try #require(c.places.first { !$0.retired && $0.isFeatured && $0.countryCodes.contains("EE") }, "no featured Estonian place")
    }

    @Test(arguments: FinalCatalogSource.allCases) func stillResolvesByIDAndKeepsItsBridgeFields(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let p = try #require(c.place(id: Self.id))
        #expect(p.retired)
        #expect(p.id == Self.id && c.canonicalID(Self.id) == Self.id)
        #expect(p.name == "Stone Bridge" && p.countryCodes == ["EE"] && p.kind == .landmark && p.subtype == "bridge" && p.biome == .monument)
        #expect(p.latitude == 58.3808 && p.longitude == 26.7259 && p.region == "Tartu County")
        #expect(c.activeKind(ofID: Self.id, in: .global, homeCountry: "EE") == nil)
        #expect(c.activeKind(ofID: Self.id, in: .home, homeCountry: "EE") == nil)
    }

    @Test(arguments: FinalCatalogSource.allCases) func isInNoActiveListAndNoGroupList(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source), lookup = try FinalCatalog.lookup(source)
        var present: [String] = []
        for interests in [Set(CategorySets.stored), Set<Category>()] {
            for (scope, home) in [(Scope.global, "US"), (.home, "EE")] {
                for g in Category.allCases {
                    if c.categoryPlaces(in: scope, homeCountry: home, group: g, enabled: Enabled.of(interests)).contains(where: { $0.id == Self.id }) { present.append("categoryPlaces \(scope) \(g)") }
                    for featured in [true, false] where c.places(in: scope, homeCountry: home, group: g, query: "", featuredOnly: featured, enabled: Enabled.of(interests)).contains(where: { $0.id == Self.id }) {
                        present.append("places(group:) \(scope) \(g) featured \(featured)")
                    }
                    if lookup.select(lookup.bucket(scope: scope, home: home, group: g, featuredOnly: false, enabled: Enabled.of(interests)), needle: [])
                        .contains(where: { $0.id == Self.id }) { present.append("bucket \(scope) \(g)") }
                }
                let kinds: [PlaceKind?] = PlaceKind.allCases.map { Optional($0) } + [nil]
                for k in kinds {
                    for featured in [true, false] where c.places(in: scope, homeCountry: home, kind: k, query: "", featuredOnly: featured, enabled: Enabled.of(interests)).contains(where: { $0.id == Self.id }) {
                        present.append("places(kind:) \(scope) \(String(describing: k)) featured \(featured)")
                    }
                }
                if c.places(in: scope, homeCountry: home, kind: nil, query: "Stone Bridge", enabled: Enabled.of(interests)).contains(where: { $0.id == Self.id }) { present.append("search \(scope)") }
                if c.restOfPlaces(in: scope, homeCountry: home, enabled: Enabled.of(interests), offset: 0, limit: 100_000).contains(where: { $0.id == Self.id }) { present.append("rest \(scope)") }
                if c.popular(in: scope, homeCountry: home, kind: nil, limit: 100_000, excluding: [], enabled: Enabled.of(interests)).contains(where: { $0.id == Self.id }) { present.append("popular \(scope)") }
            }
        }
        #expect(present.isEmpty, "the archived card must not be listed: \(present)")
        // Even a visit on it does not bring it back into a list.
        #expect(!c.categoryPlaces(in: .home, homeCountry: "EE", group: .landmarks, enabled: Enabled.of([]), visitedIDs: [Self.id]).contains { $0.id == Self.id })
    }

    @Test(arguments: FinalCatalogSource.allCases) func isNotCountedInProgressAwardsOrTheJournal(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let o = try other(c)
        let visitOther = GroupFixture.visit(o.id), visitOld = GroupFixture.visit(Self.id)
        for (scope, home) in [(Scope.global, "EE"), (.home, "EE")] {
            let without = Progress.summary(catalog: c, visits: [visitOther], scope: scope, homeCountry: home, enabled: Enabled.of())
            let with = Progress.summary(catalog: c, visits: [visitOther, visitOld], scope: scope, homeCountry: home, enabled: Enabled.of())
            #expect(with == without, "\(scope): an old visit changed the counts of other places")
            let only = Progress.summary(catalog: c, visits: [visitOld], scope: scope, homeCountry: home, enabled: Enabled.of())
            #expect(only.visited == 0 && only.extraVisited == 0, "\(scope): visited \(only.visited), extra \(only.extraVisited)")
            #expect(only == Progress.summary(catalog: c, visits: [], scope: scope, homeCountry: home, enabled: Enabled.of()))
        }
        #expect(Awards.compute(visits: [visitOther, visitOld], catalog: c, homeCountry: "EE")
                == Awards.compute(visits: [visitOther], catalog: c, homeCountry: "EE"), "awards")
        #expect(ActivityJournal.build(visits: [visitOld], catalog: c, homeCountry: "EE").isEmpty)
        #expect(ActivityJournal.build(visits: [visitOther, visitOld], catalog: c, homeCountry: "EE")
                == ActivityJournal.build(visits: [visitOther], catalog: c, homeCountry: "EE"))
    }

    @Test(arguments: FinalCatalogSource.allCases) func anOldVisitStaysIntactAndItsStampIsStable(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let v = Visit(id: UUID(), placeID: Self.id, visitedAt: Date(timeIntervalSince1970: 100), note: "Tartu \u{1F309}", inscription: "Stone",
                      stampSeed: 42, createdAt: Date(timeIntervalSince1970: 50), updatedAt: Date(timeIntervalSince1970: 60))
        #expect(VisitResolver.resolve([v]) == [v], "the visit is kept byte for byte")
        #expect(c.place(id: v.placeID)?.name == "Stone Bridge", "Journey still opens the place")
        // The stamp is pinned by a literal computed independently (FNV-1a of the id, splitmix steps; Python, not the app code):
        // template index 1 (notchedRect), ink index 1 (pine), rotation 684 / 100 - 6.
        let stamp = StampSpec.make(placeID: v.placeID, seed: v.stampSeed)
        #expect(stamp.template == .notchedRect && stamp.ink == .pine && abs(stamp.rotation - 0.84) < 1e-9, "\(stamp)")
        // No catalog field is copied into the visit; nothing in the catalog refers to it as an alias.
        #expect(c.aliases[Self.id] == nil)
    }

    // MARK: Other retired filters (each fails if the `!p.retired` / `!marked.retired` test in that file is removed)

    /// CheckIn.swift:32 `where !p.retired && !p.umbrella` in `CheckInMatcher.init`: without `!p.retired` the bridge (a plain place, 58.3808 / 26.7259)
    /// is offered at its own coordinates.
    @Test(arguments: FinalCatalogSource.allCases) func checkInDoesNotOfferTheRetiredBridgeAtItsOwnCoordinates(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let hits = CheckInMatcher(catalog: c).matches(at: GeoPosition(latitude: 58.3808, longitude: 26.7259, horizontalAccuracy: 0))
        #expect(!hits.contains { $0.place.id == Self.id }, "offered: \(hits.map(\.place.id))")
    }

    /// PassportPages.swift:32 `guard let p = ..., !p.retired`: without it the retired visit counts (1 place, unlocked) and gets a stamp.
    @Test(arguments: FinalCatalogSource.allCases) func thePassportDoesNotCountOrShowTheRetiredBridge(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let alone = PassportPages.build(visits: [GroupFixture.visit(Self.id)], catalog: c, homeCountry: "EE")
        #expect(!alone.isUnlocked && alone.visitedCount == 0 && alone.pages.isEmpty, "locked, nothing counted: \(alone.visitedCount)")
        let o = try other(c)
        let both = PassportPages.build(visits: [GroupFixture.visit(o.id), GroupFixture.visit(Self.id)], catalog: c, homeCountry: "EE")
        let one = PassportPages.build(visits: [GroupFixture.visit(o.id)], catalog: c, homeCountry: "EE")
        #expect(both.visitedCount == 1 && both == one, "the retired visit changes nothing: \(both.visitedCount)")
    }

    /// VisitMilestone.swift:18 (`!marked.retired`) and :26 (`!p.retired` in the count loop).
    @Test(arguments: FinalCatalogSource.allCases) func noMilestoneForTheRetiredBridgeAndItIsNotCountedBefore(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        // Line 18: marking it gives nothing (without the guard: firstStampEver and newCountry).
        #expect(VisitMilestones.after(marking: Self.id, visitedBefore: [], catalog: c, homeCountry: "EE").isEmpty)
        // Line 26: a retired id among the visited ones is not counted, so the first live mark is still the first stamp ever.
        let o = try other(c)
        #expect(VisitMilestones.after(marking: o.id, visitedBefore: [Self.id], catalog: c, homeCountry: "EE").contains(.firstStampEver))
    }

    /// MapExtent.swift:16 `!p.retired`: without it the box is the bridge's own point.
    @Test(arguments: FinalCatalogSource.allCases) func theMapExtentIgnoresTheRetiredBridge(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        #expect(c.mapExtent(of: [Self.id]) == nil)
        let o = try other(c)
        #expect(c.mapExtent(of: [Self.id, o.id]) == c.mapExtent(of: [o.id]))
    }
}

/// Core fallback check-in radii (no boundary, no area) and generic art choice follow the new subtypes (implementation.md, step 5).
struct CatalogSecond20261223CheckInAndArtTests {
    @Test(arguments: FinalCatalogSource.allCases) func fallbackRadiiOfTheChangedCards(_ source: FinalCatalogSource) throws {
        let want: [(String, Double, String)] = [("wd:Q804144", 25_000, "Boquete city"), ("wd:Q225060", 1000, "Alter do Chao"),
                                                ("wd:Q2895643", 1000, "Benagil"), ("wd:Q5944942", 2000, "Tule Lake")]
        for (id, meters, label) in want {
            let p = try FinalCatalog.place(id, source)
            let r = CheckInMatcher.radius(subtype: p.subtype, areaKm2: nil)
            #expect(r.meters == meters && r.basis == .typeRadius, "\(label) (\(p.subtype)): \(r.meters) m")
        }
    }

    @Test(arguments: ["historical_monument", "historical_park"]) func theNewHistoricSubtypesUseTheCurrentDefaultRadius(_ subtype: String) {
        // Until a separate setting is made for the new subtype: the default of 2 km, with no area.
        let r = CheckInMatcher.radius(subtype: subtype, areaKm2: nil)
        #expect(r.meters == 2000 && r.basis == .typeRadius)
        // With an area the area rule still wins.
        #expect(CheckInMatcher.radius(subtype: subtype, areaKm2: 100).basis == .areaRadius)
    }

    /// A fix north of the coordinate: inside / outside the fallback radius of the new subtype, through the real catalog.
    @Test(arguments: FinalCatalogSource.allCases) func theMatcherUsesTheNewFallbackRadii(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let matcher = CheckInMatcher(catalog: c)
        func ids(_ p: Place, northMeters: Double) -> Set<String> {
            let pos = GeoPosition(latitude: p.latitude + northMeters / GeoFixture.metersPerDegree, longitude: p.longitude, horizontalAccuracy: 0)
            return Set(matcher.matches(at: pos).map(\.place.id))
        }
        let boquete = try FinalCatalog.place("wd:Q804144", source)
        #expect(ids(boquete, northMeters: 20_000).contains(boquete.id), "25 km radius reaches 20 km")
        #expect(!ids(boquete, northMeters: 30_000).contains(boquete.id))
        for id in ["wd:Q225060", "wd:Q2895643"] {
            let p = try FinalCatalog.place(id, source)
            #expect(ids(p, northMeters: 800).contains(id), "\(id) 1 km radius reaches 800 m")
            #expect(!ids(p, northMeters: 1500).contains(id), "\(id): the old 2 km beach radius no longer applies")
        }
        let tule = try FinalCatalog.place("wd:Q5944942", source)
        #expect(ids(tule, northMeters: 1500).contains(tule.id))
        #expect(!ids(tule, northMeters: 3000).contains(tule.id), "the old 10 km national monument radius no longer applies")
        // The neighbour at the same point keeps its 10 km radius (not touched).
        #expect(ids(tule, northMeters: 3000).contains("wd:Q2593865"))
    }

    private static let available: [String: [Int]] = {
        var a: [String: [Int]] = [:]
        for climate in Climate.allCases {
            for category in ["citylatam", "metropolis", "city", "monument", "beach", "coast", "canyon", "waterfall", "ruins", "historic",
                             "landmark", "nationalmonument", "lake"] {
                a["\(category)_\(climate.rawValue)"] = [1]
            }
        }
        return a
    }()

    @Test(arguments: FinalCatalogSource.allCases) func genericArtFollowsTheNewSubtypeAndBiome(_ source: FinalCatalogSource) throws {
        func art(_ id: String) throws -> GenericArtChoice {
            try #require(GenericArtChoice.pick(for: FinalCatalog.place(id, source), available: Self.available), "\(id)")
        }
        #expect(try art("wd:Q804144").biome == "citylatam", "Boquete is a city of Panama now, no longer a monument")
        #expect(try art("wd:Q225060").biome == "coast", "a former beach settlement is drawn by its coast biome")
        #expect(try art("wd:Q2895643").biome == "coast")
        #expect(try art("wd:Q155246").biome == "canyon", "Hierve el Agua is no longer a waterfall (its biome canyon decides)")
        #expect(try art("wd:Q1360456").biome == "ruins", "Tambomachay is an archaeological site")
        #expect(try art("wd:Q5944942").biome == "historic", "Tule Lake: historic biome, not national monument / lake art")
    }
}

/// visibility.csv of the second package: same reading as the first (Global and Home of the card's country, another country, hidden
/// base group, interests all / none). The retired Stone Bridge is in no list; its `base` is the classification of the archived record.
struct CatalogSecond20261223VisibilityTests {
    private static func rows(_ id: String, _ stage: String) -> [VisibilityRow] { VisibilityRow.second.filter { $0.id == id && $0.stage == stage } }

    @Test(arguments: SecondExpect.ids, FinalCatalogSource.allCases)
    func placeGroupsAndIsShownMatchTheFile(_ id: String, _ source: FinalCatalogSource) throws {
        let problems = try VisibilityChecks.placeLevel(id, source, rows: Self.rows(id, "proposed"))
        #expect(problems.isEmpty, "\(id) \(source): \(problems)")
    }

    @Test(arguments: SecondExpect.ids, FinalCatalogSource.allCases)
    func globalHomeAndAnotherCountryListsMatchTheFileInBothCodePaths(_ id: String, _ source: FinalCatalogSource) throws {
        var old: [String] = []
        if case .array(let a)? = SecondExpect.card(id).current["countryCodes"] { for case .string(let s) in a { old.append(s) } }
        let problems = try VisibilityChecks.lists(id, source, rows: Self.rows(id, "proposed"), beforeRows: Self.rows(id, "before"), oldCountries: old)
        #expect(problems.isEmpty, "\(id) \(source): \(problems.prefix(12)) (\(problems.count) in all)")
    }

    @Test(arguments: SecondExpect.ids, FinalCatalogSource.allCases)
    func aHiddenBaseGroupRemovesOnlyTheBaseGroupPart(_ id: String, _ source: FinalCatalogSource) throws {
        let problems = try VisibilityChecks.hiddenCategory(id, source, rows: Self.rows(id, "proposed"))
        #expect(problems.isEmpty, "\(id) \(source): \(problems.prefix(12)) (\(problems.count) in all)")
    }

    @Test(arguments: SecondExpect.appliedIDs.filter { $0 != SecondExpect.stoneBridge }, FinalCatalogSource.allCases)
    func theChangedCardsAreFoundByNameInTheirHome(_ id: String, _ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let p = try FinalCatalog.place(id, source)
        guard case .array(let wanted)? = SecondExpect.card(id).proposed["countryCodes"] else { Issue.record("no countryCodes"); return }
        for case .string(let home) in wanted {
            #expect(c.places(in: .home, homeCountry: home, kind: p.kind, query: p.name, enabled: Enabled.of(Set(CategorySets.stored))).contains { $0.id == id },
                    "\(p.name) not found in Home \(home)")
        }
    }
}
