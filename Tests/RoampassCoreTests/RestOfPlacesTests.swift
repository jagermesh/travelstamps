import Testing
import Foundation
@testable import RoampassCore

// UPDATED for owner decisions 2026-12-22/23 (ExploreRatingOrderTests has the rule): "More places" lists EVERY place of the scope that is visible
// under the other rules, whatever its featured flag (a place with a base group unless that group is hidden; a place of an enabled interest),
// ordered by the place's rating in the active context. The JSON fixtures here carry no ratings, so the order below is folded name, then id.
// Old text, kept for history, where it does not contradict that: Explore with an empty query: Suggested stay first, then ALL the other places of the scope follow and load page by page.
// Assumed Core API (name is my pick):
//   Catalog.restOfPlaces(in scope: Scope, homeCountry: String, kind: PlaceKind? = nil, interests: Set<Category> = [],
//                        hiddenBase: Set<Category> = [], excluding: Set<String> = [], offset: Int, limit: Int) -> [Place]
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
            + (feat ? "" : ",\"rps_featured\":false") + (retired ? ",\"retired\":true" : "") + iv + "}"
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

    private func rest(_ c: Catalog, _ scope: Scope = .global, home: String = "US", kind: PlaceKind? = nil, interests: Set<Category> = [],
                      hidden: Set<Category> = [], excluding: Set<String> = [], offset: Int = 0, limit: Int = 10_000) -> [String] {
        c.restOfPlaces(in: scope, homeCountry: home, kind: kind, enabled: Enabled.of(interests, hidden: hidden), excluding: excluding,
                       offset: offset, limit: limit).map(\.id)
    }

    // MARK: Content and order

    @Test func allListedPlacesAppearInFoldedNameThenIdOrderWhenNothingIsRated() throws {
        let c = try catalog()
        // Default (no interests): every place with a base group, featured or not (n1, n2 included); the Russian one is hidden in Global;
        // retired, cities and capitals (no base group, no enabled interest) out. No ratings: folded name, then id.
        #expect(rest(c) == ["f1", "f2", "n1", "n2", "f3", "np", "u2", "u1"], "Alpha, Beta, Delta, Echo, Gamma, Some Park, Union Bridge, Union Pier")
    }

    @Test func placesOfEnabledInterestsAreListedAmongTheOthersInTheSameOrder() throws {
        let c = try catalog()
        let r = rest(c, interests: [.castles, .mountains, .cities, .capitals])
        // Neither the featured flag nor popularity ranks any more: one list by folded name, then id (the city and the capital, which have
        // no base group, join through their enabled interests).
        #expect(r == ["f1", "f2", "cap", "n1", "n2", "f3", "city", "np", "u2", "u1"])
    }

    @Test func theCityAndCapitalRuleHoldsShownOnlyThroughAnEnabledInterest() throws {
        let c = try catalog()
        let none = rest(c)
        #expect(!none.contains("city") && !none.contains("cap") && !none.contains("cityu"))
        #expect(rest(c, interests: [.cities]).contains("city") && !rest(c, interests: [.cities]).contains("cap"))
        #expect(rest(c, interests: [.capitals]).contains("cap"))
        #expect(!rest(c, interests: Set(CategorySets.stored)).contains("cityu"), "untagged city is nowhere")
    }

    @Test func retiredPlacesAreNeverListed() throws {
        let c = try catalog()
        for interests in [Set<Category>(), Set(CategorySets.stored)] { #expect(!rest(c, interests: interests).contains("old")) }
    }

    @Test func categoriesOutsideEnabledAndKindFiltersAreRespected() throws {
        let c = try catalog()
        let noLandmarks = rest(c, hidden: [.landmarks])
        #expect(noLandmarks == ["np"])
        #expect(rest(c, kind: .national) == ["np"])
        #expect(Set(rest(c, kind: .landmark)) == ["f1", "f2", "f3", "n1", "n2", "u1", "u2"], "n1 and n2 are listed through their base group although not featured")
        #expect(rest(c, interests: [.castles], hidden: Set(Category.kindDerived)) == ["n1"], "an enabled interest shows even with every base group hidden")
    }

    @Test func scopeHomeAndGlobalDiffer() throws {
        let c = try catalog()
        #expect(Set(rest(c, .home, home: "GB")) == ["u1", "u2"])
        #expect(Set(rest(c, .home, home: "FR")) == ["u2"])
        #expect(Set(rest(c, .home, home: "US")) == ["f1", "f2", "f3", "n1", "n2", "np"])
        #expect(rest(c, .home, home: "GB") != rest(c, .global, home: "GB"))
        #expect(Set(rest(c, .home, home: "GB", interests: [.capitals])) == ["u1", "u2", "cap"])
    }

    @Test func russianPlacesAreHiddenInGlobalButListedWhenRussiaIsTheScope() throws {
        let c = try catalog()
        #expect(!rest(c).contains("ru"))
        #expect(rest(c, .home, home: "RU") == ["ru"])
        #expect(!c.popular(in: .global, homeCountry: "US", kind: nil, limit: 100, excluding: [], enabled: Enabled.of()).map(\.id).contains("ru"))
        #expect(c.popular(in: .home, homeCountry: "RU", kind: nil, limit: 100, excluding: [], enabled: Enabled.of()).map(\.id) == ["ru"])
    }

    // MARK: Paging

    @Test(arguments: [1, 2, 3, 5, 7, 100])
    func concatenatedPagesEqualTheFullList(_ size: Int) throws {
        let c = try catalog()
        let interests: Set<Category> = [.castles, .mountains, .cities]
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
        let suggested = Set(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 3, excluding: [], enabled: Enabled.of()).map(\.id))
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
        let suggested = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 3, excluding: [], enabled: Enabled.of()).map(\.id)
        let marked = try #require(suggested.first)
        // Next load: it is visited (and still shown in position by the UI, out of Core's hands), so it is in `excluding`.
        let nextSuggested = Set(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 3, excluding: [marked], enabled: Enabled.of()).map(\.id))
        let r = rest(c, excluding: nextSuggested.union([marked]))
        #expect(!r.contains(marked) && Set(r).isDisjoint(with: nextSuggested))
    }

    @Test func suggestedPlusRestCoverEveryShownUnvisitedPlaceExactlyOnce() throws {
        let c = try catalog()
        let interests: Set<Category> = [.cities, .castles]
        let visited: Set<String> = ["u1"]
        let suggested = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 4, excluding: visited, enabled: Enabled.of(interests)).map(\.id)
        let r = rest(c, interests: interests, excluding: visited.union(suggested))
        #expect(Set(r).count == r.count && Set(r).isDisjoint(with: suggested))
        // Everything listed for [cities, castles] except the visited u1: the base-group places (featured or not), and the city (interest).
        let everything: Set<String> = ["f1", "f2", "f3", "n1", "n2", "u2", "np", "city"]
        #expect(Set(suggested + r) == everything)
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
        func page(_ c: Catalog, offset: Int) -> () -> Void { { _ = c.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, enabled: Enabled.of([], hidden: []), excluding: [], offset: offset, limit: 50) } }
        let a = Self.best(page(small, offset: 0)), b = Self.best(page(large, offset: 0))
        #expect(Double(b) < 3.5 * Double(max(a, 1)), "first page: \(a) ns -> \(b) ns")
        let a2 = Self.best(page(small, offset: 5_000)), b2 = Self.best(page(large, offset: 10_000))
        #expect(Double(b2) < 3.5 * Double(max(a2, 1)), "deep page: \(a2) ns -> \(b2) ns")
        // Correctness at size: pages never overlap.
        let p1 = large.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, enabled: Enabled.of([], hidden: []), excluding: [], offset: 0, limit: 50)
        let p2 = large.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, enabled: Enabled.of([], hidden: []), excluding: [], offset: 50, limit: 50)
        #expect(p1.count == 50 && p2.count == 50 && Set(p1.map(\.id)).isDisjoint(with: p2.map(\.id)))
    }

    // MARK: Real catalog

    /// Exactly the app defaults (AppSettings.defaultGroups = national parks, landmarks, iconic cities): `interests` is [.cities] and
    /// `hiddenBase` is every other base group.
    private static let appInterests: Set<Category> = [.cities]
    private static let appHidden = Set(Category.kindDerived).subtracting([.nationalParks, .landmarks])

    /// Independent oracle of what "More places" lists for the app defaults (no featured requirement any more): the non-retired, non-umbrella
    /// places of the scope with an enabled interest or with a base group that is not hidden.
    private static func listedIDs(_ c: Catalog, home: String?, interests: Set<Category>, hidden: Set<Category>) -> Set<String> {
        Set(c.places.filter { p in
            guard !p.retired, !p.umbrella else { return false }
            if let home { if !p.countryCodes.contains(home) { return false } } else if p.isCountryOnly { return false }
            if p.interests.contains(where: interests.contains) { return true }
            return p.hasKindCategory && !hidden.contains(p.kindCategory!)
        }.map(\.id))
    }

    @Test func realCatalogHomeGBWithAppDefaultsIsFullyCoveredBySuggestedAndTheRestHasNoDuplicates() throws {
        let c = try CatalogDataTests.load()
        let (interests, hidden) = (Self.appInterests, Self.appHidden)
        let suggested = c.popular(in: .home, homeCountry: "GB", kind: nil, limit: 40, excluding: [], enabled: Enabled.of(interests, hidden: hidden))
        let ids = Set(suggested.map(\.id))
        let all = c.restOfPlaces(in: .home, homeCountry: "GB", kind: nil, enabled: Enabled.of(interests, hidden: hidden), excluding: [], offset: 0, limit: 100_000)
        let rest = c.restOfPlaces(in: .home, homeCountry: "GB", kind: nil, enabled: Enabled.of(interests, hidden: hidden), excluding: ids, offset: 0, limit: 100_000)
        let expected = Self.listedIDs(c, home: "GB", interests: interests, hidden: hidden)
        #expect(Set(all.map(\.id)) == expected && all.count == expected.count, "listed places for GB with the app defaults: \(all.count) vs \(expected.count)")
        let featured = c.places(in: .home, homeCountry: "GB", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of(interests, hidden: hidden)).count
        #expect(all.count > featured, "the list is wider than the featured places (\(all.count) vs \(featured))")
        #expect(suggested.count <= 40 && Set(rest.map(\.id)).isDisjoint(with: ids) && Set(rest.map(\.id)).count == rest.count)
        #expect(suggested.count + rest.count >= all.count - 1, "Suggested + rest cover the listed places (RU rule aside)")
        #expect(all.allSatisfy { $0.countryCodes.contains("GB") && !$0.retired })
    }

    @Test func realCatalogWorldwideWithAppDefaultsHasALongOrderedRestAfterFortySuggested() throws {
        let c = try CatalogDataTests.load()
        let (interests, hidden) = (Self.appInterests, Self.appHidden)
        let suggested = c.popular(in: .global, homeCountry: "GB", kind: nil, limit: 40, excluding: [], enabled: Enabled.of(interests, hidden: hidden))
        #expect(suggested.count == 40)
        let ids = Set(suggested.map(\.id))
        let rest = c.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, enabled: Enabled.of(interests, hidden: hidden), excluding: ids, offset: 0, limit: 100_000)
        let expected = Self.listedIDs(c, home: nil, interests: interests, hidden: hidden).subtracting(ids)
        #expect(Set(rest.map(\.id)) == expected && rest.count == expected.count, "worldwide rest with the app defaults: \(rest.count) vs \(expected.count)")
        #expect(Set(rest.map(\.id)).count == rest.count && Set(rest.map(\.id)).isDisjoint(with: ids))
        let page1 = c.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, enabled: Enabled.of(interests, hidden: hidden), excluding: ids, offset: 0, limit: 100)
        let page2 = c.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, enabled: Enabled.of(interests, hidden: hidden), excluding: ids, offset: 100, limit: 100)
        #expect(page1 + page2 == Array(rest.prefix(200)))
        // The JSON catalog carries no ratings: one list by folded name (byte order), then id; the featured flag and popularity do not rank.
        func before(_ a: Place, _ b: Place) -> Bool {
            let x = Catalog.fold(a.name), y = Catalog.fold(b.name)
            return x == y ? a.id < b.id : x.utf8.lexicographicallyPrecedes(y.utf8)
        }
        let bad = zip(rest, rest.dropFirst()).first { !before($0, $1) }
        #expect(bad == nil, "first order violation: \(String(describing: bad.map { ($0.0.id, $0.0.name, $0.1.id, $0.1.name) }))")
        #expect(rest.contains { !$0.isFeatured }, "non-featured places are listed")
    }

    // Owner decision: places listing RU are featured on merit again but hidden in every Global browse surface (RussiaScopeTests).
    @Test func realCatalogRussianPlacesAreNotSuggestedAndNotInTheRestWithoutInterests() throws {
        let c = try CatalogDataTests.load()
        let suggested = c.popular(in: .global, homeCountry: "GB", kind: nil, limit: 40, excluding: [], enabled: Enabled.of())
        #expect(suggested.allSatisfy { !$0.countryCodes.contains("RU") })
        let r = c.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, enabled: Enabled.of([], hidden: []), excluding: Set(suggested.map(\.id)), offset: 0, limit: 100_000)
        #expect(!r.contains { $0.countryCodes.contains("RU") }, "RU places in the rest: \(r.filter { $0.countryCodes.contains("RU") }.prefix(3).map(\.name))")
        #expect(Set(r.map(\.id)).count == r.count)
    }

    @Test(arguments: [("wd:Q649", "Moscow", "Moscow"), ("wd:Q132783", "Hermitage Museum", "Hermitage")])
    func russianPlacesAreReachableBySearchWhenRussiaIsTheScopeOnly(_ row: (String, String, String)) throws {
        let c = try CatalogDataTests.load()
        let hits = c.places(in: .home, homeCountry: "RU", kind: nil, query: row.2, enabled: Enabled.of())
        #expect(hits.contains { $0.id == row.0 }, "\(row.1) not found by searching \(row.2) with Russia as the scope")
        #expect(!c.places(in: .global, homeCountry: "GB", kind: nil, query: row.2, enabled: Enabled.of()).contains { $0.id == row.0 }, "\(row.1) must not show in Global")
    }

    @Test func russianPlacesAppearInTheListOfTheirEnabledInterestWhenRussiaIsTheScope() throws {
        let c = try CatalogDataTests.load()
        // Moscow carries capitals and cities; the Hermitage carries museums.
        for (id, name, interest) in [("wd:Q649", "Moscow", Category.capitals), ("wd:Q649", "Moscow", .cities), ("wd:Q132783", "Hermitage Museum", .museums)] {
            let rest = c.restOfPlaces(in: .home, homeCountry: "RU", kind: nil, enabled: Enabled.of([interest], hidden: Set(Category.kindDerived)), excluding: [], offset: 0, limit: 100_000)
            #expect(rest.contains { $0.id == id }, "\(name) missing from the Russian rest list with \(interest) enabled")
            let global = c.restOfPlaces(in: .global, homeCountry: "GB", kind: nil, enabled: Enabled.of([interest], hidden: Set(Category.kindDerived)), excluding: [], offset: 0, limit: 100_000)
            #expect(!global.contains { $0.id == id }, "\(name) must not be in the Global rest list")
        }
    }

    @Test func aVisitToARussianPlaceStillCountsInStatsAndTheJourney() throws {
        let c = try CatalogDataTests.load()
        let v = [AwardFixture.visit("wd:Q649", day: 1)]
        let s = Progress.summary(catalog: c, visits: v, scope: .global, homeCountry: "GB", enabled: Enabled.of())
        // Measured: the visit lands in `visited` (not extra), so only the sum is pinned.
        #expect(s.visited + s.extraVisited == 1, "visited \(s.visited), extra \(s.extraVisited)")
        #expect(ActivityJournal.build(visits: v, catalog: c, homeCountry: "GB").contains { $0.id == "visited:wd:Q649" })
    }
}
