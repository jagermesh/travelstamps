import Testing
import Foundation
@testable import RoampassCore

// UPDATED for owner decisions 2026-12-22/23 (Explore lists by contextual rating): the "counted before not counted, then popularity" rule
// described below is gone. With a non-empty query and `featuredOnly == false`, inside a tier the order is the place's rating in the active
// context (the JSON fixtures here carry no ratings, so: folded name, then id); neither the featured flag, nor the enabled interests, nor the
// hidden base groups, nor popularity changes the order any more (the result SET is unchanged). The expectations below were rewritten for that
// rule; `featuredOnly: true` keeps its old behavior. Old text, kept for history:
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
        "pop":\(pop),"rps_featured":\(feat)\(ints)\(f)\(r)}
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

    @Test func withFilmLocationsOffTheFeaturedFlagDoesNotRankAFilmPlace() throws {
        let c = try catalog([
            Self.place("film", "Alpha Studio", feat: false, pop: 90, interests: ["filmLocations"]),
            Self.place("feat", "Alpha Park", feat: true, pop: 10),
            Self.place("plain", "Alpha Pond", feat: false, pop: 99),
        ])
        #expect(search(c, "alpha") == ["feat", "plain", "film"], "folded name only: park, pond, studio")
        #expect(search(c, "alpha", interests: [.lighthouses]) == ["feat", "plain", "film"], "another interest does not show the film place")
    }

    @Test func aFeaturedFilmPlaceIsOrderedByNameWhenTheInterestIsOff() throws {
        let c = try catalog([
            Self.place("filmFeat", "Beta One", feat: true, pop: 20, interests: ["filmLocations"]),
            Self.place("feat", "Beta Two", feat: true, pop: 50),
            Self.place("plain", "Beta Three", feat: false, pop: 99),
        ])
        #expect(search(c, "beta") == ["filmFeat", "plain", "feat"], "beta one, beta three, beta two: neither featured nor popularity ranks")
    }

    // MARK: Film locations enabled: shown before not shown, even against a higher popularity

    @Test func withFilmLocationsOnTheFilmPlaceDoesNotRankAboveAPlaceOfTheSameTier() throws {
        let c = try catalog([
            Self.place("film", "Alpha Studio", feat: false, pop: 5, interests: ["filmLocations"]),
            Self.place("plain", "Alpha Pond", feat: false, pop: 99),
        ])
        #expect(search(c, "alpha", interests: [.filmLocations]) == ["plain", "film"], "on: still by name (pond, studio)")
        #expect(search(c, "alpha", interests: []) == ["plain", "film"], "off: the same")
    }

    @Test func neitherPopularityNorTheFeaturedFlagOrdersPlacesInATier() throws {
        let c = try catalog([
            Self.place("filmHigh", "Alpha Studio", feat: false, pop: 90, interests: ["filmLocations"]),
            Self.place("featLow", "Alpha Park", feat: true, pop: 10),
            Self.place("filmMid", "Alpha Set", feat: false, pop: 50, interests: ["filmLocations"]),
            Self.place("plain", "Alpha Pond", feat: false, pop: 99),
        ])
        #expect(search(c, "alpha", interests: [.filmLocations]) == ["featLow", "plain", "filmMid", "filmHigh"], "park, pond, set, studio")
    }

    @Test func anEnabledInterestDoesNotChangeTheSearchOrder() throws {
        let c = try catalog([
            Self.place("lh", "Gamma Light", feat: false, pop: 1, interests: ["lighthouses"]),
            Self.place("plain", "Gamma Pond", feat: false, pop: 99),
        ])
        #expect(search(c, "gamma", interests: [.lighthouses]) == ["lh", "plain"])
        #expect(search(c, "gamma", interests: [.castles]) == ["lh", "plain"])
    }

    @Test func theTierStillWinsOverEverythingElse() throws {
        let c = try catalog([
            Self.place("t3", "Milestone Inn", feat: true, pop: 99),                                  // "stone" inside a word: tier 3
            Self.place("t1", "Stone Hill", feat: false, pop: 1),                                     // name prefix: tier 1, not shown
            Self.place("t2", "Old Stonehenge Walk", feat: true, pop: 50),                            // prefix of a later word: tier 2
        ])
        #expect(search(c, "stone") == ["t1", "t2", "t3"], "tier 1 (not shown) before tier 2 and 3 (shown)")
        #expect(search(c, "stone", interests: [.filmLocations]) == ["t1", "t2", "t3"])
    }

    @Test func aFilmTitleOnlyMatchStaysInTierFiveAndIsOrderedByNameThere() throws {
        let c = try catalog([
            Self.place("n1", "Delta Rock", feat: true, pop: 1),                                      // name match, tier 1
            Self.place("fShown", "Harbour A", feat: false, pop: 5, interests: ["filmLocations"], films: ["Delta Force"]),
            Self.place("fOther", "Harbour B", feat: false, pop: 80, films: ["Delta Force"]),
        ])
        #expect(search(c, "delta") == ["n1", "fShown", "fOther"], "off: tier 5 by name (harbour a, harbour b)")
        #expect(search(c, "delta", interests: [.filmLocations]) == ["n1", "fShown", "fOther"], "on: the same")
    }

    // MARK: Hidden base groups and places without a base group

    @Test func aHiddenBaseGroupDoesNotChangeTheSearchOrderOrTheResultSet() throws {
        let c = try catalog([
            Self.place("lm", "Delta Tower", feat: true, pop: 90, kind: "landmark"),
            Self.place("np", "Delta Park", feat: true, pop: 10, kind: "national"),
            Self.place("plain", "Delta Pond", feat: false, pop: 99, kind: "national"),
        ])
        #expect(search(c, "delta") == ["np", "plain", "lm"], "park, pond, tower")
        #expect(search(c, "delta", hiddenBase: [.landmarks]) == ["np", "plain", "lm"])
        #expect(search(c, "delta", hiddenBase: [.landmarks, .nationalParks]) == ["np", "plain", "lm"])
        #expect(search(c, "delta", hiddenBase: [.landmarks], featuredOnly: true) == ["np"], "featuredOnly still filters as before")
    }

    @Test func anInterestAndAHiddenBaseGroupDoNotChangeTheOrderOfANonFeaturedPlace() throws {
        let c = try catalog([
            Self.place("lmFilm", "Delta Set", feat: false, pop: 50, interests: ["filmLocations"], kind: "landmark"),
            Self.place("lm", "Delta Tower", feat: true, pop: 10, kind: "landmark"),
            Self.place("plain", "Delta Pond", feat: false, pop: 99, kind: "landmark"),
        ])
        #expect(search(c, "delta", interests: [.filmLocations], hiddenBase: [.landmarks]) == ["plain", "lmFilm", "lm"], "pond, set, tower")
        #expect(search(c, "delta", hiddenBase: [.landmarks]) == ["plain", "lmFilm", "lm"], "interest off: the same")
    }

    @Test(arguments: ["city", "capital", "airport"])
    func aPlaceWithoutABaseGroupIsOrderedByNameLikeAnyOther(_ subtype: String) throws {
        let c = try catalog([
            Self.place("nb", "Delta Hub", feat: true, pop: 90, interests: ["regionalCities"], subtype: subtype),
            Self.place("lm", "Delta Tower", feat: true, pop: 10),
            Self.place("nbPlain", "Delta Depot", feat: false, pop: 99, interests: ["regionalCities"], subtype: subtype),
        ])
        #expect(search(c, "delta") == ["nbPlain", "nb", "lm"], "depot, hub, tower: the featured flag does not rank")
        #expect(search(c, "delta", interests: [.regionalCities]) == ["nbPlain", "nb", "lm"], "interest on: the same")
    }

    // MARK: Scope, group variant, empty query, cache

    @Test func theNameOrderHoldsInGlobalAndInHomeScopeAlike() throws {
        let c = try catalog([
            Self.place("usFilm", "Alpha Studio", feat: false, pop: 5, interests: ["filmLocations"]),
            Self.place("usPlain", "Alpha Pond", feat: false, pop: 99),
            Self.place("gbFilm", "Alpha Abbey", feat: false, pop: 4, interests: ["filmLocations"], codes: ["GB"]),
            Self.place("gbPlain", "Alpha Arch", feat: false, pop: 98, codes: ["GB"]),
        ])
        #expect(search(c, "alpha", interests: [.filmLocations]) == ["gbFilm", "gbPlain", "usPlain", "usFilm"], "abbey, arch, pond, studio")
        #expect(search(c, "alpha", scope: .home, home: "GB", interests: [.filmLocations]) == ["gbFilm", "gbPlain"])
        #expect(search(c, "alpha", scope: .home, home: "US", interests: [.filmLocations]) == ["usPlain", "usFilm"])
        #expect(search(c, "alpha", scope: .home, home: "GB") == ["gbFilm", "gbPlain"], "off: the same")
    }

    @Test func theGroupVariantRanksTheSameWay() throws {
        let c = try catalog([
            Self.place("a", "Alpha Studio", feat: false, pop: 5, interests: ["filmLocations"]),
            Self.place("b", "Alpha Pond", feat: false, pop: 99, interests: ["filmLocations"]),
            Self.place("c", "Alpha Arch", feat: true, pop: 50, interests: ["filmLocations"]),
        ])
        let on = c.places(in: .global, homeCountry: "US", group: .filmLocations, query: "alpha", interests: [.filmLocations]).map(\.id)
        #expect(on == ["c", "b", "a"], "arch, pond, studio")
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
        let on = ["plain", "film"], off = ["plain", "film"]   // the interest no longer changes the order (name: pond, studio)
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
        // The 23 are matched by a film title alone (tier 5). No place of the JSON catalog has a rating, so inside the tier the order is the
        // folded name, then the id, whatever is enabled and whatever the featured flag or popularity says.
        let filmOnly = on.filter { $0.films.contains { $0.lowercased().contains("game of thrones") } && !$0.name.lowercased().contains("game of thrones") }
        #expect(filmOnly.count == 23)
        let byName = filmOnly.sorted { let a = Catalog.fold($0.name), b = Catalog.fold($1.name); return a != b ? a < b : $0.id < $1.id }
        #expect(filmOnly.map(\.id) == byName.map(\.id), "enabled: folded name, then id")
        let offFilm = off.filter { expected.contains($0.id) }
        #expect(offFilm.map(\.id) == filmOnly.map(\.id), "disabled: the same order")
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
