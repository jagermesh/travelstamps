import Testing
import Foundation
@testable import RoampassCore

// Search ranking follows what the user sees (owner decision 2026-12-15). Search still finds every place of the scope; only the order inside a
// match tier changes: tier (1 name prefix, 2 later-word prefix, 3 inside a word, 4 region only, 5 film title only) first, then COUNTED before
// not counted, then popularity descending, then position (folded name, id). Counted = `isFeatured || isShown(enabled: interests, hiddenBase:
// hiddenBase)`: a featured place always counts (even a city, capital or airport without a base group, or a place of a hidden base group),
// and a non-featured place counts when one of the user's enabled interests shows it. Before: only the featured flag counted.
//
// Core delta (one expression, no public signature change): `Catalog.places(...)` and its `group:` variant already receive `interests` and
// `hiddenBase`; they pass both, unfiltered, to `CatalogLookup.select`, which gains
//   func select(_ bucket: Bucket, needle: [UInt8], interests: Set<Interest> = [], hiddenBase: Set<PlaceGroup> = []) -> [Place]
// and builds the ranking key's second element as
//   place.isFeatured || place.isShown(enabled: interests, hiddenBase: hiddenBase)
// instead of `place.isFeatured`, also when `featuredOnly` is false (the bucket and the result set stay as today). With the defaults (no
// interests, no hidden groups) the key equals `isFeatured`. Empty query: order unchanged (folded name, then id). No result cache may ignore
// the interests: toggling an interest changes the order at once.
struct SearchRankingInterestTests {
    typealias R = CatalogPerformanceTests

