import Testing
import Foundation
@testable import RoampassCore

/// Base groups are user-switchable too: `hiddenBase` removes base groups from lists and queries only.
/// Rings, badges and the journal ignore it and always cover every group.
struct InterestHiddenBaseTests {
    typealias I = InterestFixture
    typealias A = AwardFixture

    static let uiDefaultHidden: Set<PlaceGroup> = [.stateAndRegionalParks, .natureReserves, .historicSites]
    static let allBase = Set(PlaceGroup.baseGroups)

    private func place(_ c: Catalog, _ id: String) throws -> Place { try #require(c.place(id: id)) }

    private func ids(_ c: Catalog, _ g: PlaceGroup, scope: Scope = .global, home: String = "US", featuredOnly: Bool = true,
                     interests: Set<Interest> = [], hidden: Set<PlaceGroup> = []) -> [String] {
        I.ids(c.places(in: scope, homeCountry: home, group: g, query: "", featuredOnly: featuredOnly,
                       interests: interests, hiddenBase: hidden))
    }

    // MARK: isShown

    @Test func shownIsInterestEnabledOrFeaturedInAVisibleBaseGroup() throws {
        let c = try I.mixed()
        let l2 = try place(c, "l2"), l1 = try place(c, "l1"), c1 = try place(c, "c1"), n1 = try place(c, "n1"), nf = try place(c, "nf")
        // Featured place: hidden only through its base group.
        #expect(n1.isShown(enabled: [], hiddenBase: []))
        #expect(!n1.isShown(enabled: [], hiddenBase: [.nationalParks]))
        #expect(n1.isShown(enabled: [], hiddenBase: [.landmarks, .historicSites]))
        // Featured interest place with a disabled interest stays in its base group: hiding it hides the place.
        #expect(l2.isShown(enabled: [], hiddenBase: []))
        #expect(!l2.isShown(enabled: [], hiddenBase: [.landmarks]))
        #expect(!l2.isShown(enabled: [.castles], hiddenBase: [.landmarks]))
        // Enabled interest shows the place whatever happens to its base group.
        #expect(l2.isShown(enabled: [.lighthouses], hiddenBase: [.landmarks]))
        #expect(c1.isShown(enabled: [.castles], hiddenBase: [.historicSites]))
        #expect(!c1.isShown(enabled: [], hiddenBase: []))
        #expect(l1.isShown(enabled: [.lighthouses], hiddenBase: Self.allBase))
        // Not featured and no interest: never shown.
        #expect(!nf.isShown(enabled: Set(Interest.allCases), hiddenBase: []))
    }

    @Test func interestGroupsInHiddenBaseAreIgnored() throws {
        let c = try I.mixed()
        let c1 = try place(c, "c1"), n1 = try place(c, "n1")
        #expect(c1.isShown(enabled: [.castles], hiddenBase: [.castles]))
        #expect(n1.isShown(enabled: [], hiddenBase: [.castles, .lighthouses]))
    }

    @Test func defaultHiddenBaseEqualsTheOldPredicate() throws {
        let c = try I.mixed()
        for p in c.places {
            for e in [Set<Interest>(), [.castles], Set(Interest.allCases)] {
                #expect(p.isShown(enabled: e, hiddenBase: []) == p.isShown(enabled: e), "\(p.id) \(e)")
            }
        }
    }

    // MARK: groups(enabling:hiddenBase:)

    @Test func groupsEnablingSkipsHiddenBaseGroupsAndKeepsOrder() {
        #expect(PlaceGroup.groups(enabling: [], hiddenBase: []) == PlaceGroup.baseGroups)
        #expect(PlaceGroup.groups(enabling: [], hiddenBase: Self.uiDefaultHidden) == [.nationalParks, .landmarks])
        #expect(PlaceGroup.groups(enabling: [.caves, .castles], hiddenBase: [.nationalParks])
                == [.stateAndRegionalParks, .natureReserves, .historicSites, .landmarks, .castles, .caves])
        #expect(PlaceGroup.groups(enabling: [.caves], hiddenBase: Self.allBase) == [.caves])
        #expect(PlaceGroup.groups(enabling: [], hiddenBase: Self.allBase).isEmpty)
        // Interest groups listed in hiddenBase are ignored.
        #expect(PlaceGroup.groups(enabling: [.castles], hiddenBase: [.castles]) == PlaceGroup.baseGroups + [.castles])
        #expect(PlaceGroup.groups(enabling: [.castles]) == PlaceGroup.groups(enabling: [.castles], hiddenBase: []))
    }

    // MARK: Queries

