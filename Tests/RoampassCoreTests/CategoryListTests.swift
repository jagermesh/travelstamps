import Testing
import Foundation
@testable import RoampassCore

// Category lists (the list behind a chip such as Waterfalls or National Parks), owner decisions 2026-12-22/23: a category list is ALL the
// places of the category in scope, ordered by the place's rating in the active context (ExploreRatingOrderTests has the rating rules), not
// "featured first". The JSON fixtures here carry no ratings, so the order in this file is folded name, then id.
//
// API (extension of Catalog, Roampass/Core; pure, no UI):
//   categoryPlaces(in:homeCountry:group:enabled:offset:limit:visitedIDs:)   one category
//   categoryPlaces(in:homeCountry:groups:enabled:offset:limit:visitedIDs:)  several categories: the union without duplicates
// A category outside `enabled` gives [] (alone), and contributes nothing to a union. `offset` / `limit` page through the result;
// an offset past the end or limit 0 give []. The order is cached per (scope, home, group(s), enabled), never sorted per call.
// Expected lists are hand-written wherever the fixture is small; "oracle" comparisons are extra checks, not the only ones.
struct CategoryListTests {
    // MARK: Fixtures

    private static func place(_ id: String, _ name: String, pop: Int = 0, feat: Bool = true, codes: [String] = ["US"],
                              kind: String = "landmark", subtype: String = "tower", interests: [String] = [], retired: Bool = false) -> String {
        let cc = codes.map { "\"\($0)\"" }.joined(separator: ",")
        let iv = interests.isEmpty ? "" : ",\"interests\":[\(interests.map { "\"\($0)\"" }.joined(separator: ","))]"
        return "{\"id\":\"\(id)\",\"name\":\"\(name)\",\"countryCodes\":[\(cc)],\"kind\":\"\(kind)\",\"subtype\":\"\(subtype)\","
            + "\"biome\":\"forest\",\"latitude\":10,\"longitude\":20,\"pop\":\(pop)"
            + (feat ? "" : ",\"rps_featured\":false") + (retired ? ",\"retired\":true" : "") + iv + "}"
    }

    /// Landmarks (featured and not, two countries, a Russian one, a retired one), national parks, and castles (an interest group) that are also landmarks.
    private static func catalog() throws -> Catalog {
        let places = [
            place("l1", "Zulu Tower", pop: 10), place("l2", "Alpha Tower", pop: 30), place("l3", "Mike Tower", pop: 30),
            place("l4", "Bravo Tower", pop: 90, feat: false), place("l5", "Yankee Tower", pop: 5, feat: false), place("l6", "Echo Tower", pop: 90, feat: false),
            place("l7", "Gone Tower", pop: 99, retired: true), place("l8", "Gone Too", pop: 99, feat: false, retired: true),
            place("g1", "Union Pier", pop: 40, codes: ["GB"]), place("g2", "Union Bridge", pop: 20, feat: false, codes: ["GB", "FR"]),
            place("ru", "Kremlin Walls", pop: 95, codes: ["RU"]), place("ru2", "Kremlin Gate", pop: 50, feat: false, codes: ["RU"]),
            place("n1", "Some Park", pop: 20, kind: "national", subtype: "national_park"), place("n2", "Other Park", pop: 70, feat: false, kind: "national", subtype: "national_park"),
            place("n3", "Third Park", pop: 15, kind: "national", subtype: "national_park"),
            // Tie-break fixtures (all featured landmarks, popularity 7): equal name and popularity (ids listed out of order), and accent folding.
            place("t9", "Tie Tower", pop: 7), place("t1", "Tie Tower", pop: 7),
            place("e2", "Étoile Tower", pop: 7), place("e9", "Etoile Tower", pop: 7), place("e3", "Eagle Tower", pop: 7), place("e4", "Fox Tower", pop: 7),
            // "Abbey Castle" is the most popular castle, not featured, and sorts FIRST by name: an interest bucket stored by name is not featured-first.
            place("c0", "Abbey Castle", pop: 95, feat: false, interests: ["castles"]),
            place("c1", "Delta Castle", pop: 60, interests: ["castles"]), place("c2", "Fox Castle", pop: 80, feat: false, interests: ["castles"]),
            place("c3", "Hill Castle", pop: 25, feat: false, kind: "national", subtype: "national_park", interests: ["castles"]),
        ]
        return try TestFixtures.catalog(places: places, profiles: [TestFixtures.usProfile, TestFixtures.chProfile, TestFixtures.frProfile, TestFixtures.aqProfile])
    }

    private static func ids(_ places: [Place]) -> [String] { places.map(\.id) }

    /// Folded name (byte order), then id: the order of unrated places.
    private static func byName(_ ps: [Place]) -> [Place] {
        ps.sorted { a, b in
            let x = Catalog.fold(a.name), y = Catalog.fold(b.name)
            return x == y ? a.id < b.id : x.utf8.lexicographicallyPrecedes(y.utf8)
        }
    }

    /// The list of one group, spelled out: every place of the group's full list, in the order of unrated places.
    private static func oracle(_ c: Catalog, _ scope: Scope, _ home: String, _ group: Category, interests: Set<Category> = [], hidden: Set<Category> = []) -> [Place] {
        if hidden.contains(group) && Category.kindDerived.contains(group) { return [] }   // the owner switched the category off
        return byName(c.places(in: scope, homeCountry: home, group: group, query: "", featuredOnly: false, enabled: Enabled.of(interests, hidden: hidden)))
    }

    private static func oracleUnion(_ c: Catalog, _ scope: Scope, _ home: String, _ groups: Set<Category>, interests: Set<Category> = [], hidden: Set<Category> = []) -> [Place] {
        var seen = Set<String>(), union: [Place] = []
        for g in Category.allCases where groups.contains(g) && !(hidden.contains(g) && Category.kindDerived.contains(g)) {
            for p in c.places(in: scope, homeCountry: home, group: g, query: "", featuredOnly: false, enabled: Enabled.of(interests, hidden: hidden)) where seen.insert(p.id).inserted { union.append(p) }
        }
        return byName(union)
    }

    // MARK: One group

    @Test func theListIsEveryPlaceOfTheGroupNotOnlyTheFeaturedOnesAndNotFeaturedFirst() throws {
        let c = try Self.catalog()
        let list = c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of())
        let featured = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: true, enabled: Enabled.of())
        let all = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: false, enabled: Enabled.of())
        #expect(!featured.isEmpty && all.count > featured.count, "the fixture has featured and other landmarks (today's list stops after \(featured.count))")
        #expect(Self.ids(list) == ["c0", "l2", "l4", "c1", "e3", "l6", "e2", "e9", "c2", "e4", "l3", "t1", "t9", "g2", "g1", "l5", "l1"])
        #expect(Self.ids(list) == Self.ids(Self.oracle(c, .global, "US", .landmarks)))
        #expect(list.count == all.count && Set(Self.ids(list)) == Set(Self.ids(all)), "every place of the group is listed")
        let firstNonFeatured = try #require(list.firstIndex { !$0.isFeatured })
        #expect(list[firstNonFeatured...].contains { $0.isFeatured }, "the featured flag does not group the list: a non-featured place precedes a featured one")
    }

    @Test func noDuplicatesAndNoRetiredPlaces() throws {
        let c = try Self.catalog()
        for g in [Category.landmarks, .nationalParks] {
            let ids = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: g, enabled: Enabled.of()))
            #expect(Set(ids).count == ids.count, "\(g): no duplicates")
            #expect(!ids.contains("l7") && !ids.contains("l8"), "\(g): retired places never")
        }
    }

    @Test func withoutRatingsTheListIsTheFullListInNameOrder() throws {
        let c = try Self.catalog()
        let all = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: false, enabled: Enabled.of())
        let list = c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of())
        #expect(Self.ids(list) == Self.ids(all), "unrated places: the order of the full (name ordered) list")
    }

    @Test(arguments: [Scope.global, Scope.home])
    func scopeCountryOnlyAndHomeRulesAreTheTodaysOnes(_ scope: Scope) throws {
        let c = try Self.catalog()
        for home in ["US", "GB", "FR", "RU"] {
            for g in [Category.landmarks, .nationalParks] {
                #expect(Self.ids(c.categoryPlaces(in: scope, homeCountry: home, group: g, enabled: Enabled.of())) == Self.ids(Self.oracle(c, scope, home, g)), "\(scope) \(home) \(g)")
            }
        }
        // Hand-written lists (name order). National parks: Hill Castle is a national park that carries the castles interest.
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .nationalParks, enabled: Enabled.of())) == ["c3", "n2", "n1", "n3"])
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "US", group: .nationalParks, enabled: Enabled.of())) == ["c3", "n2", "n1", "n3"])
        for home in ["GB", "FR", "RU"] { #expect(c.categoryPlaces(in: .home, homeCountry: home, group: .nationalParks, enabled: Enabled.of()).isEmpty, "no national park in \(home)") }
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "FR", group: .landmarks, enabled: Enabled.of())) == ["g2"])
        // Russian places stay out of Global and appear when Russia is the home.
        #expect(!Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of())).contains("ru"))
        #expect(Set(Self.ids(c.categoryPlaces(in: .home, homeCountry: "RU", group: .landmarks, enabled: Enabled.of()))) == ["ru", "ru2"])
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "RU", group: .landmarks, enabled: Enabled.of())) == ["ru2", "ru"], "by name (Kremlin Gate, Kremlin Walls), not featured first")
    }

    @Test func interestGroupsListAllTheirPlacesOnlyWhileTheInterestIsEnabled() throws {
        let c = try Self.catalog()
        // Category off: castles is not in the enabled set, so its list is empty.
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .castles, enabled: Enabled.of())) == [])
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()))
                == ["c0", "l2", "l4", "c1", "e3", "l6", "e2", "e9", "c2", "e4", "l3", "t1", "t9", "g2", "g1", "l5", "l1"])
        // Category on: every castle (c3 is also a national park) by name.
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .castles, enabled: Enabled.of([.castles]))) == ["c0", "c1", "c2", "c3"])
    }

    /// A base group in hiddenBase gives [] (the owner switched it off), whatever its non-featured places. The other groups are unaffected.
    @Test func aBaseGroupInHiddenBaseGivesAnEmptyList() throws {
        let c = try Self.catalog()
        try #require(!c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()).isEmpty, "premise: the group lists places when visible")
        try #require(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()).contains { !$0.isFeatured }, "premise: it has non-featured places that must not leak")
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(hidden: [.landmarks])).isEmpty)
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks], enabled: Enabled.of(hidden: [.landmarks])).isEmpty)
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks], enabled: Enabled.of(hidden: [.landmarks, .nationalParks])).isEmpty)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .nationalParks, enabled: Enabled.of(hidden: [.landmarks]))) == Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .nationalParks, enabled: Enabled.of())), "the other group is unaffected")
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(hidden: [.landmarks]), offset: 0, limit: 5).isEmpty)
    }

    @Test func aUnionOfAHiddenAndAVisibleGroupEqualsTheVisibleGroupAlone() throws {
        let c = try Self.catalog()
        let alone = c.categoryPlaces(in: .global, homeCountry: "US", groups: [.nationalParks], enabled: Enabled.of())
        try #require(!alone.isEmpty)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks], enabled: Enabled.of(hidden: [.landmarks]))) == Self.ids(alone))
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.nationalParks, .landmarks], enabled: Enabled.of(hidden: [.landmarks]), offset: 1, limit: 2)) == Array(Self.ids(alone).dropFirst(1).prefix(2)))
    }

    /// One shared catalog: the hidden set is part of what a list is built for, so calls with different enabled sets never reuse each other's list.
    @Test func theEnabledSetIsPartOfWhatTheCachedListIsBuiltFor() throws {
        let c = try Self.catalog()
        let visible = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()))
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(hidden: [.landmarks])).isEmpty)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of())) == visible, "the visible list is intact after the hidden call")
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(hidden: [.nationalParks]))) == visible, "an unrelated hidden group changes nothing")
        let union = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks], enabled: Enabled.of()))
        #expect(!c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks], enabled: Enabled.of(hidden: [.nationalParks])).isEmpty)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks], enabled: Enabled.of(hidden: [.nationalParks]))) != union)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks], enabled: Enabled.of())) == union)
    }

    /// Scope is part of the cache key: global then home on one catalog give each their own list, and repeating a call gives the same list.
    @Test func scopeAndHomeAreHandledByTheCachedLists() throws {
        let c = try Self.catalog()
        let global = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()))
        let homeGB = Self.ids(c.categoryPlaces(in: .home, homeCountry: "GB", group: .landmarks, enabled: Enabled.of()))
        let homeUS = Self.ids(c.categoryPlaces(in: .home, homeCountry: "US", group: .landmarks, enabled: Enabled.of()))
        #expect(global != homeUS && homeGB == ["g2", "g1"] && homeUS != homeGB, "home matters for the home scope")
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of())) == global)
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "GB", group: .landmarks, enabled: Enabled.of())) == homeGB)
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "US", group: .landmarks, enabled: Enabled.of())) == homeUS)
        // Global does not depend on the home country (a correctness pin for any cache keyed without home for the global scope).
        for home in ["GB", "FR", "CH", "RU"] {
            #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: home, group: .landmarks, enabled: Enabled.of())) == global, "global, home \(home)")
            #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: home, groups: [.landmarks, .nationalParks], enabled: Enabled.of())) == Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks], enabled: Enabled.of())), "global union, home \(home)")
        }
    }

    /// With the interest off, a union with an interest group adds nothing: [landmarks, castles] equals [landmarks].
    @Test func anInterestGroupWithTheInterestOffAddsNothingToAUnion() throws {
        let c = try Self.catalog()
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .castles], enabled: Enabled.of())) == Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks], enabled: Enabled.of())))
        // With the interest on it does add: c3 (a national park that is also a castle) is only in the castles group.
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .castles], enabled: Enabled.of([.castles])).contains { $0.id == "c3" })
        #expect(!c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks], enabled: Enabled.of([.castles])).contains { $0.id == "c3" })
    }

    // MARK: Category groups: single and one-element union agree

    @Test func anInterestGroupHasTheSameOrderAsAOneElementUnion() throws {
        let c = try Self.catalog()
        let single = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .castles, enabled: Enabled.of([.castles])))
        let union = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.castles], enabled: Enabled.of([.castles])))
        #expect(single == ["c0", "c1", "c2", "c3"], "by name: Abbey, Delta, Fox, Hill; the featured c1 does not lead")
        #expect(union == single)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .castles, enabled: Enabled.of([.castles]), offset: 1, limit: 1)) == ["c1"])
    }

    // MARK: Hand-written expected orders (not derived from the same rules as the code)

    /// The fixture's landmarks by folded name (accents folded, ties by id), featured or not: Abbey Castle, Alpha, Bravo, Delta Castle, Eagle, Echo, Etoile
    /// (e2 is "Étoile", e9 is "Etoile": the same folded name, so the id decides), Fox Castle, Fox Tower, Mike, Tie (t1 before t9), Union Bridge, Union Pier,
    /// Yankee, Zulu. Retired places and the Russian ones are absent; nothing is rated, so neither the featured flag nor popularity ranks.
    @Test func globalLandmarksAreListedInTheHandWrittenOrder() throws {
        let c = try Self.catalog()
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()))
                == ["c0", "l2", "l4", "c1", "e3", "l6", "e2", "e9", "c2", "e4", "l3", "t1", "t9", "g2", "g1", "l5", "l1"])
    }

    @Test func usHomeLandmarksAreListedInTheHandWrittenOrder() throws {
        let c = try Self.catalog()
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "US", group: .landmarks, enabled: Enabled.of()))
                == ["c0", "l2", "l4", "c1", "e3", "l6", "e2", "e9", "c2", "e4", "l3", "t1", "t9", "l5", "l1"], "the Global list without the two GB places")
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "GB", group: .landmarks, enabled: Enabled.of())) == ["g2", "g1"])
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "RU", group: .landmarks, enabled: Enabled.of())) == ["ru2", "ru"])
    }

    /// Union of landmarks and national parks, all by folded name (ASSUMED context for two chips: no group axis; unrated either way): the landmarks of the list
    /// above with Hill Castle (c3), Other Park (n2), Some Park (n1) and Third Park (n3) in their places.
    @Test func theUnionIsListedInTheHandWrittenOrder() throws {
        let c = try Self.catalog()
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks], enabled: Enabled.of()))
                == ["c0", "l2", "l4", "c1", "e3", "l6", "e2", "e9", "c2", "e4", "c3", "l3", "n2", "n1", "n3", "t1", "t9", "g2", "g1", "l5", "l1"])
    }

    /// Equal popularity and equal folded name: only the id decides (t1 before t9 although t9 comes first in the file). "Étoile" and "Etoile" fold to the
    /// same name: e2 (Étoile) before e9 (Etoile), which a plain lowercased() comparison ("etoile" < "étoile") would reverse. Eagle < Étoile < Fox by folded name,
    /// where a lowercased() comparison would put Étoile after Fox.
    @Test func equalPopularityTiesAreBrokenByFoldedNameThenId() throws {
        let c = try Self.catalog()
        let union = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks], enabled: Enabled.of()))
        let pop7 = union.filter { ["t9", "t1", "e2", "e9", "e3", "e4"].contains($0) }
        #expect(pop7 == ["e3", "e2", "e9", "e4", "t1", "t9"], "\(pop7)")
    }

    // MARK: Paging

    @Test(arguments: [1, 2, 3, 5, 100])
    func concatenatedPagesEqualTheFullList(_ size: Int) throws {
        let c = try Self.catalog()
        let full = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()))
        var pages: [String] = [], offset = 0
        while true {
            let page = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(), offset: offset, limit: size))
            #expect(page.count <= size)
            if page.isEmpty { break }
            pages += page; offset += size
        }
        #expect(pages == full)
    }

    @Test func offsetBeyondTheEndAndLimitZeroGiveNothing() throws {
        let c = try Self.catalog()
        let n = c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()).count
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(), offset: n, limit: 5).isEmpty)
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(), offset: n + 50, limit: 5).isEmpty)
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(), offset: Int.max / 2, limit: Int.max / 2).isEmpty, "no overflow")
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(), offset: 2, limit: 0).isEmpty)
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(), offset: n - 1, limit: 5).count == 1)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(), limit: 2)) == Array(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of())).prefix(2)))
    }

    // MARK: Several groups

    @Test func theUnionIsOneListInRatingOrderWithoutDuplicatesAndNotFeaturedFirst() throws {
        let c = try Self.catalog()
        let groups: Set<Category> = [.landmarks, .nationalParks]
        let list = c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, enabled: Enabled.of())
        #expect(Self.ids(list) == Self.ids(Self.oracleUnion(c, .global, "US", groups)))
        let ids = Self.ids(list)
        #expect(Set(ids).count == ids.count)
        let firstNonFeatured = try #require(list.firstIndex { !$0.isFeatured })
        #expect(list[firstNonFeatured...].contains { $0.isFeatured }, "the featured flag does not group the union")
    }

    @Test func aPlaceInTwoSelectedGroupsAppearsOnce() throws {
        let c = try Self.catalog()
        // With the castles interest on, c3 (a national park that is also a castle) belongs to two of the selected groups.
        let groups: Set<Category> = [.nationalParks, .castles]
        let list = c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, enabled: Enabled.of([.castles]))
        try #require(list.contains { $0.id == "c3" }, "premise: c3 is in the union \(Self.ids(list))")
        #expect(list.filter { $0.id == "c3" }.count == 1)
        #expect(Self.ids(list) == ["c0", "c1", "c2", "c3", "n2", "n1", "n3"], "Abbey, Delta, Fox, Hill (castles), then Other, Some, Third Park by name")
        #expect(Self.ids(list) == Self.ids(Self.oracleUnion(c, .global, "US", groups, interests: [.castles])))
    }

    @Test func theUnionRespectsScopeRussiaRetiredAndHiddenBase() throws {
        let c = try Self.catalog()
        let groups: Set<Category> = [.landmarks, .nationalParks]
        for (scope, home) in [(Scope.global, "US"), (.home, "GB"), (.home, "RU"), (.home, "US")] {
            #expect(Self.ids(c.categoryPlaces(in: scope, homeCountry: home, groups: groups, enabled: Enabled.of())) == Self.ids(Self.oracleUnion(c, scope, home, groups)), "\(scope) \(home)")
        }
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "GB", groups: groups, enabled: Enabled.of())) == ["g2", "g1"])
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "RU", groups: groups, enabled: Enabled.of())) == ["ru2", "ru"])
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, enabled: Enabled.of(hidden: [.landmarks]))) == ["c3", "n2", "n1", "n3"])
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, enabled: Enabled.of(hidden: Set(Category.kindDerived))).isEmpty)
        for hidden in [Set<Category>([.landmarks]), Set(Category.kindDerived)] {
            #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, enabled: Enabled.of(hidden: hidden))) == Self.ids(Self.oracleUnion(c, .global, "US", groups, hidden: hidden)), "hidden \(hidden.map(\.rawValue).sorted())")
        }
        #expect(!Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, enabled: Enabled.of())).contains("ru"), "Russian places stay out of Global")
        #expect(!Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, enabled: Enabled.of())).contains("l7"), "retired out")
    }

    @Test func theUnionPagesLikeTheSingleList() throws {
        let c = try Self.catalog()
        let groups: Set<Category> = [.landmarks, .nationalParks]
        let full = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, enabled: Enabled.of()))
        var pages: [String] = [], offset = 0
        while true {
            let page = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, enabled: Enabled.of(), offset: offset, limit: 3))
            if page.isEmpty { break }
            pages += page; offset += 3
        }
        #expect(pages == full && !full.isEmpty)
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, enabled: Enabled.of(), offset: full.count, limit: 3).isEmpty)
    }

    // MARK: Real catalog

    @Test(arguments: [("US", Scope.home), ("US", .global), ("GB", .home), ("FR", .home), ("RU", .home)] as [(String, Scope)])
    func realWaterfallsLandmarksAndParksListMoreThanTheFeaturedPlaces(_ home: String, _ scope: Scope) throws {
        let c = try CatalogDataTests.load()
        for (group, interests) in [(Category.waterfalls, Set<Category>([.waterfalls])), (.landmarks, []), (.nationalParks, []), (.historicSites, [])] {
            let list = c.categoryPlaces(in: scope, homeCountry: home, group: group, enabled: Enabled.of(interests))
            let featured = c.places(in: scope, homeCountry: home, group: group, query: "", featuredOnly: true, enabled: Enabled.of(interests))
            let all = c.places(in: scope, homeCountry: home, group: group, query: "", featuredOnly: false, enabled: Enabled.of(interests))
            // The JSON catalog carries no ratings: the list is the full list in name order (not featured first, not by popularity).
            #expect(Self.ids(list) == Self.ids(all), "\(group) \(scope) \(home): lists all \(all.count), not only the \(featured.count) featured, in name order")
            #expect(Set(Self.ids(list)).count == list.count && list.allSatisfy { !$0.retired })
            // Independent of `places(group:)`: every listed place really is a member, and the list is in folded name order.
            let isInterest = !Category.kindDerived.contains(group)
            #expect(list.allSatisfy { isInterest ? $0.interests.contains(group) : $0.kindCategory == group }, "\(group) \(scope) \(home): members only")
            #expect(Self.ids(list) == Self.ids(Self.byName(list)), "\(group) \(scope) \(home): name order")
        }
    }

    @Test func realGlobalListsReachBeyondTheFeaturedOnes() throws {
        let c = try CatalogDataTests.load()
        // Base groups: the list is longer than the featured part (measured Global: landmarks 4,638 vs 3,021 featured, national parks 3,246 vs 1,385, on the 20,944-place catalog).
        for group in [Category.landmarks, .nationalParks] {
            let list = c.categoryPlaces(in: .global, homeCountry: "US", group: group, enabled: Enabled.of())
            let featuredCount = c.places(in: .global, homeCountry: "US", group: group, query: "", featuredOnly: true, enabled: Enabled.of()).count
            #expect(c.chipCount(in: .global, homeCountry: "US", group: group, enabled: Enabled.of()) == list.count, "the chip counts the whole list")
            #expect(featuredCount > 0 && list.count > featuredCount + 1_000, "\(group): \(list.count) listed vs \(featuredCount) featured")
        }
        // An enabled interest group lists every place (also today: 415 waterfalls), featured or not.
        let falls = c.categoryPlaces(in: .global, homeCountry: "US", group: .waterfalls, enabled: Enabled.of([.waterfalls]))
        #expect(falls.count > 300 && falls.contains { !$0.isFeatured }, "waterfalls with the interest on: \(falls.count)")
    }

    @Test func realUnionOfSeveralGroupsMatchesTheSpecification() throws {
        let c = try CatalogDataTests.load()
        let groups: Set<Category> = [.waterfalls, .lakes, .caves]
        let interests: Set<Category> = [.waterfalls, .lakes, .caves]
        for (scope, home) in [(Scope.global, "US"), (.home, "US")] {
            let got = c.categoryPlaces(in: scope, homeCountry: home, groups: groups, enabled: Enabled.of(interests))
            let want = Self.oracleUnion(c, scope, home, groups, interests: interests)
            #expect(Self.ids(got) == Self.ids(want), "\(scope)")
            #expect(got.allSatisfy { $0.interests.contains(where: groups.contains) }, "\(scope): every listed place carries one of the three interests")
            #expect(Set(Self.ids(got)).count == got.count && Self.ids(got) == Self.ids(Self.byName(got)), "\(scope): no duplicates, name order")
            #expect(got.count > c.places(in: scope, homeCountry: home, group: .waterfalls, query: "", featuredOnly: true, enabled: Enabled.of(interests)).count, "more than one group's places")
        }
    }

    // MARK: Cost

    /// A paged read of a long list is cheap: the order is built once, not by sorting per call. The reference is the naive version (two list calls and a filter).
    @Test func pagedReadsOfALongListAreMuchFasterThanTheNaiveVersion() throws {
        let c = try CatalogPerformanceTests.shared()
        let offsets = [0, 30, 60, 5_000, 90, 120, 3_000, 150]
        let fast = CatalogPerformanceTests.bestMilliseconds(iterations: 200) { i in
            _ = c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(), offset: offsets[i % offsets.count], limit: 30)
        }
        let reference = CatalogPerformanceTests.bestMilliseconds(batches: 3, iterations: 4) { i in
            let o = offsets[i % offsets.count]
            let featured = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: true, enabled: Enabled.of())
            let rest = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: false, enabled: Enabled.of()).filter { !$0.isFeatured }
            _ = (featured + rest).dropFirst(o).prefix(30)
        }
        #expect(fast <= reference / 3, "fast \(fast) ms vs reference \(reference) ms")
    }
}