    private static func place(_ id: String, _ name: String, feat: Bool = false, pop: Int = 10, interests: [String] = [],
                              codes: [String] = ["US"], kind: String = "landmark", subtype: String = "x", films: [String] = [],
                              region: String? = nil) -> String {
        let cc = codes.map { "\"\($0)\"" }.joined(separator: ",")
        let ints = interests.isEmpty ? "" : ",\"interests\":[\(interests.map { "\"\($0)\"" }.joined(separator: ","))]"
        let f = films.isEmpty ? "" : ",\"films\":[\(films.map { "\"\($0)\"" }.joined(separator: ","))]"
        let r = region.map { ",\"region\":\"\($0)\"" } ?? ""
        return """
        {"id":"\(id)","name":"\(name)","countryCodes":[\(cc)],"kind":"\(kind)","subtype":"\(subtype)","biome":"city","latitude":10,"longitude":20,\
        "pop":\(pop),"ai_featured":\(feat)\(ints)\(f)\(r)}
        """
    }

    private func catalog(_ rows: [String]) throws -> Catalog {
        try TestFixtures.catalog(places: rows, profiles: ["US", "GB"].map {
            "{\"countryCode\":\"\($0)\",\"name\":\"\($0)\",\"regionalLabel\":\"Parks\",\"hasNationalParks\":true}"
        })
    }

    private func search(_ c: Catalog, _ q: String, scope: Scope = .global, home: String = "US", interests: Set<Interest> = [],
                        hiddenBase: Set<PlaceGroup> = [], featuredOnly: Bool = false) -> [String] {
        c.places(in: scope, homeCountry: home, kind: nil, query: q, featuredOnly: featuredOnly, interests: interests, hiddenBase: hiddenBase).map(\.id)
    }

    // MARK: Film locations disabled: as before (featured first)

    @Test func withFilmLocationsOffAFilmPlaceRanksByItsFeaturedStatusAsBefore() throws {
        let c = try catalog([
            Self.place("film", "Alpha Studio", feat: false, pop: 90, interests: ["filmLocations"]),
            Self.place("feat", "Alpha Park", feat: true, pop: 10),
            Self.place("plain", "Alpha Pond", feat: false, pop: 99),
        ])
        #expect(search(c, "alpha") == ["feat", "plain", "film"], "featured first; the two others by popularity (99 > 90)")
        #expect(search(c, "alpha", interests: [.lighthouses]) == ["feat", "plain", "film"], "another interest does not show the film place")
    }

    @Test func aFeaturedFilmPlaceRanksAmongTheFeaturedWhenTheInterestIsOff() throws {
        let c = try catalog([
            Self.place("filmFeat", "Beta One", feat: true, pop: 20, interests: ["filmLocations"]),
            Self.place("feat", "Beta Two", feat: true, pop: 50),
            Self.place("plain", "Beta Three", feat: false, pop: 99),
        ])
        #expect(search(c, "beta") == ["feat", "filmFeat", "plain"])
    }

    // MARK: Film locations enabled: shown before not shown, even against a higher popularity

    @Test func withFilmLocationsOnTheFilmPlaceRanksAboveANonShownPlaceOfTheSameTier() throws {
        let c = try catalog([
            Self.place("film", "Alpha Studio", feat: false, pop: 5, interests: ["filmLocations"]),
            Self.place("plain", "Alpha Pond", feat: false, pop: 99),
        ])
        #expect(search(c, "alpha", interests: [.filmLocations]) == ["film", "plain"])
        #expect(search(c, "alpha", interests: []) == ["plain", "film"], "off: neither shown, popularity decides")
    }

    @Test func shownPlacesAreOrderedByPopularityNotByTheFeaturedFlag() throws {
        let c = try catalog([
            Self.place("filmHigh", "Alpha Studio", feat: false, pop: 90, interests: ["filmLocations"]),
            Self.place("featLow", "Alpha Park", feat: true, pop: 10),
            Self.place("filmMid", "Alpha Set", feat: false, pop: 50, interests: ["filmLocations"]),
            Self.place("plain", "Alpha Pond", feat: false, pop: 99),
        ])
        #expect(search(c, "alpha", interests: [.filmLocations]) == ["filmHigh", "filmMid", "featLow", "plain"])
    }

    @Test func aPlaceOfAnyEnabledInterestIsShown() throws {
        let c = try catalog([
            Self.place("lh", "Gamma Light", feat: false, pop: 1, interests: ["lighthouses"]),
            Self.place("plain", "Gamma Pond", feat: false, pop: 99),
        ])
        #expect(search(c, "gamma", interests: [.lighthouses]) == ["lh", "plain"])
        #expect(search(c, "gamma", interests: [.castles]) == ["plain", "lh"])
    }

    @Test func theTierStillWinsOverShown() throws {
        let c = try catalog([
            Self.place("t3", "Milestone Inn", feat: true, pop: 99),                                  // "stone" inside a word: tier 3
            Self.place("t1", "Stone Hill", feat: false, pop: 1),                                     // name prefix: tier 1, not shown
            Self.place("t2", "Old Stonehenge Walk", feat: true, pop: 50),                            // prefix of a later word: tier 2
        ])
        #expect(search(c, "stone") == ["t1", "t2", "t3"], "tier 1 (not shown) before tier 2 and 3 (shown)")
        #expect(search(c, "stone", interests: [.filmLocations]) == ["t1", "t2", "t3"])
    }

    @Test func aFilmTitleOnlyMatchStaysInTierFiveAndIsOrderedByShownThere() throws {
        let c = try catalog([
            Self.place("n1", "Delta Rock", feat: true, pop: 1),                                      // name match, tier 1
            Self.place("fShown", "Harbour A", feat: false, pop: 5, interests: ["filmLocations"], films: ["Delta Force"]),
            Self.place("fOther", "Harbour B", feat: false, pop: 80, films: ["Delta Force"]),
        ])
        #expect(search(c, "delta") == ["n1", "fOther", "fShown"], "off: tier 5 by popularity")
        #expect(search(c, "delta", interests: [.filmLocations]) == ["n1", "fShown", "fOther"], "on: the shown film place first")
    }

    // MARK: Hidden base groups and places without a base group

    @Test func aFeaturedPlaceAlwaysCountsEvenWhenItsBaseGroupIsHidden() throws {
        let c = try catalog([
            Self.place("lm", "Delta Tower", feat: true, pop: 90, kind: "landmark"),
            Self.place("np", "Delta Park", feat: true, pop: 10, kind: "national"),
            Self.place("plain", "Delta Pond", feat: false, pop: 99, kind: "national"),
        ])
        #expect(search(c, "delta") == ["lm", "np", "plain"])
        #expect(search(c, "delta", hiddenBase: [.landmarks]) == ["lm", "np", "plain"], "hiding landmarks does not demote a featured tower")
        #expect(search(c, "delta", hiddenBase: [.landmarks, .nationalParks]) == ["lm", "np", "plain"])
        #expect(search(c, "delta", hiddenBase: [.landmarks], featuredOnly: true) == ["np"], "featuredOnly still filters as before")
    }

    @Test func anInterestCountsANonFeaturedPlaceWhateverHappensToItsBaseGroup() throws {
        let c = try catalog([
            Self.place("lmFilm", "Delta Set", feat: false, pop: 50, interests: ["filmLocations"], kind: "landmark"),
            Self.place("lm", "Delta Tower", feat: true, pop: 10, kind: "landmark"),
            Self.place("plain", "Delta Pond", feat: false, pop: 99, kind: "landmark"),
        ])
        #expect(search(c, "delta", interests: [.filmLocations], hiddenBase: [.landmarks]) == ["lmFilm", "lm", "plain"], "both count: popularity decides")
        #expect(search(c, "delta", hiddenBase: [.landmarks]) == ["lm", "plain", "lmFilm"], "interest off: only the featured tower counts")
    }

    @Test(arguments: ["city", "capital", "airport"])
    func aFeaturedPlaceWithoutABaseGroupRanksWithTheFeaturedPlaces(_ subtype: String) throws {
        let c = try catalog([
            Self.place("nb", "Delta Hub", feat: true, pop: 90, interests: ["regionalCities"], subtype: subtype),
            Self.place("lm", "Delta Tower", feat: true, pop: 10),
            Self.place("nbPlain", "Delta Depot", feat: false, pop: 99, interests: ["regionalCities"], subtype: subtype),
        ])
        #expect(search(c, "delta") == ["nb", "lm", "nbPlain"], "the featured hub counts like any featured place; the non-featured one does not")
        #expect(search(c, "delta", interests: [.regionalCities]) == ["nbPlain", "nb", "lm"], "interest on: all three count, popularity decides")
    }

    // MARK: Scope, group variant, empty query, cache

    @Test func theRuleHoldsInGlobalAndInHomeScopeAlike() throws {
        let c = try catalog([
            Self.place("usFilm", "Alpha Studio", feat: false, pop: 5, interests: ["filmLocations"]),
            Self.place("usPlain", "Alpha Pond", feat: false, pop: 99),
            Self.place("gbFilm", "Alpha Abbey", feat: false, pop: 4, interests: ["filmLocations"], codes: ["GB"]),
            Self.place("gbPlain", "Alpha Arch", feat: false, pop: 98, codes: ["GB"]),
        ])
        #expect(search(c, "alpha", interests: [.filmLocations]) == ["usFilm", "gbFilm", "usPlain", "gbPlain"])
        #expect(search(c, "alpha", scope: .home, home: "GB", interests: [.filmLocations]) == ["gbFilm", "gbPlain"])
        #expect(search(c, "alpha", scope: .home, home: "US", interests: [.filmLocations]) == ["usFilm", "usPlain"])
        #expect(search(c, "alpha", scope: .home, home: "GB") == ["gbPlain", "gbFilm"], "off: popularity only")
    }

    @Test func theGroupVariantRanksTheSameWay() throws {
        let c = try catalog([
            Self.place("a", "Alpha Studio", feat: false, pop: 5, interests: ["filmLocations"]),
            Self.place("b", "Alpha Pond", feat: false, pop: 99, interests: ["filmLocations"]),
            Self.place("c", "Alpha Arch", feat: true, pop: 50, interests: ["filmLocations"]),
        ])
        let on = c.places(in: .global, homeCountry: "US", group: .filmLocations, query: "alpha", interests: [.filmLocations]).map(\.id)
        #expect(on == ["b", "c", "a"], "all three are shown: popularity")
    }

    @Test func anEmptyQueryKeepsTheNameOrder() throws {
        let c = try catalog([
            Self.place("z", "Zulu", feat: true, pop: 99), Self.place("a", "Alpha", feat: false, pop: 1, interests: ["filmLocations"]),
            Self.place("m", "Mike", feat: false, pop: 50),
        ])
        for interests: Set<Interest> in [[], [.filmLocations]] { #expect(search(c, "", interests: interests) == ["a", "m", "z"]) }
    }

    @Test func togglingAnInterestChangesTheOrderAtOnceAndBackWithoutAStaleCache() throws {
        let c = try catalog([
            Self.place("film", "Alpha Studio", feat: false, pop: 5, interests: ["filmLocations"]),
            Self.place("plain", "Alpha Pond", feat: false, pop: 99),
        ])
        let on = ["film", "plain"], off = ["plain", "film"]
        for _ in 0..<3 {
            #expect(search(c, "alpha", interests: [.filmLocations]) == on)
            #expect(search(c, "alpha") == off)
            #expect(search(c, "alpha", interests: [.filmLocations], featuredOnly: true) == ["film"])
            #expect(search(c, "alpha", interests: [.lighthouses, .filmLocations]) == on)
        }
    }

    @Test func theResultSetIsUnchangedByTheRanking() throws {
        let c = try catalog([
            Self.place("a", "Alpha One", feat: true, pop: 3), Self.place("b", "Alpha Two", feat: false, pop: 9, interests: ["filmLocations"]),
            Self.place("c", "Beta Alpha", feat: false, pop: 7), Self.place("d", "Gamma", feat: true, pop: 2, region: "Alphaland"),
        ])
        let off = Set(search(c, "alpha")), on = Set(search(c, "alpha", interests: [.filmLocations])), hidden = Set(search(c, "alpha", hiddenBase: [.landmarks]))
        #expect(off == ["a", "b", "c", "d"] && on == off && hidden == off)
    }

    // MARK: Real catalog

    @Test func gameOfThronesFindsItsTwentyThreePlacesWithTheInterestOnOrOff() throws {
        let c = try CatalogDataTests.load()
        let expected = Set(c.places.filter { !$0.retired && !$0.isCountryOnly && $0.films.contains { $0.localizedCaseInsensitiveCompare("Game of Thrones") == .orderedSame } }.map(\.id))
        #expect(expected.count == 23, "places listing Game of Thrones: \(expected.count)")
        let on = c.places(in: .global, homeCountry: "US", kind: nil, query: "game of thrones", interests: [.filmLocations])
        let off = c.places(in: .global, homeCountry: "US", kind: nil, query: "game of thrones")
        #expect(Set(on.map(\.id)) == expected && Set(off.map(\.id)).isSuperset(of: expected))
        // Enabled: all 23 are shown, so only popularity decides among those matched by a film title alone.
        let filmOnly = on.filter { $0.films.contains { $0.lowercased().contains("game of thrones") } && !$0.name.lowercased().contains("game of thrones") }
        #expect(filmOnly.count == 23)
        let pops = filmOnly.map(\.popularity)
        #expect(pops == pops.sorted(by: >), "enabled: popularity descending: \(pops)")
        // Disabled: the featured ones (shown through the base group) come first, then the others, each by popularity.
        let offFilm = off.filter { expected.contains($0.id) }
        let split = offFilm.firstIndex { !$0.isFeatured } ?? offFilm.count
        #expect(offFilm[..<split].allSatisfy(\.isFeatured) && offFilm[split...].allSatisfy { !$0.isFeatured }, "disabled: featured first")
        #expect(offFilm[..<split].map(\.popularity) == offFilm[..<split].map(\.popularity).sorted(by: >))
        #expect(offFilm[split...].map(\.popularity) == offFilm[split...].map(\.popularity).sorted(by: >))
        // With every one of the 23 featured (since the named-art overrides), "interest on" and "interest off" give the same order in the real data,
        // so no real-catalog title can show the effect of the interest on ranking (checked: no film title in the catalog has featured and
        // non-featured places in an order that differs from popularity). The effect itself is pinned by the synthetic tests above
        // (a featured-first order that differs from popularity), and the real catalog is compared with the brute-force reference for the
        // interest on and off in `theRealCatalogMatchesTheBruteForceReferenceForSeveralInterestSets`. Here the real-data facts that still bite:
        let onIDs = on.filter { expected.contains($0.id) }.map(\.id)
        let wantOn = CatalogPerformanceTests.referencePlaces(c, scope: .global, home: "US", kind: nil, query: "game of thrones", rankInterests: [.filmLocations]).filter { expected.contains($0.id) }.map(\.id)
        let wantOff = CatalogPerformanceTests.referencePlaces(c, scope: .global, home: "US", kind: nil, query: "game of thrones").filter { expected.contains($0.id) }.map(\.id)
        #expect(onIDs == wantOn && offFilm.map(\.id) == wantOff, "the 23 places in the reference order, interest on and off")
        #expect(onIDs.count == 23 && Set(onIDs) == expected)
    }

    @Test(arguments: ["Paris", "york", "park", "lake", "san", "mount"])
    func anExactPrefixStillComesFirstWhateverIsEnabled(_ query: String) throws {
        let c = try CatalogDataTests.load()
        let needle = CatalogPerformanceTests.fold(query)
        for interests in [Set<Interest>(), [.filmLocations], [.filmLocations, .lighthouses, .castles, .unesco]] {
            let hits = c.places(in: .global, homeCountry: "US", kind: nil, query: query, interests: interests)
            try #require(!hits.isEmpty)
            let isPrefix = hits.map { CatalogPerformanceTests.fold($0.name).hasPrefix(needle) }
            let firstOther = isPrefix.firstIndex(of: false) ?? isPrefix.count
            #expect(!isPrefix[firstOther...].contains(true), "\(query): a name-prefix match after a non-prefix one")
            #expect(isPrefix[0], "\(query): the first hit \(hits[0].name) is not a name-prefix match")
        }
    }

    @Test(arguments: [Scope.global, .home])
    func theRealCatalogMatchesTheBruteForceReferenceForSeveralInterestSets(_ scope: Scope) throws {
        let c = try CatalogDataTests.load()
        let sets: [(Set<Interest>, Set<PlaceGroup>)] = [([], []), ([.filmLocations], []), ([.lighthouses, .castles], [.landmarks]), ([], [.nationalParks, .landmarks])]
        for (interests, hidden) in sets {
            for q in ["", "park", "paris", "castle", "game of thrones", "ä", "mount"] {
                let got = c.places(in: scope, homeCountry: "US", kind: nil, query: q, interests: interests, hiddenBase: hidden).map(\.id)
                let want = CatalogPerformanceTests.referencePlaces(c, scope: scope, home: "US", kind: nil, query: q,
                                                                   rankInterests: interests, rankHiddenBase: hidden).map(\.id)
                #expect(got == want, "\(scope) q='\(q)' interests \(interests.map(\.rawValue).sorted()) hidden \(hidden.map(\.rawValue).sorted())")
            }
        }
    }
}