    @Test func hiddenBaseGroupQueriesReturnNothingWhenFeaturedOnly() throws {
        let c = try I.mixed()
        #expect(ids(c, .nationalParks) == ["n1"])
        #expect(ids(c, .nationalParks, hidden: [.nationalParks]).isEmpty)
        #expect(ids(c, .landmarks, hidden: [.landmarks]).isEmpty)
        #expect(ids(c, .historicSites, hidden: [.landmarks]) == ["c2"])
        // Search without featuredOnly still sees everything.
        #expect(Set(ids(c, .nationalParks, featuredOnly: false, hidden: [.nationalParks])) == ["n1", "nf"])
        let found = c.places(in: .global, homeCountry: "US", kind: nil, query: "Name n1", featuredOnly: false,
                             interests: [], hiddenBase: Self.allBase)
        #expect(I.ids(found) == ["n1"])
    }

    @Test func kindVariantUsesTheHiddenBasePredicate() throws {
        let c = try I.mixed()
        func kind(_ k: PlaceKind, _ hidden: Set<PlaceGroup>, _ interests: Set<Interest> = []) -> Set<String> {
            Set(I.ids(c.places(in: .global, homeCountry: "US", kind: k, query: "", featuredOnly: true,
                               interests: interests, hiddenBase: hidden)))
        }
        #expect(kind(.national, []) == ["n1"])
        #expect(kind(.national, [.nationalParks]).isEmpty)
        #expect(kind(.landmark, [.landmarks]) == ["c2"])
        #expect(kind(.landmark, [.landmarks, .historicSites]).isEmpty)
        #expect(kind(.landmark, [.landmarks, .historicSites], [.castles]) == ["c1", "c2", "cch"])
    }

    @Test func enabledInterestStillShowsWhenItsBaseGroupIsHidden() throws {
        let c = try I.mixed()
        #expect(ids(c, .castles, interests: [.castles], hidden: [.historicSites]) == ["c1", "c2", "cch"])
        #expect(ids(c, .historicSites, interests: [.castles], hidden: [.historicSites]).isEmpty)
        #expect(ids(c, .castles, scope: .home, home: "CH", interests: [.castles], hidden: [.historicSites]) == ["cch"])
        // Disabled interest with a hidden base group: the featured castle disappears completely.
        #expect(ids(c, .historicSites, hidden: [.historicSites]).isEmpty)
        #expect(ids(c, .castles, hidden: [.historicSites]).isEmpty)
    }

    @Test func shownGroupsCoverTheShownPlacesForEveryHiddenCombination() throws {
        let c = try I.mixed()
        for hidden in [Set<PlaceGroup>(), [.nationalParks], Self.uiDefaultHidden, Self.allBase] {
            for interests in [Set<Interest>(), [.castles], Set(Interest.allCases)] {
                let groups = PlaceGroup.groups(enabling: interests, hiddenBase: hidden)
                let split = groups.flatMap { ids(c, $0, interests: interests, hidden: hidden) }
                let shown = c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true,
                                     interests: interests, hiddenBase: hidden)
                #expect(Set(split) == Set(I.ids(shown)), "hidden \(hidden) interests \(interests)")
                #expect(split.count >= shown.count)
                if interests.isEmpty { #expect(split.count == shown.count, "no overlap without interests") }
            }
        }
    }

