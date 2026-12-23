import Testing
import Foundation
@testable import RoampassCore

// UPDATED for owner decisions 2026-12-22/23 (ExploreRatingOrderTests has the rating rules): a category list is ALL the places of the group,
// ordered by the place's rating in the active context, not "featured first". The JSON fixtures here carry no ratings, so the order in this
// file is folded name, then id (one chip: the group axis; two or more chips: ASSUMED no group axis; either way unrated = name order).
// The text below is the old description, kept for history where it does not contradict that.
// Category lists (the list behind a group such as Waterfalls or National Parks) end after the featured places today. Owner: "category listings:
// featured first, then all the others; no limit".
//
// Core API assumed (extension of Catalog, in Roampass/Core; pure, no UI):
//
//   /// One group. In scope (Home or Global, same country-only rules as `places(in:homeCountry:group:...)`), with the interests and hiddenBase given:
//   /// the featured places of the group in the order of `places(in:homeCountry:group:query: "", featuredOnly: true, ...)`, then EVERY other non-retired
//   /// place of the group in scope in the order those places have in `places(in:homeCountry:group:query: "", featuredOnly: false, ...)`.
//   /// No duplicates, no retired places. A group hidden by hiddenBase (or not enabled) gives [] exactly as `places(group:)` does today.
//   /// `offset` / `limit` page through the result like `restOfPlaces`; offset past the end or limit 0 give []. Cheap on long lists: the order is
//   /// cached per (scope, home, group, interests, hiddenBase), never a sort of the catalog per call.
//   func categoryPlaces(in scope: Scope, homeCountry: String, group: PlaceGroup, interests: Set<Interest> = [],
//                       hiddenBase: Set<PlaceGroup> = [], offset: Int = 0, limit: Int = Int.max) -> [Place]
//
//   /// Several groups at once (multi-select), at least two: the union without duplicates (a place that belongs to several of them appears once):
//   /// the featured places of the union first, then all the others; each part by popularity descending, then folded name (`Catalog.fold`), then id.
//   /// A group that gives [] on its own contributes nothing. Paging as above.
//   func categoryPlaces(in scope: Scope, homeCountry: String, groups: Set<PlaceGroup>, interests: Set<Interest> = [],
//                       hiddenBase: Set<PlaceGroup> = [], offset: Int = 0, limit: Int = Int.max) -> [Place]
//
// Hidden base group: a base group (landmarks, nationalParks, ...) contained in hiddenBase gives [] from both overloads (the owner switched the category off),
// and in a union it contributes nothing: [hidden group, visible group] equals the visible group alone.
// One-element union: the union order (popularity) for any group. For an INTEREST group the single-group overload gives the same order as the
// one-element union (featured by popularity, then the rest by popularity, name, id), even when the interest bucket is not stored featured-first.
// A base group's single-group order stays today's name order.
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
    private static func oracle(_ c: Catalog, _ scope: Scope, _ home: String, _ group: PlaceGroup, interests: Set<Interest> = [], hidden: Set<PlaceGroup> = []) -> [Place] {
        if hidden.contains(group) && PlaceGroup.baseGroups.contains(group) { return [] }   // the owner switched the category off
        return byName(c.places(in: scope, homeCountry: home, group: group, query: "", featuredOnly: false, interests: interests, hiddenBase: hidden))
    }

    private static func oracleUnion(_ c: Catalog, _ scope: Scope, _ home: String, _ groups: Set<PlaceGroup>, interests: Set<Interest> = [], hidden: Set<PlaceGroup> = []) -> [Place] {
        var seen = Set<String>(), union: [Place] = []
        for g in PlaceGroup.allCases where groups.contains(g) && !(hidden.contains(g) && PlaceGroup.baseGroups.contains(g)) {
            for p in c.places(in: scope, homeCountry: home, group: g, query: "", featuredOnly: false, interests: interests, hiddenBase: hidden) where seen.insert(p.id).inserted { union.append(p) }
        }
        return byName(union)
    }

    // MARK: One group

    @Test func theListIsEveryPlaceOfTheGroupNotOnlyTheFeaturedOnesAndNotFeaturedFirst() throws {
        let c = try Self.catalog()
        let list = c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks)
        let featured = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: true)
        let all = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: false)
        #expect(!featured.isEmpty && all.count > featured.count, "the fixture has featured and other landmarks (today's list stops after \(featured.count))")
        #expect(Self.ids(list) == Self.ids(Self.oracle(c, .global, "US", .landmarks)))
        #expect(list.count == all.count && Set(Self.ids(list)) == Set(Self.ids(all)), "every place of the group is listed")
        let firstNonFeatured = try #require(list.firstIndex { !$0.isFeatured })
        #expect(list[firstNonFeatured...].contains { $0.isFeatured }, "the featured flag does not group the list: a non-featured place precedes a featured one")
    }

    @Test func noDuplicatesAndNoRetiredPlaces() throws {
        let c = try Self.catalog()
        for g in [PlaceGroup.landmarks, .nationalParks] {
            let ids = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: g))
            #expect(Set(ids).count == ids.count, "\(g): no duplicates")
            #expect(!ids.contains("l7") && !ids.contains("l8"), "\(g): retired places never")
        }
    }

    @Test func withoutRatingsTheListIsTheFullListInNameOrder() throws {
        let c = try Self.catalog()
        let all = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: false)
        let list = c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks)
        #expect(Self.ids(list) == Self.ids(all), "unrated places: the order of the full (name ordered) list")
    }

    @Test(arguments: [Scope.global, Scope.home])
    func scopeCountryOnlyAndHomeRulesAreTheTodaysOnes(_ scope: Scope) throws {
        let c = try Self.catalog()
        for home in ["US", "GB", "FR", "RU"] {
            for g in [PlaceGroup.landmarks, .nationalParks] {
                #expect(Self.ids(c.categoryPlaces(in: scope, homeCountry: home, group: g)) == Self.ids(Self.oracle(c, scope, home, g)), "\(scope) \(home) \(g)")
            }
        }
        // Russian places stay out of Global and appear when Russia is the home.
        #expect(!Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks)).contains("ru"))
        #expect(Set(Self.ids(c.categoryPlaces(in: .home, homeCountry: "RU", group: .landmarks))) == ["ru", "ru2"])
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "RU", group: .landmarks)) == ["ru2", "ru"], "by name (Kremlin Gate, Kremlin Walls), not featured first")
    }

    @Test func interestGroupsListAllTheirPlacesOnlyWhileTheInterestIsEnabled() throws {
        let c = try Self.catalog()
        // Interest off: nothing extra is shown for the group (the same as today's list, whatever it holds).
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .castles)) == Self.ids(Self.oracle(c, .global, "US", .castles)))
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks)) == Self.ids(Self.oracle(c, .global, "US", .landmarks)))
        // Interest on: every castle (c3 is also a national park) by name.
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .castles, interests: [.castles])) == ["c0", "c1", "c2", "c3"])
    }

    /// A base group in hiddenBase gives [] (the owner switched it off), whatever its non-featured places. The other groups are unaffected.
    @Test func aBaseGroupInHiddenBaseGivesAnEmptyList() throws {
        let c = try Self.catalog()
        try #require(!c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks).isEmpty, "premise: the group lists places when visible")
        try #require(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks).contains { !$0.isFeatured }, "premise: it has non-featured places that must not leak")
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, hiddenBase: [.landmarks]).isEmpty)
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks], hiddenBase: [.landmarks]).isEmpty)
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks], hiddenBase: [.landmarks, .nationalParks]).isEmpty)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .nationalParks, hiddenBase: [.landmarks])) == Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .nationalParks)), "the other group is unaffected")
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, hiddenBase: [.landmarks], offset: 0, limit: 5).isEmpty)
    }

    @Test func aUnionOfAHiddenAndAVisibleGroupEqualsTheVisibleGroupAlone() throws {
        let c = try Self.catalog()
        let alone = c.categoryPlaces(in: .global, homeCountry: "US", groups: [.nationalParks])
        try #require(!alone.isEmpty)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks], hiddenBase: [.landmarks])) == Self.ids(alone))
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.nationalParks, .landmarks], hiddenBase: [.landmarks], offset: 1, limit: 2)) == Array(Self.ids(alone).dropFirst(1).prefix(2)))
    }

    /// One shared catalog: the hidden set is part of what a list is built for, so calls with different hiddenBase never reuse each other's list.
    @Test func hiddenBaseIsPartOfWhatTheCachedListIsBuiltFor() throws {
        let c = try Self.catalog()
        let visible = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks))
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, hiddenBase: [.landmarks]).isEmpty)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks)) == visible, "the visible list is intact after the hidden call")
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, hiddenBase: [.nationalParks])) == visible, "an unrelated hidden group changes nothing")
        let union = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks]))
        #expect(!c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks], hiddenBase: [.nationalParks]).isEmpty)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks], hiddenBase: [.nationalParks])) != union)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks])) == union)
    }

    /// Scope is part of the cache key: global then home on one catalog give each their own list, and repeating a call gives the same list.
    @Test func scopeAndHomeAreHandledByTheCachedLists() throws {
        let c = try Self.catalog()
        let global = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks))
        let homeGB = Self.ids(c.categoryPlaces(in: .home, homeCountry: "GB", group: .landmarks))
        let homeUS = Self.ids(c.categoryPlaces(in: .home, homeCountry: "US", group: .landmarks))
        #expect(global != homeUS && homeGB == ["g2", "g1"] && homeUS != homeGB, "home matters for the home scope")
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks)) == global)
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "GB", group: .landmarks)) == homeGB)
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "US", group: .landmarks)) == homeUS)
        // Global does not depend on the home country (a correctness pin for any cache keyed without home for the global scope).
        for home in ["GB", "FR", "CH", "RU"] {
            #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: home, group: .landmarks)) == global, "global, home \(home)")
            #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: home, groups: [.landmarks, .nationalParks])) == Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks])), "global union, home \(home)")
        }
    }

    /// With the interest off, a union with an interest group adds nothing: [landmarks, castles] equals [landmarks].
    @Test func anInterestGroupWithTheInterestOffAddsNothingToAUnion() throws {
        let c = try Self.catalog()
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .castles])) == Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks])))
        // With the interest on it does add: c3 (a national park that is also a castle) is only in the castles group.
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .castles], interests: [.castles]).contains { $0.id == "c3" })
        #expect(!c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks], interests: [.castles]).contains { $0.id == "c3" })
    }

    // MARK: Interest groups: single and one-element union agree

    @Test func anInterestGroupHasTheSameOrderAsAOneElementUnion() throws {
        let c = try Self.catalog()
        let single = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .castles, interests: [.castles]))
        let union = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.castles], interests: [.castles]))
        #expect(single == ["c0", "c1", "c2", "c3"], "by name: Abbey, Delta, Fox, Hill; the featured c1 does not lead")
        #expect(union == single)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .castles, interests: [.castles], offset: 1, limit: 1)) == ["c1"])
    }

    // MARK: Hand-written expected orders (not derived from the same rules as the code)

    /// The fixture's landmarks by folded name (accents folded, ties by id), featured or not: Abbey Castle, Alpha, Bravo, Delta Castle, Eagle, Echo, Etoile
    /// (e2 is "Étoile", e9 is "Etoile": the same folded name, so the id decides), Fox Castle, Fox Tower, Mike, Tie (t1 before t9), Union Bridge, Union Pier,
    /// Yankee, Zulu. Retired places and the Russian ones are absent; nothing is rated, so neither the featured flag nor popularity ranks.
    @Test func globalLandmarksAreListedInTheHandWrittenOrder() throws {
        let c = try Self.catalog()
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks))
                == ["c0", "l2", "l4", "c1", "e3", "l6", "e2", "e9", "c2", "e4", "l3", "t1", "t9", "g2", "g1", "l5", "l1"])
    }

    @Test func usHomeLandmarksAreListedInTheHandWrittenOrder() throws {
        let c = try Self.catalog()
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "US", group: .landmarks))
                == ["c0", "l2", "l4", "c1", "e3", "l6", "e2", "e9", "c2", "e4", "l3", "t1", "t9", "l5", "l1"], "the Global list without the two GB places")
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "GB", group: .landmarks)) == ["g2", "g1"])
        #expect(Self.ids(c.categoryPlaces(in: .home, homeCountry: "RU", group: .landmarks)) == ["ru2", "ru"])
    }

    /// Union of landmarks and national parks, all by folded name (ASSUMED context for two chips: no group axis; unrated either way): the landmarks of the list
    /// above with Hill Castle (c3), Other Park (n2), Some Park (n1) and Third Park (n3) in their places.
    @Test func theUnionIsListedInTheHandWrittenOrder() throws {
        let c = try Self.catalog()
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .nationalParks]))
                == ["c0", "l2", "l4", "c1", "e3", "l6", "e2", "e9", "c2", "e4", "c3", "l3", "n2", "n1", "n3", "t1", "t9", "g2", "g1", "l5", "l1"])
    }

    /// Equal popularity and equal folded name: only the id decides (t1 before t9 although t9 comes first in the file). "Étoile" and "Etoile" fold to the
    /// same name: e2 (Étoile) before e9 (Etoile), which a plain lowercased() comparison ("etoile" < "étoile") would reverse. Eagle < Étoile < Fox by folded name,
    /// where a lowercased() comparison would put Étoile after Fox.
    @Test func equalPopularityTiesAreBrokenByFoldedNameThenId() throws {
        let c = try Self.catalog()
        let union = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks]))
        let pop7 = union.filter { ["t9", "t1", "e2", "e9", "e3", "e4"].contains($0) }
        #expect(pop7 == ["e3", "e2", "e9", "e4", "t1", "t9"], "\(pop7)")
    }

    // MARK: Paging

    @Test(arguments: [1, 2, 3, 5, 100])
    func concatenatedPagesEqualTheFullList(_ size: Int) throws {
        let c = try Self.catalog()
        let full = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks))
        var pages: [String] = [], offset = 0
        while true {
            let page = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, offset: offset, limit: size))
            #expect(page.count <= size)
            if page.isEmpty { break }
            pages += page; offset += size
        }
        #expect(pages == full)
    }

    @Test func offsetBeyondTheEndAndLimitZeroGiveNothing() throws {
        let c = try Self.catalog()
        let n = c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks).count
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, offset: n, limit: 5).isEmpty)
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, offset: n + 50, limit: 5).isEmpty)
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, offset: Int.max / 2, limit: Int.max / 2).isEmpty, "no overflow")
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, offset: 2, limit: 0).isEmpty)
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, offset: n - 1, limit: 5).count == 1)
        #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, limit: 2)) == Array(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks)).prefix(2)))
    }

    // MARK: Several groups

    @Test func theUnionIsOneListInRatingOrderWithoutDuplicatesAndNotFeaturedFirst() throws {
        let c = try Self.catalog()
        let groups: Set<PlaceGroup> = [.landmarks, .nationalParks]
        let list = c.categoryPlaces(in: .global, homeCountry: "US", groups: groups)
        #expect(Self.ids(list) == Self.ids(Self.oracleUnion(c, .global, "US", groups)))
        let ids = Self.ids(list)
        #expect(Set(ids).count == ids.count)
        let firstNonFeatured = try #require(list.firstIndex { !$0.isFeatured })
        #expect(list[firstNonFeatured...].contains { $0.isFeatured }, "the featured flag does not group the union")
    }

    @Test func aPlaceInTwoSelectedGroupsAppearsOnce() throws {
        let c = try Self.catalog()
        // With the castles interest on, c3 (a national park that is also a castle) belongs to two of the selected groups.
        let groups: Set<PlaceGroup> = [.nationalParks, .castles]
        let list = c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, interests: [.castles])
        try #require(list.contains { $0.id == "c3" }, "premise: c3 is in the union \(Self.ids(list))")
        #expect(list.filter { $0.id == "c3" }.count == 1)
        #expect(Self.ids(list) == Self.ids(Self.oracleUnion(c, .global, "US", groups, interests: [.castles])))
    }

    @Test func theUnionRespectsScopeRussiaRetiredAndHiddenBase() throws {
        let c = try Self.catalog()
        let groups: Set<PlaceGroup> = [.landmarks, .nationalParks]
        for (scope, home) in [(Scope.global, "US"), (.home, "GB"), (.home, "RU"), (.home, "US")] {
            #expect(Self.ids(c.categoryPlaces(in: scope, homeCountry: home, groups: groups)) == Self.ids(Self.oracleUnion(c, scope, home, groups)), "\(scope) \(home)")
        }
        for hidden in [Set<PlaceGroup>([.landmarks]), Set(PlaceGroup.baseGroups)] {
            #expect(Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, hiddenBase: hidden)) == Self.ids(Self.oracleUnion(c, .global, "US", groups, hidden: hidden)), "hidden \(hidden.map(\.rawValue).sorted())")
        }
        #expect(!Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups)).contains("ru"), "Russian places stay out of Global")
        #expect(!Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups)).contains("l7"), "retired out")
    }

    @Test func theUnionPagesLikeTheSingleList() throws {
        let c = try Self.catalog()
        let groups: Set<PlaceGroup> = [.landmarks, .nationalParks]
        let full = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups))
        var pages: [String] = [], offset = 0
        while true {
            let page = Self.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, offset: offset, limit: 3))
            if page.isEmpty { break }
            pages += page; offset += 3
        }
        #expect(pages == full && !full.isEmpty)
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", groups: groups, offset: full.count, limit: 3).isEmpty)
    }

    // MARK: Real catalog

    @Test(arguments: [("US", Scope.home), ("US", .global), ("GB", .home), ("FR", .home), ("RU", .home)] as [(String, Scope)])
    func realWaterfallsLandmarksAndParksListMoreThanTheFeaturedPlaces(_ home: String, _ scope: Scope) throws {
        let c = try CatalogDataTests.load()
        for (group, interests) in [(PlaceGroup.waterfalls, Set<Interest>([.waterfalls])), (.landmarks, []), (.nationalParks, []), (.historicSites, [])] {
            let list = c.categoryPlaces(in: scope, homeCountry: home, group: group, interests: interests)
            let featured = c.places(in: scope, homeCountry: home, group: group, query: "", featuredOnly: true, interests: interests)
            let all = c.places(in: scope, homeCountry: home, group: group, query: "", featuredOnly: false, interests: interests)
            // The JSON catalog carries no ratings: the list is the full list in name order (not featured first, not by popularity).
            #expect(Self.ids(list) == Self.ids(all), "\(group) \(scope) \(home): lists all \(all.count), not only the \(featured.count) featured, in name order")
            #expect(Set(Self.ids(list)).count == list.count && list.allSatisfy { !$0.retired })
        }
    }

    @Test func realGlobalListsReachBeyondTheFeaturedOnes() throws {
        let c = try CatalogDataTests.load()
        // Base groups: the list is longer than the featured part (measured Global: landmarks 4,638 vs 3,021 featured, national parks 3,246 vs 1,385, on the 20,944-place catalog).
        for group in [PlaceGroup.landmarks, .nationalParks] {
            let list = c.categoryPlaces(in: .global, homeCountry: "US", group: group)
            let featuredCount = c.featuredCount(in: .global, homeCountry: "US", group: group)
            #expect(featuredCount > 0 && list.count > featuredCount + 1_000, "\(group): \(list.count) listed vs \(featuredCount) featured")
        }
        // An enabled interest group lists every place (also today: 415 waterfalls), featured or not.
        let falls = c.categoryPlaces(in: .global, homeCountry: "US", group: .waterfalls, interests: [.waterfalls])
        #expect(falls.count > 300 && falls.contains { !$0.isFeatured }, "waterfalls with the interest on: \(falls.count)")
    }

    @Test func realUnionOfSeveralGroupsMatchesTheSpecification() throws {
        let c = try CatalogDataTests.load()
        let groups: Set<PlaceGroup> = [.waterfalls, .lakes, .caves]
        let interests: Set<Interest> = [.waterfalls, .lakes, .caves]
        for (scope, home) in [(Scope.global, "US"), (.home, "US")] {
            let got = c.categoryPlaces(in: scope, homeCountry: home, groups: groups, interests: interests)
            let want = Self.oracleUnion(c, scope, home, groups, interests: interests)
            #expect(Self.ids(got) == Self.ids(want), "\(scope)")
            #expect(got.count > c.places(in: scope, homeCountry: home, group: .waterfalls, query: "", featuredOnly: true, interests: interests).count, "more than one group's places")
        }
    }

    // MARK: Cost

    /// A paged read of a long list is cheap: the order is built once, not by sorting per call. The reference is the naive version (two list calls and a filter).
    @Test func pagedReadsOfALongListAreMuchFasterThanTheNaiveVersion() throws {
        let c = try CatalogPerformanceTests.shared()
        let offsets = [0, 30, 60, 5_000, 90, 120, 3_000, 150]
        let fast = CatalogPerformanceTests.bestMilliseconds(iterations: 200) { i in
            _ = c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, offset: offsets[i % offsets.count], limit: 30)
        }
        let reference = CatalogPerformanceTests.bestMilliseconds(batches: 3, iterations: 4) { i in
            let o = offsets[i % offsets.count]
            let featured = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: true)
            let rest = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: false).filter { !$0.isFeatured }
            _ = (featured + rest).dropFirst(o).prefix(30)
        }
        #expect(fast <= reference / 3, "fast \(fast) ms vs reference \(reference) ms")
        #expect(fast < 20, "fast \(fast) ms")
    }
}
