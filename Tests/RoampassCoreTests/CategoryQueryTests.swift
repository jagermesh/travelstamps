import Testing
import Foundation
@testable import RoampassCore

// PERMANENT literal expectations of the `enabled: Set<Category>` API. Spec: support/categories-design.md sections 2, 3.1, 5, owner
// decisions D1-D14 (2026-12-23). Fixture and the id letters: CategoryFixtures. No place has a rating, so rating-ordered lists read in
// alphabetical order of the ids.
struct CategoryQueryTests {
    typealias F = CategoryFixtures

    private func rest(_ c: Catalog, _ enabled: Set<Category>, _ scope: Scope = .global, home: String = "US", kind: PlaceKind? = nil,
                      excluding: Set<String> = [], offset: Int = 0, limit: Int = 10_000, visited: Set<String> = []) -> [String] {
        F.ids(c.restOfPlaces(in: scope, homeCountry: home, kind: kind, enabled: enabled, excluding: excluding, offset: offset, limit: limit, visitedIDs: visited))
    }

    private func chip(_ c: Catalog, _ group: Category, _ enabled: Set<Category>, _ scope: Scope = .global, home: String = "US",
                      visited: Set<String> = []) -> [String] {
        F.ids(c.categoryPlaces(in: scope, homeCountry: home, group: group, enabled: enabled, offset: 0, limit: Int.max, visitedIDs: visited))
    }

    private func chips(_ c: Catalog, _ groups: Set<Category>, _ enabled: Set<Category>, _ scope: Scope = .global, home: String = "US") -> [String] {
        F.ids(c.categoryPlaces(in: scope, homeCountry: home, groups: groups, enabled: enabled, offset: 0, limit: Int.max, visitedIDs: []))
    }

    // MARK: D1: Explore lists show ALL members of an enabled category, featured or not

    @Test func enabledNationalParksListsTheUnratedParkToo() throws {
        let c = try F.catalog()
        #expect(rest(c, [.nationalParks]) == ["a", "b"], "b is not featured; u is retired")
    }

    @Test func enabledInterestListsItsNonFeaturedMembersToo() throws {
        let c = try F.catalog()
        #expect(rest(c, [.beaches]) == ["j"])
        #expect(rest(c, [.filmLocations]) == ["x"])
        #expect(rest(c, [.caves]) == ["e"])
    }

    @Test func aListIsTheUnionOfTheEnabledCategoriesWithoutDuplicates() throws {
        let c = try F.catalog()
        #expect(rest(c, [.cities, .capitals, .regionalCities]) == ["k", "l", "n"], "n is in capitals and cities but listed once")
        #expect(rest(c, [.mountains, .lakes, .natureReserves]) == ["d", "e", "j", "q", "z"])
    }

