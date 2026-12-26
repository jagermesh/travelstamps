import Testing
import Foundation
@testable import RoampassCore

struct InterestQueryTests {
    typealias I = InterestFixture

    private func ids(_ c: Catalog, _ g: Category, scope: Scope = .global, home: String = "US", featuredOnly: Bool = true,
                     _ interests: Set<Category> = []) -> [String] {
        I.ids(c.places(in: scope, homeCountry: home, group: g, query: "", featuredOnly: featuredOnly, enabled: Enabled.of(interests)))
    }

    // MARK: places(group:)

    @Test func withoutInterestsOnlyBaseFeaturedPlacesAreShown() throws {
        let c = try I.mixed()
        #expect(ids(c, .nationalParks) == ["n1"])
        #expect(ids(c, .natureReserves) == ["m2"])
        #expect(ids(c, .historicSites) == ["c2"])
        #expect(ids(c, .landmarks) == ["l2", "plain"])
        for g in Category.allCases.dropFirst(6) { #expect(ids(c, g).isEmpty, "\(g)") }
    }

    @Test func enablingAnInterestShowsAllItsPlacesInItsOwnGroupAndFeaturedOnesStayInTheBaseGroup() throws {
        let c = try I.mixed()
        #expect(ids(c, .lighthouses, featuredOnly: false, [.lighthouses]) == ["l1", "l2"], "D1: every member, rated or not")
        #expect(ids(c, .lighthouses, [.lighthouses]) == ["l2"], "featured-only surfaces keep the rated one: the interest exemption is gone")
        #expect(ids(c, .landmarks, [.lighthouses]) == ["l2", "plain"])          // featured l2 keeps its base membership
        #expect(ids(c, .castles, featuredOnly: false, [.castles]) == ["c1", "c2", "cch"])
        #expect(ids(c, .castles, [.castles]) == ["c2"])
        #expect(ids(c, .historicSites, [.castles]) == ["c2"])
        #expect(ids(c, .mountains, featuredOnly: false, [.mountains]) == ["m1", "m2"])
        #expect(ids(c, .mountains, [.mountains]) == ["m2"])
        #expect(ids(c, .natureReserves, [.mountains]) == ["m2"])
        #expect(ids(c, .diveSites, featuredOnly: false, [.diveSites]) == ["d1"])
        #expect(ids(c, .diveSites, [.diveSites]).isEmpty, "d1 is not featured")
        #expect(ids(c, .caves, featuredOnly: false, [.caves]) == ["cv1"])
        #expect(ids(c, .caves, [.caves]).isEmpty, "cv1 is not featured")
        // Other interests stay hidden.
        #expect(ids(c, .castles, [.lighthouses]).isEmpty)
        #expect(ids(c, .historicSites, [.lighthouses]) == ["c2"])
    }

    @Test func disabledInterestGroupIsEmptyEvenWithoutFeaturedOnly() throws {
        let c = try I.mixed()
        #expect(ids(c, .castles, featuredOnly: false, []).isEmpty)
        #expect(Set(ids(c, .historicSites, featuredOnly: false, [])) == ["c1", "c2", "cch"])
        #expect(Set(ids(c, .historicSites, featuredOnly: false, [.castles])) == ["c1", "c2", "cch"])
        #expect(ids(c, .castles, featuredOnly: false, [.castles]) == ["c1", "c2", "cch"])
    }

    @Test func retiredInterestPlacesNeverAppear() throws {
        let c = try I.mixed()
        for interests: Set<Category> in [[], [.lighthouses]] {
            for g in Category.allCases {
                #expect(!ids(c, g, featuredOnly: false, interests).contains("gone"))
            }
        }
    }

    @Test func homeScopeAppliesToInterestPlaces() throws {
        let c = try I.mixed()
        #expect(ids(c, .castles, scope: .home, home: "CH", featuredOnly: false, [.castles]) == ["cch"])
        #expect(ids(c, .castles, scope: .home, home: "US", featuredOnly: false, [.castles]) == ["c1", "c2"])
        #expect(ids(c, .castles, scope: .home, home: "US", [.castles]) == ["c2"])
        #expect(ids(c, .castles, scope: .home, home: "FR", featuredOnly: false, [.castles]).isEmpty)
        #expect(ids(c, .historicSites, scope: .home, home: "CH", []).isEmpty)
    }

    @Test func queryFindsHiddenInterestPlacesWithoutFeaturedOnly() throws {
        let c = try I.mixed()
        let found = c.places(in: .global, homeCountry: "US", kind: nil, query: "Name l1", enabled: Enabled.of())
        #expect(I.ids(found) == ["l1"])
        let viaGroup = c.places(in: .global, homeCountry: "US", group: .historicSites, query: "cch", featuredOnly: false, enabled: Enabled.of())
        #expect(I.ids(viaGroup) == ["cch"])
        #expect(c.places(in: .global, homeCountry: "US", group: .historicSites, query: "cch", featuredOnly: true, enabled: Enabled.of()).isEmpty)
        #expect(c.places(in: .global, homeCountry: "US", group: .castles, query: "cch", featuredOnly: true, enabled: Enabled.of([.castles])).isEmpty,
                "cch is not featured: featured-only drops it even though its category is enabled")
        #expect(I.ids(c.places(in: .global, homeCountry: "US", group: .castles, query: "cch", featuredOnly: false,
                               enabled: Enabled.of([.castles]))) == ["cch"])
    }

    @Test func kindVariantUsesTheShownPredicate() throws {
        let c = try I.mixed()
        func kind(_ i: Set<Category>) -> Set<String> {
            Set(I.ids(c.places(in: .global, homeCountry: "US", kind: .landmark, query: "", featuredOnly: true, enabled: Enabled.of(i))))
        }
        #expect(kind([]) == ["l2", "c2", "plain"])
        #expect(kind([.lighthouses]) == ["l2", "c2", "plain"], "l1 is a lighthouse but not featured")
        #expect(kind(Set(CategorySets.stored)) == ["l2", "c2", "plain"], "every category enabled: still only the featured places")
        let protected = c.places(in: .global, homeCountry: "US", kind: .protected, query: "", featuredOnly: true, enabled: Enabled.of([.mountains]))
        #expect(Set(I.ids(protected)) == ["m2"], "m1 is a mountain but not featured")
        let all = c.places(in: .global, homeCountry: "US", kind: .landmark, query: "", featuredOnly: false, enabled: Enabled.of())
        #expect(Set(I.ids(all)).isSuperset(of: ["l1", "c1", "d1", "cv1"]))
    }

    @Test func shownGroupsCoverTheShownPlacesAndOverlapOnlyThroughInterests() throws {
        let c = try I.mixed()
        for interests in [Set<Category>(), [.lighthouses], [.castles, .caves], Set(CategorySets.stored)] {
            let groups = Category.ordered(Enabled.of(interests))
            let split = groups.flatMap { ids(c, $0, interests) }
            let shown = c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of(interests))
            #expect(Set(split) == Set(I.ids(shown)), "interests \(interests)")
            #expect(split.count >= shown.count)
            if interests.isEmpty { #expect(split.count == shown.count) }      // no interest: every place in exactly one group
        }
        // l2 is a featured lighthouse: base group landmarks plus the lighthouses interest.
        let both = Category.ordered(Enabled.of([.lighthouses])).filter { ids(c, $0, [.lighthouses]).contains("l2") }
        #expect(both == [.landmarks, .lighthouses])
    }

    @Test func chipCountAndKindCountEqualTheShownQueryCount() throws {
        let c = try I.mixed()
        for interests in [Set<Category>(), [.lighthouses], [.castles, .mountains], Set(CategorySets.stored)] {
            for scope in [Scope.home, .global] {
                for home in ["US", "CH"] {
                    for g in Category.allCases {
                        // D3: the chip count is what the tapped chip lists: every member, rated or not.
                        #expect(c.chipCount(in: scope, homeCountry: home, group: g, enabled: Enabled.of(interests))
                                == ids(c, g, scope: scope, home: home, featuredOnly: false, interests).count, "\(scope) \(home) \(g) \(interests)")
                    }
                    for k in PlaceKind.allCases {
                        let q = c.places(in: scope, homeCountry: home, kind: k, query: "", featuredOnly: true, enabled: Enabled.of(interests))
                        #expect(c.featuredCount(in: scope, homeCountry: home, kind: k, enabled: Enabled.of(interests)) == q.count)
                    }
                }
            }
        }
    }

    @Test func defaultInterestsKeepTheOldBehaviour() throws {
        let c = try I.mixed()
        #expect(c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: true, enabled: Enabled.of())
                == c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: true, enabled: Enabled.of([])))
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of())
                == c.chipCount(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of([])))
    }

    // MARK: Progress

    private func visit(_ id: String) -> Visit { AwardFixture.visit(id, day: 1) }

    private func summary(_ c: Catalog, _ ids: [String], _ interests: Set<Category>, scope: Scope = .global,
                         home: String = "US") -> ProgressSummary {
        Progress.summary(catalog: c, visits: ids.map(visit), scope: scope, homeCountry: home, enabled: Enabled.of(interests))
    }

    private func entry(_ s: ProgressSummary, _ g: Category) -> GroupProgress? { s.groups.first { $0.group == g } }

    @Test func ringsAlwaysFollowEveryInterestInOrderAndOmitEmptyOnes() throws {
        let c = try I.mixed()
        // Only featured places count when unvisited: the dive site (d1) and the cave (cv1) are not featured, so their rings are empty and omitted.
        let full: [Category] = [.nationalParks, .natureReserves, .historicSites, .landmarks,
                                  .lighthouses, .castles, .mountains]
        for enabled in [Set<Category>(), [.caves, .lighthouses], [.mountains], Set(CategorySets.stored)] {
            #expect(summary(c, [], enabled).groups.map(\.group) == full, "\(enabled)")
        }
        #expect(entry(summary(c, [], []), .mountains)?.total == 1, "m2 only; m1 is not featured")
        // A visit to the non-featured dive site and cave brings their rings in (both sides), still in the fixed order.
        let visited = summary(c, ["d1", "cv1"], [])
        #expect(visited.groups.map(\.group) == [.nationalParks, .natureReserves, .historicSites, .landmarks,
                                               .lighthouses, .castles, .mountains, .diveSites, .caves])
        #expect(entry(visited, .diveSites) == GroupProgress(group: .diveSites, visited: 1, total: 1))
        #expect(entry(visited, .caves) == GroupProgress(group: .caves, visited: 1, total: 1))
        #expect(summary(c, [], [.castles], scope: .home, home: "FR").groups.isEmpty)
    }

    @Test func visitToAnInterestPlaceCountsInItsGroupWhateverIsEnabled() throws {
        let c = try I.mixed()
        let visits = ["l1", "n1", "nf", "gone", "wd:nope", "l1"]
        for enabled in [Set<Category>(), [.lighthouses], Set(CategorySets.stored)] {
            let s = summary(c, visits, enabled)
            #expect(entry(s, .nationalParks)?.visited == 2, "n1 and the non-featured nf both count")
            #expect(entry(s, .nationalParks)?.total == 2)
            #expect(entry(s, .lighthouses)?.visited == 1)
            #expect(entry(s, .lighthouses)?.total == 2)
            #expect(s.extraVisited == 0, "a visited non-featured place counts, nothing is extra")
            #expect(s.visited == 3)
        }
    }

    @Test func popularInterestPlaceCountsInItsBaseGroupAndItsInterestGroup() throws {
        let c = try I.mixed()
        for enabled in [Set<Category>(), [.lighthouses]] {
            let s = summary(c, ["l2"], enabled)
            #expect(entry(s, .landmarks)?.total == 2)          // l2 and plain
            #expect(entry(s, .landmarks)?.visited == 1)
            #expect(entry(s, .lighthouses)?.visited == 1)
            #expect(s.visited == 1, "overall counts the place once")
        }
    }

    @Test func groupSumsCoverTheOverallTotalsForEveryCombination() throws {
        let c = try I.mixed()
        let all = ["n1", "nf", "l1", "l2", "c1", "c2", "cch", "m1", "m2", "d1", "cv1", "gone", "plain", "nope"]
        for interests in [Set<Category>(), [.lighthouses], [.castles, .caves], [.mountains, .diveSites], Set(CategorySets.stored)] {
            for scope in [Scope.home, .global] {
                for home in ["US", "CH", "ZZ"] {
                    for visits in [[], ["l1"], all] {
                        let s = summary(c, visits, interests, scope: scope, home: home)
                        let groupVisited = s.groups.reduce(0) { $0 + $1.visited }
                        let groupTotal = s.groups.reduce(0) { $0 + $1.total }
                        #expect(groupVisited >= s.visited && groupTotal >= s.total, "\(interests) \(scope) \(home)")
                        #expect(s == summary(c, visits, Set(CategorySets.stored), scope: scope, home: home), "\(interests) \(scope) \(home)")
                        #expect(s.kinds.reduce(0) { $0 + $1.total } == s.total)
                        #expect(s.kinds.reduce(0) { $0 + $1.visited } == s.visited)
                        #expect(s.groups.allSatisfy { $0.total > 0 })
                        let order = Category.ordered(Enabled.of(Set(CategorySets.stored)))
                        #expect(s.groups.map(\.group) == order.filter { g in s.groups.contains { $0.group == g } })
                    }
                }
            }
        }
    }

    @Test func kindsCountEveryPlaceShownWithAllGroupsEnabled() throws {
        let c = try I.mixed()
        // Featured landmarks with a category (l2, c2, plain) plus the visited non-featured l1.
        let expected = c.places.filter { !$0.retired && $0.kind == .landmark && ($0.isFeatured || $0.id == "l1") && ($0.hasKindCategory || !$0.interests.isEmpty) }.count
        #expect(expected == 4)
        for enabled in [Set<Category>(), [.lighthouses]] {
            let s = summary(c, ["l1"], enabled)
            #expect(s.kinds.first { $0.kind == .landmark }?.total == expected)
            #expect(s.kinds.first { $0.kind == .landmark }?.visited == 1)
        }
    }

    @Test func defaultSummaryEqualsEmptyInterests() throws {
        let c = try I.mixed()
        let visits = ["n1", "l1"].map(visit)
        #expect(Progress.summary(catalog: c, visits: visits, scope: .global, homeCountry: "US", enabled: Enabled.of())
                == Progress.summary(catalog: c, visits: visits, scope: .global, homeCountry: "US", enabled: Enabled.of([])))
    }
}