    @Test func featuredCountEqualsTheShownQueryCountWithHiddenBase() throws {
        let c = try I.mixed()
        for hidden in [Set<PlaceGroup>(), [.nationalParks, .landmarks], Self.allBase] {
            for interests in [Set<Interest>(), [.lighthouses, .castles]] {
                for scope in [Scope.home, .global] {
                    for g in PlaceGroup.allCases {
                        #expect(c.featuredCount(in: scope, homeCountry: "US", group: g, interests: interests, hiddenBase: hidden)
                                == ids(c, g, scope: scope, interests: interests, hidden: hidden).count, "\(g) \(hidden) \(interests)")
                    }
                    for k in PlaceKind.allCases {
                        let q = c.places(in: scope, homeCountry: "US", kind: k, query: "", featuredOnly: true,
                                         interests: interests, hiddenBase: hidden)
                        #expect(c.featuredCount(in: scope, homeCountry: "US", kind: k, interests: interests, hiddenBase: hidden) == q.count)
                    }
                }
            }
        }
    }

    @Test func defaultHiddenBaseKeepsTheOldQueryBehaviour() throws {
        let c = try I.mixed()
        #expect(c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: true, interests: [.castles])
                == c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: true,
                            interests: [.castles], hiddenBase: []))
        #expect(c.featuredCount(in: .global, homeCountry: "US", group: .landmarks)
                == c.featuredCount(in: .global, homeCountry: "US", group: .landmarks, interests: [], hiddenBase: []))
    }

    // MARK: Progress

    private func visit(_ id: String) -> Visit { A.visit(id, day: 1) }

    private func summary(_ c: Catalog, _ ids: [String], interests: Set<Interest> = [], hidden: Set<PlaceGroup> = [],
                         scope: Scope = .global, home: String = "US") -> ProgressSummary {
        Progress.summary(catalog: c, visits: ids.map(visit), scope: scope, homeCountry: home, interests: interests, hiddenBase: hidden)
    }

    private func reference(_ c: Catalog, _ ids: [String], scope: Scope = .global, home: String = "US") -> ProgressSummary {
        summary(c, ids, interests: Set(Interest.allCases), hidden: [], scope: scope, home: home)
    }

    @Test func allBaseHiddenStillGivesFullRingsAndTotals() throws {
        let c = try I.mixed()
        let s = summary(c, ["n1", "l2", "c2"], hidden: Self.allBase)
        #expect(s == reference(c, ["n1", "l2", "c2"]))
        #expect(!s.groups.isEmpty && !s.kinds.isEmpty)
        #expect(s.total > 0 && s.visited == 3 && s.extraVisited == 0)
    }

    @Test func hidingNationalParksKeepsThemInRingsAndCounts() throws {
        let c = try I.mixed()
        let s = summary(c, ["n1", "plain"], hidden: [.nationalParks])
        #expect(s.groups.contains { $0.group == .nationalParks })
        #expect(s.visited == 2 && s.extraVisited == 0)
        #expect(s.kinds.first { $0.kind == .national } != nil)
        #expect(s == summary(c, ["n1", "plain"]))
    }

    @Test func castleCountsInBothGroupsWhateverIsHidden() throws {
        let c = try I.mixed()
        for (interests, hidden) in [(Set<Interest>(), Set<PlaceGroup>([.historicSites])), ([.castles], [.historicSites]), ([], [])] {
            let s = summary(c, ["c1", "c2"], interests: interests, hidden: hidden)
            let castles = try #require(s.groups.first { $0.group == .castles })
            #expect(castles.visited == 2 && castles.total == 2, "c2 (featured) and the visited non-featured c1; the unvisited non-featured cch is out")
            #expect(s.groups.contains { $0.group == .historicSites })
            #expect(s.visited == 2 && s.extraVisited == 0)
        }
    }

    @Test func summaryIsIdenticalForEveryCombinationOfEnabledGroups() throws {
        let c = try I.mixed()
        let all = ["n1", "nf", "l1", "l2", "c1", "c2", "cch", "m1", "m2", "d1", "cv1", "gone", "plain", "nope"]
        for hidden in [Set<PlaceGroup>(), [.nationalParks], Self.uiDefaultHidden, Self.allBase] {
            for interests in [Set<Interest>(), [.castles], [.mountains, .caves], Set(Interest.allCases)] {
                for scope in [Scope.home, .global] {
                    for home in ["US", "CH"] {
                        for visits in [[], ["c1"], all] {
                            let s = summary(c, visits, interests: interests, hidden: hidden, scope: scope, home: home)
                            let tag = "\(hidden) \(interests) \(scope) \(home)"
                            #expect(s == reference(c, visits, scope: scope, home: home), "\(tag)")
                            let gv = s.groups.reduce(0) { $0 + $1.visited }, gt = s.groups.reduce(0) { $0 + $1.total }
                            #expect(gv >= s.visited && gt >= s.total, "\(tag)")
                            #expect(s.kinds.reduce(0) { $0 + $1.visited } == s.visited, "\(tag)")
                            #expect(s.kinds.reduce(0) { $0 + $1.total } == s.total, "\(tag)")
                            #expect(s.groups.allSatisfy { $0.total > 0 })
                        }
                    }
                }
            }
        }
    }

    @Test func aPlaceReachableOnlyThroughADisabledGroupStillCountsOverall() throws {
        let c = try I.mixed()
        // l1: not featured, only a lighthouse (a visited non-featured place counts on both sides). gone / nope are unknown or retired.
        let s = summary(c, ["l1"], interests: [], hidden: Self.allBase)
        #expect(s.visited == 1 && s.extraVisited == 0)
        #expect(s.total == reference(c, ["l1"]).total)
        #expect(s.total == reference(c, []).total + 1)
        #expect(s.groups.first { $0.group == .lighthouses }?.visited == 1)
    }

    @Test func defaultHiddenBaseSummaryEqualsTheOldSummary() throws {
        let c = try I.mixed()
        let visits = ["n1", "l1"].map(visit)
        #expect(Progress.summary(catalog: c, visits: visits, scope: .global, homeCountry: "US", interests: [.lighthouses])
                == Progress.summary(catalog: c, visits: visits, scope: .global, homeCountry: "US", interests: [.lighthouses],
                                    hiddenBase: []))
    }

    // MARK: Awards and journal

    private func awards(_ vs: [Visit], interests: Set<Interest> = [], hidden: Set<PlaceGroup> = []) throws -> [AwardSeriesResult] {
        Awards.compute(visits: vs, catalog: try I.mixed(), homeCountry: "US", interests: interests, hiddenBase: hidden)
    }

    private var visits: [Visit] { [A.visit("n1", day: 1), A.visit("c2", day: 2), A.visit("plain", day: 3), A.visit("m1", day: 4)] }

    private func firsts(_ r: [AwardSeriesResult]) throws -> AwardSeriesResult { try A.series(r, .firsts) }

    @Test func hiddenBaseGroupsStillEarnFirstMedals() throws {
        for hidden in [Set<PlaceGroup>([.historicSites]), [.stateAndRegionalParks, .historicSites], Self.allBase] {
            let f = try firsts(try awards(visits, hidden: hidden))
            // Earned in date order: national parks (day 1), historic sites (day 2), landmarks (day 3), nature reserves (day 4).
            #expect(f.earned.map(\.id) == ["firsts.nationalParks", "firsts.historicSites", "firsts.landmarks", "firsts.natureReserves"],
                    "\(hidden)")
            #expect(f.next?.id == "firsts.stateAndRegionalParks")
        }
    }

    @Test func awardsAreIdenticalForEveryCombinationOfEnabledGroups() throws {
        let reference = A.snapshot(try awards(visits, interests: Set(Interest.allCases)))
        for hidden in [Set<PlaceGroup>(), [.nationalParks], Self.uiDefaultHidden, Self.allBase] {
            for interests in [Set<Interest>(), [.castles], Set(Interest.allCases)] {
                #expect(A.snapshot(try awards(visits, interests: interests, hidden: hidden)) == reference, "\(hidden) \(interests)")
            }
        }
    }

    @Test func journalIsIdenticalForEveryCombinationOfEnabledGroups() throws {
        func labels(_ interests: Set<Interest>, _ hidden: Set<PlaceGroup>) throws -> [String] {
            ActivityJournal.build(visits: visits, catalog: try I.mixed(), homeCountry: "US", interests: interests,
                                  hiddenBase: hidden).map { e -> String in
                switch e.kind {
                case .visited(let id): return "visited:\(id)"
                case .newCountry(let c): return "country:\(c)"
                case .award(let id): return "award:\(id)"
                case .checkedIn(let id): return "checkin:\(id)"
                case .tip(let id): return "tip:\(id)"
                }
            }
        }
        let reference = try labels(Set(Interest.allCases), [])
        #expect(reference.contains("award:firsts.historicSites") && reference.contains("award:firsts.nationalParks"))
        // Castles: the featured c2 is the only castle that counts (c1 / cch are non-featured and unvisited), so its medal is the completion one.
        #expect(reference.contains("award:interest.mountains.1") && reference.contains("award:interest.castles.all"))
        for hidden in [Set<PlaceGroup>(), [.historicSites, .nationalParks], Self.allBase] {
            for interests in [Set<Interest>(), [.castles], Set(Interest.allCases)] {
                #expect(try labels(interests, hidden) == reference, "\(hidden) \(interests)")
            }
        }
    }

    // MARK: Real catalog

    @Test func defaultUISelectionDoesNotChangeTheRealCatalogRings() throws {
        let c = try CatalogDataTests.load()
        let s = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", interests: [],
                                 hiddenBase: Self.uiDefaultHidden)
        // The browsing-only Cities layer is not part of the rings unless it is passed explicitly, so compare with the award interests.
        let all = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", interests: Set(Interest.awardInterests))
        #expect(s == all)
        #expect(s.total >= 5_000, "everything shown: \(s.total)")
        #expect(s.groups.prefix(5).map(\.group) == PlaceGroup.baseGroups)
        #expect(s.groups.reduce(0) { $0 + $1.total } >= s.total)
        #expect(s.kinds.reduce(0) { $0 + $1.total } == s.total)
    }

}