    @Test func allCategoriesOffListsNothing() throws {
        // D13: all categories may be off.
        let c = try F.catalog()
        for (scope, home) in F.scopes {
            #expect(rest(c, [], scope, home: home) == [], "\(scope)/\(home)")
            for g in Category.allCases { #expect(chip(c, g, [], scope, home: home) == [], "\(scope)/\(home) \(g)") }
        }
    }

    @Test func allCategoriesOnListsEveryTaggedVisiblePlaceOnce() throws {
        let c = try F.catalog()
        // Not listed: m and p (no category), r s t (country-only, hidden in Global), u (retired), v (umbrella, unvisited).
        #expect(rest(c, Set(Category.allCases)) == ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "n", "o", "q", "w", "x", "z"])
    }

    @Test func homeScopeListsOnlyTheCountrysPlacesAndShowsCountryOnlyOnes() throws {
        let c = try F.catalog()
        #expect(rest(c, [.landmarks], .home, home: "US") == ["h", "i", "s", "w", "x"], "s is Russian and US: shown at home, j is Swiss only")
        #expect(rest(c, [.historicSites], .home, home: "US") == ["g", "t"], "t is country-only: listed in its own country")
        #expect(rest(c, [.historicSites], .global) == ["f", "g"])
        #expect(rest(c, [.castles], .home, home: "RU") == ["r"])
        #expect(rest(c, [.castles], .home, home: "US") == [])
        #expect(rest(c, [.castles], .global) == ["f"], "the Russian castle is hidden in Global")
    }

    @Test func kindFilterNarrowsTheListAndPagingWalksIt() throws {
        let c = try F.catalog()
        #expect(rest(c, [.landmarks, .natureReserves], kind: .protected) == ["d", "e", "q", "z"])
        #expect(rest(c, Set(Category.allCases), offset: 2, limit: 3) == ["c", "d", "e"])
    }

    @Test func excludingIsAliasAware() throws {
        let c = try F.catalog()
        #expect(rest(c, [.nationalParks], excluding: ["a"]) == ["b"])
        #expect(rest(c, [.nationalParks], excluding: ["al_old"]) == ["b"], "al_old is an alias of a")
    }

    @Test func anUnvisitedUmbrellaIsHiddenAndAVisitedOneJoinsItsCategories() throws {
        let c = try F.catalog()
        #expect(rest(c, [.unesco]) == ["f", "w"])
        #expect(rest(c, [.unesco], visited: ["v"]) == ["f", "v", "w"])
        #expect(rest(c, [.unesco], .home, home: "US", visited: ["v"]) == ["v", "w"])
    }

    // MARK: Category chips

    @Test func aChipListsItsMembersOnlyWhileTheCategoryIsEnabled() throws {
        let c = try F.catalog()
        let enabled: Set<Category> = [.mountains, .natureReserves]
        #expect(chip(c, .mountains, enabled) == ["q", "z"])
        #expect(chip(c, .natureReserves, enabled) == ["d", "e", "q", "z"])
        #expect(chip(c, .lakes, enabled) == [], "lakes is not enabled")
        #expect(chip(c, .nationalParks, [.cities]) == [], "a former base group switched off lists nothing, like any category")
        #expect(chip(c, .cities, [.cities]) == ["k", "n"])
    }

    @Test func aChipFollowsTheSameUnionRuleAsTheList() throws {
        let c = try F.catalog()
        #expect(chip(c, .lakes, [.mountains, .lakes]) == ["j", "z"])
        #expect(chips(c, [.mountains, .lakes], [.mountains, .lakes]) == ["j", "q", "z"])
        #expect(chips(c, [.mountains, .lakes], [.mountains, .natureReserves]) == ["q", "z"], "only the enabled part of the selection counts")
        #expect(chips(c, [.natureReserves, .mountains], [.mountains, .natureReserves]) == ["d", "e", "q", "z"])
        #expect(chips(c, [.lakes], []) == [])
    }

    // MARK: D3: chip and Settings counts equal what the tapped chip lists

    @Test func chipCountEqualsTheLengthOfTheChipList() throws {
        let c = try F.catalog()
        let enabledSets: [Set<Category>] = [[], [.nationalParks], [.cities, .capitals], [.mountains, .lakes, .natureReserves],
                                            [.landmarks, .unesco, .regionalCities], Set(Category.allCases)]
        var diffs: [String] = []
        for (scope, home) in F.scopes {
            for enabled in enabledSets {
                for g in Category.allCases {
                    let count = c.chipCount(in: scope, homeCountry: home, group: g, enabled: enabled, visitedIDs: [])
                    let list = chip(c, g, enabled, scope, home: home)
                    if count != list.count { diffs.append("\(scope)/\(home) \(g) enabled=\(enabled.map(\.rawValue).sorted()) count=\(count) list=\(list)") }
                }
            }
        }
        #expect(diffs == [])
    }

    @Test func chipCountIncludesTheUnratedMembers() throws {
        let c = try F.catalog()
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .nationalParks, enabled: [.nationalParks], visitedIDs: []) == 2, "a and the non-featured b")
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .beaches, enabled: [.beaches], visitedIDs: []) == 1, "j is not featured")
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .nationalParks, enabled: [.cities], visitedIDs: []) == 0)
    }

    // MARK: D7: Cities layer and popular

    @Test func popularIgnoresTheCitiesLayer() throws {
        let c = try F.catalog()
        func popular(_ enabled: Set<Category>) -> [String] {
            F.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 100, excluding: [], enabled: enabled, visitedIDs: []))
        }
        #expect(popular([.cities, .regionalCities]) == ["k", "n"], "l (regionalCities only) is never suggested")
        #expect(popular([.regionalCities]) == [])
        #expect(popular([]) == [], "D13")
        #expect(popular([.cities, .mountains]) == ["k", "n", "q", "z"])
    }

    @Test func popularSkipsExcludedAndRespectsTheLimit() throws {
        let c = try F.catalog()
        let list = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 2, excluding: ["k"], enabled: [.cities, .mountains], visitedIDs: [])
        #expect(F.ids(list) == ["n", "q"])
    }

    // MARK: D8 / D9: untagged city and airport

    @Test func anUntaggedCityOrAirportIsReachableOnlyBySearchAndTheKindList() throws {
        let c = try F.catalog()
        let everything = Set(Category.allCases)
        #expect(!rest(c, everything).contains("m") && !rest(c, everything).contains("p"))
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "Untagged", featuredOnly: false, enabled: [], includingCountryOnly: false, visitedIDs: []).map(\.id) == ["m"])
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "Papa", featuredOnly: false, enabled: [], includingCountryOnly: false, visitedIDs: []).map(\.id) == ["p"])
        let kindList = F.ids(c.places(in: .global, homeCountry: "US", kind: .landmark, query: "", featuredOnly: false, enabled: [], includingCountryOnly: false, visitedIDs: []))
        #expect(kindList.contains("m") && kindList.contains("p"))
    }

    @Test func aVisitedUntaggedPlaceCountsAsExtraVisitedNotInACategory() throws {
        let c = try F.catalog()
        let s = Progress.summary(catalog: c, visits: [F.visit("m"), F.visit("p")], scope: .global, homeCountry: "US", enabled: [])
        #expect(s.extraVisited == 2)
        #expect(s.visited == 0)
    }

    // MARK: D4 / D14: progress thresholds (as implemented in step 1), independent of `enabled` except the Cities layer

    private func summary(_ c: Catalog, _ visits: [String], _ enabled: Set<Category>, _ scope: Scope = .global, home: String = "US") -> ProgressSummary {
        Progress.summary(catalog: c, visits: visits.map { F.visit($0) }, scope: scope, homeCountry: home, enabled: enabled)
    }

    @Test func globalProgressCountsOnlyFeaturedPlacesWithAProgressCategory() throws {
        let c = try F.catalog()
        let s = summary(c, [], [])
        // Featured, non-retired, non-umbrella, not country-only, with a kind category or an award interest: a c d f h i k n o q w z.
        #expect(s.total == 12)
        #expect(s.visited == 0)
        #expect(s.kinds.map(\.kind) == [.national, .regional, .protected, .landmark])
        #expect(s.kinds.map(\.total) == [1, 1, 3, 7])
        #expect(s.groups.map(\.group.rawValue) == ["nationalParks", "stateAndRegionalParks", "natureReserves", "historicSites", "landmarks", "lighthouses",
                                                     "castles", "mountains", "capitals", "cities", "airports", "lakes", "unesco"])
        #expect(s.groups.map(\.total) == [1, 1, 3, 1, 3, 1, 1, 2, 1, 2, 1, 1, 2])
        #expect(s.extraVisited == 0)
    }

    @Test func progressDoesNotDependOnWhichCategoriesAreEnabled() throws {
        let c = try F.catalog()
        let none = summary(c, ["a", "j"], [])
        #expect(summary(c, ["a", "j"], [.nationalParks]) == none)
        #expect(summary(c, ["a", "j"], Set(Category.allCases).subtracting([.regionalCities])) == none)
        #expect(summary(c, ["a", "j"], [.cities, .lakes, .unesco]) == none)
    }

    @Test func theCitiesLayerCountsOnlyWhileRegionalCitiesIsEnabled() throws {
        let c = try F.catalog()
        let on = summary(c, [], [.regionalCities])
        #expect(on.total == 13)
        #expect(on.kinds.map(\.total) == [1, 1, 3, 8])
        #expect(on.groups.last?.group == .regionalCities)
        #expect(on.groups.last?.total == 1)
        #expect(summary(c, [], Set(Category.allCases)) == on)
        // A visit to the layer-only place l: extra while the layer is off, a visited city while it is on.
        #expect(summary(c, ["l"], []).extraVisited == 1)
        #expect(summary(c, ["l"], []).visited == 0)
        let visited = summary(c, ["l"], [.regionalCities])
        #expect(visited.visited == 1)
        #expect(visited.extraVisited == 0)
        #expect(visited.groups.last?.visited == 1)
    }

    @Test func aVisitedUnratedPlaceCountsOnBothSidesOfEveryCategoryItBelongsTo() throws {
        let c = try F.catalog()
        // b: unrated national park. j: unrated landmark in beaches and lakes (a base group and two interests). p, m: no category.
        let s = summary(c, ["b", "j", "p", "m"], [])
        #expect(s.visited == 2)
        #expect(s.total == 14)
        #expect(s.extraVisited == 2)
        #expect(s.kinds.map(\.visited) == [1, 0, 0, 1])
        #expect(s.kinds.map(\.total) == [2, 1, 3, 8])
        #expect(s.groups.map(\.group.rawValue) == ["nationalParks", "stateAndRegionalParks", "natureReserves", "historicSites", "landmarks", "lighthouses",
                                                     "castles", "mountains", "capitals", "cities", "beaches", "airports", "lakes", "unesco"])
        #expect(s.groups.map(\.visited) == [1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 1, 0])
        #expect(s.groups.map(\.total) == [2, 1, 3, 1, 4, 1, 1, 2, 1, 2, 1, 1, 2, 2])
    }

    @Test func aVisitNeverDropsOutThroughAnAlias() throws {
        let c = try F.catalog()
        // al_old is a dropped duplicate of the featured park a: counted once, the total does not grow.
        let s = summary(c, ["a", "al_old"], [])
        #expect(s.visited == 1)
        #expect(s.total == 12)
    }

    @Test func homeProgressCountsTheCountrysFeaturedPlacesIncludingCountryOnlyOnes() throws {
        let c = try F.catalog()
        let s = summary(c, [], [], .home, home: "US")
        // a c h i k o s t w (s is Russian and US, t is country-only: both belong to the US list).
        #expect(s.total == 9)
        #expect(s.kinds.map(\.kind) == [.national, .regional, .landmark])
        #expect(s.kinds.map(\.total) == [1, 1, 7])
        #expect(s.groups.map(\.group.rawValue) == ["nationalParks", "stateAndRegionalParks", "historicSites", "landmarks", "lighthouses", "cities",
                                                     "sacredPlaces", "airports", "unesco"])
        #expect(s.groups.map(\.total) == [1, 1, 1, 4, 1, 1, 1, 1, 1])
    }

    // MARK: featuredOnly and popular = isFeatured && isShown(in: enabled), one rule for every category (orchestrator answer 2026-12-23)

    private func featuredOnly(_ c: Catalog, _ enabled: Set<Category>, kind: PlaceKind? = nil) -> [String] {
        F.ids(c.places(in: .global, homeCountry: "US", kind: kind, query: "", featuredOnly: true, enabled: enabled, includingCountryOnly: false, visitedIDs: []))
    }

    private func popular(_ c: Catalog, _ enabled: Set<Category>) -> [String] {
        F.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 100, excluding: [], enabled: enabled, visitedIDs: []))
    }

    @Test func featuredOnlyDropsTheUnratedMembersOfAnEnabledCategory() throws {
        let c = try F.catalog()
        #expect(featuredOnly(c, [.nationalParks]) == ["a"], "b is a member but not featured")
        #expect(rest(c, [.nationalParks]) == ["a", "b"], "the list still shows it (D1)")
        #expect(featuredOnly(c, [.natureReserves]) == ["d", "q", "z"], "e is not featured")
        #expect(featuredOnly(c, [.beaches]) == [], "the old interest exemption is gone: j is not featured")
        #expect(featuredOnly(c, [.cities, .mountains]) == ["k", "n", "q", "z"])
        #expect(featuredOnly(c, [.landmarks, .cities], kind: .landmark) == ["h", "i", "k", "n", "w"], "j and x are unrated, l is not enabled")
        #expect(featuredOnly(c, []) == [])
    }

    @Test func popularIsFeaturedAndShownInEnabledCategories() throws {
        let c = try F.catalog()
        #expect(popular(c, [.nationalParks]) == ["a"])
        #expect(popular(c, [.natureReserves]) == ["d", "q", "z"])
        #expect(popular(c, [.landmarks]) == ["h", "i", "w"], "j and x are unrated; s is Russian, hidden in Global")
        #expect(popular(c, [.beaches, .filmLocations, .caves]) == [], "only unrated members")
    }

    @Test func chipCountIsTheChipListEvenWhenItHoldsUnratedMembers() throws {
        let c = try F.catalog()
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .natureReserves, enabled: [.natureReserves], visitedIDs: []) == 4, "d e q z")
    }

    // MARK: Cache correctness: one catalog, alternating enabled sets

    private struct Expected {
        let enabled: Set<Category>
        let rest: [String]
        let popular: [String]
        let chips: [Category: [String]]   // a category not named here lists nothing
    }

    private static let cacheCases: [Expected] = [
        Expected(enabled: [.mountains], rest: ["q", "z"], popular: ["q", "z"], chips: [.mountains: ["q", "z"]]),
        Expected(enabled: [.mountains, .lakes], rest: ["j", "q", "z"], popular: ["q", "z"], chips: [.mountains: ["q", "z"], .lakes: ["j", "z"]]),
        Expected(enabled: [.lakes], rest: ["j", "z"], popular: ["z"], chips: [.lakes: ["j", "z"]]),
        Expected(enabled: [], rest: [], popular: [], chips: [:]),
        Expected(enabled: [.castles], rest: ["f"], popular: ["f"], chips: [.castles: ["f"]]),
        Expected(enabled: [.unesco], rest: ["f", "w"], popular: ["f", "w"], chips: [.unesco: ["f", "w"]]),
        Expected(enabled: [.regionalCities], rest: ["l"], popular: [], chips: [.regionalCities: ["l"]]),
        Expected(enabled: [.castles, .unesco], rest: ["f", "w"], popular: ["f", "w"], chips: [.castles: ["f"], .unesco: ["f", "w"]]),
    ]

    @Test func oneCatalogAnswersEveryEnabledSetCorrectlyWhateverTheOrderOfTheCalls() throws {
        let c = try F.catalog()
        let order = Array(Self.cacheCases.indices)
        let sequences = [order, order.reversed(), order, [3, 0, 3, 1, 2, 1, 6, 5, 4, 7, 0]]
        for (round, seq) in sequences.enumerated() {
            for k in seq {
                let e = Self.cacheCases[k]
                let label = "round \(round) enabled=\(e.enabled.map(\.rawValue).sorted())"
                #expect(rest(c, e.enabled) == e.rest, "rest \(label)")
                #expect(popular(c, e.enabled) == e.popular, "popular \(label)")
                for g in [Category.mountains, .lakes, .castles, .unesco, .regionalCities, .nationalParks] {
                    let want = e.chips[g] ?? []
                    #expect(chip(c, g, e.enabled) == want, "chip \(g) \(label)")
                    #expect(c.chipCount(in: .global, homeCountry: "US", group: g, enabled: e.enabled, visitedIDs: []) == want.count, "count \(g) \(label)")
                }
            }
        }
    }

    @Test func theVisibleUmbrellaCacheFollowsTheVisitsWhateverTheEnabledSetsBetween() throws {
        let c = try F.catalog()
        for _ in 0..<3 {
            #expect(rest(c, [.unesco]) == ["f", "w"])
            #expect(rest(c, [.unesco], visited: ["v"]) == ["f", "v", "w"])
            #expect(rest(c, [.lakes]) == ["j", "z"])
            #expect(chip(c, .unesco, [.unesco], visited: ["v"]) == ["f", "v", "w"])
            #expect(chip(c, .unesco, [.unesco]) == ["f", "w"])
            #expect(c.chipCount(in: .global, homeCountry: "US", group: .unesco, enabled: [.unesco], visitedIDs: ["v"]) == 3)
            #expect(c.chipCount(in: .global, homeCountry: "US", group: .unesco, enabled: [.unesco], visitedIDs: []) == 2)
            #expect(rest(c, [], visited: ["v"]) == [])
        }
    }

    // MARK: D8: a plain search or kind list does not look at `enabled`

    @Test func plainSearchAndKindListsGiveTheSameIdsForEveryEnabledSet() throws {
        let c = try F.catalog()
        func search(_ q: String, _ enabled: Set<Category>, kind: PlaceKind? = nil) -> [String] {
            F.ids(c.places(in: .global, homeCountry: "US", kind: kind, query: q, featuredOnly: false, enabled: enabled, includingCountryOnly: false, visitedIDs: []))
        }
        let sets: [Set<Category>] = [[], Set(Category.allCases), [.lakes]]
        // "Juliet" is in beaches and lakes, "Untagged" and "Papa" are in no category, "Hotel" is a plain landmark.
        for (query, want) in [("Juliet", ["j"]), ("Untagged", ["m"]), ("Papa", ["p"]), ("Hotel", ["h"]), ("Zulu", ["z"])] {
            for e in sets { #expect(search(query, e) == want, "'\(query)' enabled=\(e.map(\.rawValue).sorted())") }
        }
        let landmarks = ["f", "g", "h", "i", "j", "k", "l", "m", "n", "o", "p", "w", "x"]
        for e in sets {
            #expect(search("", e, kind: .landmark) == landmarks, "kind list enabled=\(e.map(\.rawValue).sorted())")
            #expect(search("Juliet", e, kind: .landmark) == ["j"])
            #expect(search("Untagged", e, kind: .landmark) == ["m"])
            #expect(search("Quebec", e, kind: .landmark) == [], "q is a protected area")
        }
    }

    // MARK: featuredOnly and popular with every category enabled

    @Test func featuredOnlyAndPopularWithEveryCategoryEnabledStillDropTheUnratedMembers() throws {
        let c = try F.catalog()
        let all = Set(Category.allCases)
        // Unrated members b e g j p x stay out; m has no category; r s t are hidden in Global; u is retired; v is an unvisited umbrella.
        #expect(featuredOnly(c, all) == ["a", "c", "d", "f", "h", "i", "k", "l", "n", "o", "q", "w", "z"])
        #expect(popular(c, all) == ["a", "c", "d", "f", "h", "i", "k", "n", "o", "q", "w", "z"], "l is Cities-layer only: never suggested")
        #expect(rest(c, all).contains("b") && rest(c, all).contains("x"), "the lists still show the unrated ones")
    }

    // MARK: Progress at home and with hidden / retired / visited special places

    @Test func homeProgressInRussiaAndSwitzerland() throws {
        let c = try F.catalog()
        let ru = summary(c, [], [], .home, home: "RU")
        #expect(ru.total == 2, "r and s")
        #expect(ru.kinds.map(\.kind) == [.landmark] && ru.kinds.map(\.total) == [2])
        #expect(ru.groups.map(\.group.rawValue) == ["historicSites", "landmarks", "castles"])
        #expect(ru.groups.map(\.total) == [1, 1, 1])
        let ch = summary(c, [], [], .home, home: "CH")
        #expect(ch.total == 2, "q and z; j and p are not featured")
        #expect(ch.kinds.map(\.kind) == [.protected] && ch.kinds.map(\.total) == [2])
        #expect(ch.groups.map(\.group.rawValue) == ["natureReserves", "mountains", "lakes"])
        #expect(ch.groups.map(\.total) == [2, 2, 1])
        let chVisited = summary(c, ["j", "p"], [], .home, home: "CH")
        #expect(chVisited.visited == 1 && chVisited.extraVisited == 1, "j is in landmarks, beaches and lakes; p has no category")
        #expect(chVisited.total == 3)
    }

    @Test func globalProgressWithVisitedRussianCountryOnlyRetiredAndUmbrellaPlaces() throws {
        let c = try F.catalog()
        let base = summary(c, [], [])
        let s = summary(c, ["r", "s", "t", "u", "v"], [])
        // Visited places count on both sides: r (castle, castles), s (tower), t (temple, sacredPlaces, country-only), v (umbrella, unesco).
        // The retired u is not a place any more: it is neither counted nor extra.
        #expect(s.visited == 4)
        #expect(s.total == base.total + 4)
        #expect(s.extraVisited == 0)
        #expect(s.groups.map(\.group.rawValue) == ["nationalParks", "stateAndRegionalParks", "natureReserves", "historicSites", "landmarks", "lighthouses",
                                                     "castles", "mountains", "capitals", "cities", "sacredPlaces", "airports", "lakes", "unesco"])
    }
}
