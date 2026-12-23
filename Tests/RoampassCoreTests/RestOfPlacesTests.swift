import Testing
import Foundation
@testable import RoampassCore

// Explore with an empty query: Suggested stay first, then ALL the other places of the scope follow and load page by page.
// Assumed Core API (name is my pick):
//   Catalog.restOfPlaces(in scope: Scope, homeCountry: String, kind: PlaceKind? = nil, interests: Set<Interest> = [],
//                        hiddenBase: Set<PlaceGroup> = [], excluding: Set<String> = [], offset: Int, limit: Int) -> [Place]
// `excluding` is the union of the ids of the Suggested list shown and of the visited place ids (the caller passes visit.placeID,
// so aliases and check-ins are included); ids are resolved through the alias map like `popular(excluding:)`.
// Result: every place shown for the scope / interests / hiddenBase / kind (same rules as the category lists: isShown, Home =
// country filter, retired out, city/capital only through an enabled interest), WITHOUT the Suggested restrictions (Russian
// places are included), minus `excluding`, ordered featured first, then popularity descending, folded name, id.
struct RestOfPlacesTests {
    private static func place(_ id: String, _ name: String, pop: Int = 0, feat: Bool = true, codes: [String] = ["US"],
                              kind: String = "landmark", subtype: String = "tower", interests: [String] = [], retired: Bool = false) -> String {
        let cc = codes.map { "\"\($0)\"" }.joined(separator: ",")
        let iv = interests.isEmpty ? "" : ",\"interests\":[\(interests.map { "\"\($0)\"" }.joined(separator: ","))]"
        return "{\"id\":\"\(id)\",\"name\":\"\(name)\",\"countryCodes\":[\(cc)],\"kind\":\"\(kind)\",\"subtype\":\"\(subtype)\","
            + "\"biome\":\"forest\",\"latitude\":10,\"longitude\":20,\"pop\":\(pop)"
            + (feat ? "" : ",\"feat\":false") + (retired ? ",\"retired\":true" : "") + iv + "}"
    }

    /// A mix: featured and non-featured, several countries, a Russian place, a city, a capital, a retired place, interests.
    private func catalog(extra: [String] = [], aliases: String? = nil) throws -> Catalog {
        let places = [
            Self.place("f1", "Alpha Tower", pop: 50), Self.place("f2", "Beta Tower", pop: 90), Self.place("f3", "Gamma Tower", pop: 90),
            Self.place("n1", "Delta Castle", pop: 99, feat: false, interests: ["castles"]),
            Self.place("n2", "Echo Hill", pop: 10, feat: false, interests: ["mountains"]),
            Self.place("u1", "Union Pier", pop: 5, codes: ["GB"]), Self.place("u2", "Union Bridge", pop: 70, codes: ["GB", "FR"]),
            Self.place("ru", "Kremlin Walls", pop: 95, codes: ["RU"]),
            Self.place("city", "Metropolis", pop: 100, subtype: "city", interests: ["cities"]),
            Self.place("cityu", "Untagged Town", pop: 80, subtype: "city"),
            Self.place("cap", "Capitalia", pop: 60, codes: ["GB"], subtype: "capital", interests: ["capitals"]),
            Self.place("old", "Old Gone", pop: 40, retired: true),
            Self.place("np", "Some Park", pop: 20, kind: "national", subtype: "national_park"),
        ] + extra
        let profiles = [TestFixtures.usProfile, TestFixtures.chProfile, TestFixtures.frProfile, TestFixtures.aqProfile].joined(separator: ",")
        let a = aliases.map { ",\"aliases\":\($0)" } ?? ""
        return try Catalog.decode(from: Data("{\"places\":[\(places.joined(separator: ","))],\"countries\":[\(profiles)]\(a)}".utf8))
    }

    private func rest(_ c: Catalog, _ scope: Scope = .global, home: String = "US", kind: PlaceKind? = nil, interests: Set<Interest> = [],
                      hidden: Set<PlaceGroup> = [], excluding: Set<String> = [], offset: Int = 0, limit: Int = 10_000) -> [String] {
        c.restOfPlaces(in: scope, homeCountry: home, kind: kind, interests: interests, hiddenBase: hidden, excluding: excluding,
                       offset: offset, limit: limit).map(\.id)
    }

    // MARK: Content and order

    @Test func allShownPlacesAppearFeaturedFirstThenPopularityThenNameThenId() throws {
        let c = try catalog()
        // Default (no interests): the featured, non-city places; the Russian one is hidden in Global; retired and untagged city out.
        #expect(rest(c) == ["f2", "f3", "u2", "f1", "np", "u1"], "pop 90 (Beta, Gamma), 70, 50, 20, 5")
    }

    @Test func nonFeaturedPlacesOfEnabledInterestsFollowTheFeaturedOnesInTheirOwnOrder() throws {
        let c = try catalog()
        let r = rest(c, interests: [.castles, .mountains, .cities, .capitals])
        // The featured FLAG alone decides (like search): a featured city / capital (no base group) ranks with the featured
        // places by popularity, ahead of every non-featured one: city 100, ru 95, f2 / f3 90, u2 70, cap 60, f1 50, np 20, u1 5;
        // then the non-featured n1 99 and n2 10.
        #expect(r == ["city", "f2", "f3", "u2", "cap", "f1", "np", "u1", "n1", "n2"])
    }

    @Test func theCityAndCapitalRuleHoldsShownOnlyThroughAnEnabledInterest() throws {
        let c = try catalog()
        let none = rest(c)
        #expect(!none.contains("city") && !none.contains("cap") && !none.contains("cityu"))
        #expect(rest(c, interests: [.cities]).contains("city") && !rest(c, interests: [.cities]).contains("cap"))
        #expect(rest(c, interests: [.capitals]).contains("cap"))
        #expect(!rest(c, interests: Set(Interest.allCases)).contains("cityu"), "untagged city is nowhere")
    }

    @Test func retiredPlacesAreNeverListed() throws {
        let c = try catalog()
        for interests in [Set<Interest>(), Set(Interest.allCases)] { #expect(!rest(c, interests: interests).contains("old")) }
    }

    @Test func hiddenBaseGroupsAndKindFiltersAreRespected() throws {
        let c = try catalog()
        let noLandmarks = rest(c, hidden: [.landmarks])
        #expect(noLandmarks == ["np"])
        #expect(rest(c, kind: .national) == ["np"])
        #expect(Set(rest(c, kind: .landmark)) == ["f2", "f3", "u2", "f1", "u1"])
        #expect(rest(c, interests: [.castles], hidden: Set(PlaceGroup.baseGroups)) == ["n1"], "an enabled interest shows even with every base group hidden")
    }

    @Test func scopeHomeAndGlobalDiffer() throws {
        let c = try catalog()
        #expect(Set(rest(c, .home, home: "GB")) == ["u1", "u2"])
        #expect(Set(rest(c, .home, home: "FR")) == ["u2"])
        #expect(Set(rest(c, .home, home: "US")) == ["f1", "f2", "f3", "np"])
        #expect(rest(c, .home, home: "GB") != rest(c, .global, home: "GB"))
        #expect(Set(rest(c, .home, home: "GB", interests: [.capitals])) == ["u1", "u2", "cap"])
    }

    @Test func russianPlacesAreHiddenInGlobalButListedWhenRussiaIsTheScope() throws {
        let c = try catalog()
        #expect(!rest(c).contains("ru"))
        #expect(rest(c, .home, home: "RU") == ["ru"])
        #expect(!c.popular(in: .global, homeCountry: "US", kind: nil, limit: 100, excluding: []).map(\.id).contains("ru"))
        #expect(c.popular(in: .home, homeCountry: "RU", kind: nil, limit: 100, excluding: []).map(\.id) == ["ru"])
    }

    // MARK: Paging

    @Test(arguments: [1, 2, 3, 5, 7, 100])
    func concatenatedPagesEqualTheFullList(_ size: Int) throws {
        let c = try catalog()
        let interests: Set<Interest> = [.castles, .mountains, .cities]
        let full = rest(c, interests: interests)
        var pages: [String] = []
        var offset = 0
        while true {
            let page = rest(c, interests: interests, offset: offset, limit: size)
            #expect(page.count <= size)
            if page.isEmpty { break }
            pages += page
            offset += size
        }
        #expect(pages == full && Set(pages).count == pages.count, "no duplicates")
    }

    @Test func offsetBeyondTheEndAndLimitZeroGiveNothing() throws {
        let c = try catalog()
        let n = rest(c).count
        #expect(rest(c, offset: n).isEmpty && rest(c, offset: n + 50).isEmpty && rest(c, offset: Int.max / 2).isEmpty)
        #expect(rest(c, offset: 0, limit: 0).isEmpty && rest(c, offset: 3, limit: 0).isEmpty)
        #expect(rest(c, offset: n - 1, limit: 5).count == 1)
        #expect(rest(c, limit: 3).count == 3 && rest(c, limit: 3) == Array(rest(c).prefix(3)))
    }

    @Test func theResultIsDeterministicAndIndependentOfTheExcludingSetOrder() throws {
        let c = try catalog()
        #expect(rest(c, interests: [.castles]) == rest(c, interests: [.castles]))
        #expect(rest(c, excluding: ["f1", "f2", "ru"]) == rest(c, excluding: ["ru", "f2", "f1"]))
        #expect(rest(c, excluding: ["f1", "f2", "ru"]) == rest(c).filter { !["f1", "f2", "ru"].contains($0) })
    }

    // MARK: Suggested, visited, aliases

    @Test func suggestedAndVisitedPlacesAreExcluded() throws {
        let c = try catalog()
        let suggested = Set(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 3, excluding: []).map(\.id))
        let r = rest(c, excluding: suggested)
        #expect(Set(r).isDisjoint(with: suggested))
        #expect(r == rest(c).filter { !suggested.contains($0) })
        #expect(!rest(c, excluding: ["u1"]).contains("u1"))
    }

    @Test func markingAPlaceRemovesItFromTheRestOnTheNextCall() throws {
        let c = try catalog()
        let before = rest(c)
        let marked = try #require(before.last)
        let after = rest(c, excluding: [marked])
        #expect(after == Array(before.dropLast()) && !after.contains(marked))
    }

    @Test func aPlaceThatLeftTheSuggestedListBecauseItWasMarkedNeverReappearsInTheRest() throws {
        let c = try catalog()
        let suggested = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 3, excluding: []).map(\.id)
        let marked = try #require(suggested.first)
        // Next load: it is visited (and still shown in position by the UI, out of Core's hands), so it is in `excluding`.
        let nextSuggested = Set(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 3, excluding: [marked]).map(\.id))
        let r = rest(c, excluding: nextSuggested.union([marked]))
        #expect(!r.contains(marked) && Set(r).isDisjoint(with: nextSuggested))
    }

    @Test func suggestedPlusRestCoverEveryShownUnvisitedPlaceExactlyOnce() throws {
        let c = try catalog()
        let interests: Set<Interest> = [.cities, .castles]
        let visited: Set<String> = ["u1"]
        let suggested = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 4, excluding: visited, interests: interests).map(\.id)
        let r = rest(c, interests: interests, excluding: visited.union(suggested))
        #expect(Set(r).count == r.count && Set(r).isDisjoint(with: suggested))
        let everything = c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, interests: interests)
            .map(\.id).filter { !visited.contains($0) }
        #expect(Set(suggested + r) == Set(everything))
        #expect(suggested.count + r.count == everything.count)
    }

    @Test func visitedPlacesStoredUnderAnAliasAreExcludedToo() throws {
        let c = try catalog(aliases: "{\"f-old\":\"f1\"}")
        #expect(rest(c).contains("f1"))
        #expect(!rest(c, excluding: ["f-old"]).contains("f1"), "a visit saved under the dropped id hides the kept place")
        #expect(rest(c, excluding: ["f-old"]) == rest(c, excluding: ["f1"]))
    }

    // MARK: Performance (relative, thread CPU time)

    private static func cpu() -> UInt64 { clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) }
    private static func best(_ body: () -> Void) -> UInt64 {
        body()
        return (0..<3).map { _ -> UInt64 in let s = cpu(); body(); return cpu() - s }.min() ?? 0
    }

    private func big(_ n: Int) throws -> Catalog {
        try catalog(extra: (0..<n).map { Self.place(String(format: "b%06d", $0), "Big \($0 % 997) \($0)", pop: $0 % 311, feat: $0 % 3 != 0,
                                                    codes: [["US", "GB", "FR"][$0 % 3]]) })
    }

    @Test func aPageCostScalesRoughlyLinearlyWithTheCatalogSize() throws {
        let small = try big(9_000), large = try big(18_000)
        func page(_ c: Catalog, offset: Int) -> () -> Void { { _ = c.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, interests: [], hiddenBase: [], excluding: [], offset: offset, limit: 50) } }
        let a = Self.best(page(small, offset: 0)), b = Self.best(page(large, offset: 0))
        #expect(Double(b) < 3.5 * Double(max(a, 1)), "first page: \(a) ns -> \(b) ns")
        let a2 = Self.best(page(small, offset: 5_000)), b2 = Self.best(page(large, offset: 10_000))
        #expect(Double(b2) < 3.5 * Double(max(a2, 1)), "deep page: \(a2) ns -> \(b2) ns")
        // Correctness at size: pages never overlap.
        let p1 = large.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, interests: [], hiddenBase: [], excluding: [], offset: 0, limit: 50)
        let p2 = large.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, interests: [], hiddenBase: [], excluding: [], offset: 50, limit: 50)
        #expect(p1.count == 50 && p2.count == 50 && Set(p1.map(\.id)).isDisjoint(with: p2.map(\.id)))
    }

    // MARK: Real catalog

    /// Exactly the app defaults (AppSettings.defaultGroups = national parks, landmarks, iconic cities): `interests` is [.cities] and
    /// `hiddenBase` is every other base group.
    private static let appInterests: Set<Interest> = [.cities]
    private static let appHidden = Set(PlaceGroup.baseGroups).subtracting([.nationalParks, .landmarks])

    @Test func realCatalogHomeGBWithAppDefaultsIsFullyCoveredBySuggestedAndTheRestHasNoDuplicates() throws {
        let c = try CatalogDataTests.load()
        let (interests, hidden) = (Self.appInterests, Self.appHidden)
        let suggested = c.popular(in: .home, homeCountry: "GB", kind: nil, limit: 40, excluding: [], interests: interests, hiddenBase: hidden)
        let ids = Set(suggested.map(\.id))
        let all = c.restOfPlaces(in: .home, homeCountry: "GB", kind: nil, interests: interests, hiddenBase: hidden, excluding: [], offset: 0, limit: 100_000)
        let rest = c.restOfPlaces(in: .home, homeCountry: "GB", kind: nil, interests: interests, hiddenBase: hidden, excluding: ids, offset: 0, limit: 100_000)
        // AI flag catalog: 187 shown places for GB with the app defaults (measured after the 64 named-art overrides; 168 before them; 146 before the film places and the owner's landmarks), bound with a margin.
        #expect((190...240).contains(all.count), "shown places for GB with the app defaults: \(all.count)")   // measured 212 after audit phase 1 (187 before);
        #expect(suggested.count <= 40 && Set(rest.map(\.id)).isDisjoint(with: ids) && Set(rest.map(\.id)).count == rest.count)
        #expect(suggested.count + rest.count >= all.count - 1, "Suggested + rest cover the shown places (RU rule aside)")
        #expect(all.allSatisfy { $0.countryCodes.contains("GB") && !$0.retired })
    }

    @Test func realCatalogWorldwideWithAppDefaultsHasALongOrderedRestAfterFortySuggested() throws {
        let c = try CatalogDataTests.load()
        let (interests, hidden) = (Self.appInterests, Self.appHidden)
        let suggested = c.popular(in: .global, homeCountry: "GB", kind: nil, limit: 40, excluding: [], interests: interests, hiddenBase: hidden)
        #expect(suggested.count == 40)
        let ids = Set(suggested.map(\.id))
        let rest = c.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, interests: interests, hiddenBase: hidden, excluding: ids, offset: 0, limit: 100_000)
        #expect((5_090...5_400).contains(rest.count), "worldwide rest with the app defaults: \(rest.count)")   // measured 5,243 after audit phase 3 (5,005 after phase 2; 4,704 after phase 1);   // measured 4,406 (4,216 before the 64 named-art overrides made more places featured, hence shown)
        #expect(Set(rest.map(\.id)).count == rest.count && Set(rest.map(\.id)).isDisjoint(with: ids))
        let page1 = c.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, interests: interests, hiddenBase: hidden, excluding: ids, offset: 0, limit: 100)
        let page2 = c.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, interests: interests, hiddenBase: hidden, excluding: ids, offset: 100, limit: 100)
        #expect(page1 + page2 == Array(rest.prefix(200)))
        let featured = rest.prefix { $0.isFeatured }
        let bad = zip(featured, featured.dropFirst()).first { $0.popularity < $1.popularity }
        #expect(bad == nil, "rest \(rest.count); first order violation: \(String(describing: bad.map { ($0.0.id, $0.0.popularity, $0.1.id, $0.1.popularity) }))")
        if let i = rest.firstIndex(where: { !$0.isFeatured }) { #expect(!rest[i...].contains { $0.isFeatured }) }
    }

    // Owner decision: places listing RU are featured on merit again but hidden in every Global browse surface (RussiaScopeTests).
    @Test func realCatalogRussianPlacesAreNotSuggestedAndNotInTheRestWithoutInterests() throws {
        let c = try CatalogDataTests.load()
        let suggested = c.popular(in: .global, homeCountry: "GB", kind: nil, limit: 40, excluding: [])
        #expect(suggested.allSatisfy { !$0.countryCodes.contains("RU") })
        let r = c.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, interests: [], hiddenBase: [], excluding: Set(suggested.map(\.id)), offset: 0, limit: 100_000)
        #expect(!r.contains { $0.countryCodes.contains("RU") }, "RU places in the rest: \(r.filter { $0.countryCodes.contains("RU") }.prefix(3).map(\.name))")
        #expect(Set(r.map(\.id)).count == r.count)
    }

    @Test(arguments: [("wd:Q649", "Moscow", "Moscow"), ("wd:Q132783", "Hermitage Museum", "Hermitage")])
    func russianPlacesAreReachableBySearchWhenRussiaIsTheScopeOnly(_ row: (String, String, String)) throws {
        let c = try CatalogDataTests.load()
        let hits = c.places(in: .home, homeCountry: "RU", kind: nil, query: row.2)
        #expect(hits.contains { $0.id == row.0 }, "\(row.1) not found by searching \(row.2) with Russia as the scope")
        #expect(!c.places(in: .global, homeCountry: "GB", kind: nil, query: row.2).contains { $0.id == row.0 }, "\(row.1) must not show in Global")
    }

    @Test func russianPlacesAppearInTheListOfTheirEnabledInterestWhenRussiaIsTheScope() throws {
        let c = try CatalogDataTests.load()
        // Moscow carries capitals and cities; the Hermitage carries museums.
        for (id, name, interest) in [("wd:Q649", "Moscow", Interest.capitals), ("wd:Q649", "Moscow", .cities), ("wd:Q132783", "Hermitage Museum", .museums)] {
            let rest = c.restOfPlaces(in: .home, homeCountry: "RU", kind: nil, interests: [interest], hiddenBase: Set(PlaceGroup.baseGroups), excluding: [], offset: 0, limit: 100_000)
            #expect(rest.contains { $0.id == id }, "\(name) missing from the Russian rest list with \(interest) enabled")
            let global = c.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, interests: [interest], hiddenBase: Set(PlaceGroup.baseGroups), excluding: [], offset: 0, limit: 100_000)
            #expect(!global.contains { $0.id == id }, "\(name) must not be in the Global rest list")
        }
    }

    @Test func aVisitToARussianPlaceStillCountsInStatsAndTheJourney() throws {
        let c = try CatalogDataTests.load()
        let v = [AwardFixture.visit("wd:Q649", day: 1)]
        let s = Progress.summary(catalog: c, visits: v, scope: .global, homeCountry: "GB")
        // Measured: the visit lands in `visited` (not extra), so only the sum is pinned.
        #expect(s.visited + s.extraVisited == 1, "visited \(s.visited), extra \(s.extraVisited)")
        #expect(ActivityJournal.build(visits: v, catalog: c, homeCountry: "GB").contains { $0.id == "visited:wd:Q649" })
    }
}
