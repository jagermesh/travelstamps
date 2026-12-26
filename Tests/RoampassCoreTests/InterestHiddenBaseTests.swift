import Testing
import Foundation
@testable import RoampassCore

/// One rule for every category (support/categories-design.md, owner decisions 2026-12-23): a category that is not in `enabled` is hidden,
/// whether it was once a "base group" (derived from kind) or an interest. Rings, badges and the journal ignore `enabled`.
/// (This file used to pin the old `hiddenBase` parameter; its cases are now "a category not in enabled".)
struct InterestHiddenBaseTests {
    typealias I = InterestFixture
    typealias A = AwardFixture

    static let allBase = Set(Category.kindDerived)

    private func place(_ c: Catalog, _ id: String) throws -> Place { try #require(c.place(id: id)) }

    private func ids(_ c: Catalog, _ g: Category, scope: Scope = .global, home: String = "US", featuredOnly: Bool = true,
                     enabled: Set<Category> = []) -> [String] {
        I.ids(c.places(in: scope, homeCountry: home, group: g, query: "", featuredOnly: featuredOnly, enabled: enabled))
    }

    // MARK: isShown

    @Test func aPlaceIsShownExactlyWhenOneOfItsCategoriesIsEnabled() throws {
        let c = try I.mixed()
        let l2 = try place(c, "l2"), l1 = try place(c, "l1"), c1 = try place(c, "c1"), n1 = try place(c, "n1"), nf = try place(c, "nf")
        // n1: national park, no interest.
        #expect(n1.isShown(in: [.nationalParks]))
        #expect(!n1.isShown(in: [.landmarks, .historicSites]))
        #expect(!n1.isShown(in: []))
        // l2: a featured lighthouse (landmarks + lighthouses).
        #expect(l2.isShown(in: [.landmarks]))
        #expect(l2.isShown(in: [.lighthouses]))
        #expect(!l2.isShown(in: [.castles, .nationalParks]))
        // c1: a castle (historicSites + castles).
        #expect(c1.isShown(in: [.castles]))
        #expect(c1.isShown(in: [.historicSites]))
        #expect(!c1.isShown(in: [.landmarks]))
        #expect(!c1.isShown(in: []))
        // The featured flag plays no part: the unrated l1 and nf are shown like their rated twins.
        #expect(l1.isShown(in: [.lighthouses]))
        #expect(nf.isShown(in: [.nationalParks]))
        #expect(!nf.isShown(in: Set(CategorySets.stored)), "none of its categories is enabled")
    }

    @Test func orderedKeepsTheEnabledCategoriesInCanonicalOrder() {
        #expect(Category.ordered([]).isEmpty)
        #expect(Category.ordered([.landmarks, .nationalParks]) == [.nationalParks, .landmarks])
        #expect(Category.ordered([.caves, .castles, .nationalParks, .landmarks]) == [.nationalParks, .landmarks, .castles, .caves])
        #expect(Category.ordered(Set(Category.kindDerived)) == Category.kindDerived)
        #expect(Category.ordered([.caves]) == [.caves])
    }

    // MARK: Queries

    @Test func aCategoryThatIsNotEnabledListsNothing() throws {
        let c = try I.mixed()
        #expect(ids(c, .nationalParks, enabled: [.nationalParks]) == ["n1"])
        #expect(ids(c, .nationalParks, enabled: [.landmarks]).isEmpty)
        #expect(ids(c, .landmarks, enabled: [.nationalParks]).isEmpty)
        #expect(ids(c, .historicSites, enabled: [.landmarks]).isEmpty)
        #expect(ids(c, .historicSites, enabled: [.historicSites]) == ["c2"])
        // Not featured-only: every member of an enabled category, none of a disabled one.
        #expect(Set(ids(c, .nationalParks, featuredOnly: false, enabled: [.nationalParks])) == ["n1", "nf"])
        #expect(ids(c, .nationalParks, featuredOnly: false, enabled: [.landmarks]).isEmpty)
        // Plain search without featuredOnly still sees everything, whatever is enabled.
        let found = c.places(in: .global, homeCountry: "US", kind: nil, query: "Name n1", featuredOnly: false, enabled: [])
        #expect(I.ids(found) == ["n1"])
    }

    @Test func kindVariantUsesTheEnabledCategories() throws {
        let c = try I.mixed()
        func kind(_ k: PlaceKind, _ enabled: Set<Category>) -> Set<String> {
            Set(I.ids(c.places(in: .global, homeCountry: "US", kind: k, query: "", featuredOnly: true, enabled: enabled)))
        }
        #expect(kind(.national, [.nationalParks]) == ["n1"])
        #expect(kind(.national, [.landmarks]).isEmpty)
        #expect(kind(.landmark, [.historicSites]) == ["c2"])
        #expect(kind(.landmark, [.landmarks]) == ["l2", "plain"], "featured landmarks (a lighthouse subtype is a landmark)")
        #expect(kind(.landmark, [.landmarks, .historicSites]) == ["l2", "c2", "plain"])
        #expect(kind(.landmark, [.castles]) == ["c2"], "c1 and cch are castles but not featured")
        #expect(kind(.landmark, []).isEmpty)
    }

    @Test func anEnabledCategoryShowsItsMembersWhateverElseIsOff() throws {
        let c = try I.mixed()
        #expect(ids(c, .castles, featuredOnly: false, enabled: [.castles]) == ["c1", "c2", "cch"])
        #expect(ids(c, .historicSites, featuredOnly: false, enabled: [.castles]).isEmpty, "historicSites itself is off")
        #expect(ids(c, .castles, scope: .home, home: "CH", featuredOnly: false, enabled: [.castles]) == ["cch"])
        // With castles off, the castle disappears from the castles list even though historicSites is on.
        #expect(ids(c, .castles, featuredOnly: false, enabled: [.historicSites]).isEmpty)
        #expect(ids(c, .historicSites, featuredOnly: false, enabled: [.historicSites]) == ["c1", "c2", "cch"])
    }

    @Test func shownGroupsCoverTheShownPlacesForEveryEnabledSet() throws {
        let c = try I.mixed()
        for enabled in [Set<Category>(), [.nationalParks], [.landmarks, .historicSites], [.castles], [.nationalParks, .castles, .caves], Set(CategorySets.stored).union(Self.allBase)] {
            let split = Category.ordered(enabled).flatMap { ids(c, $0, enabled: enabled) }
            let shown = c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: enabled)
            #expect(Set(split) == Set(I.ids(shown)), "enabled \(enabled)")
            #expect(split.count >= shown.count)
            if enabled.isSubset(of: Self.allBase) { #expect(split.count == shown.count, "no overlap between kind-derived categories") }
        }
    }

    @Test func chipCountEqualsTheChipListAndKindCountTheFeaturedQuery() throws {
        let c = try I.mixed()
        for enabled in [Set<Category>(), [.nationalParks, .landmarks], Self.allBase, [.lighthouses, .castles], Self.allBase.union([.lighthouses, .castles])] {
            for scope in [Scope.home, .global] {
                for g in Category.allCases {
                    #expect(c.chipCount(in: scope, homeCountry: "US", group: g, enabled: enabled)
                            == ids(c, g, scope: scope, featuredOnly: false, enabled: enabled).count, "\(g) \(enabled)")
                }
                for k in PlaceKind.allCases {
                    let q = c.places(in: scope, homeCountry: "US", kind: k, query: "", featuredOnly: true, enabled: enabled)
                    #expect(c.featuredCount(in: scope, homeCountry: "US", kind: k, enabled: enabled) == q.count)
                }
            }
        }
    }

    // MARK: Progress (independent of `enabled`)

    private func visit(_ id: String) -> Visit { A.visit(id, day: 1) }

    private func summary(_ c: Catalog, _ ids: [String], enabled: Set<Category> = [], scope: Scope = .global, home: String = "US") -> ProgressSummary {
        Progress.summary(catalog: c, visits: ids.map(visit), scope: scope, homeCountry: home, enabled: enabled)
    }

    private func reference(_ c: Catalog, _ ids: [String], scope: Scope = .global, home: String = "US") -> ProgressSummary {
        summary(c, ids, enabled: Set(CategorySets.stored).union(Self.allBase), scope: scope, home: home)
    }

    @Test func noCategoryEnabledStillGivesFullRingsAndTotals() throws {
        let c = try I.mixed()
        let s = summary(c, ["n1", "l2", "c2"], enabled: [])
        #expect(s == reference(c, ["n1", "l2", "c2"]))
        #expect(!s.groups.isEmpty && !s.kinds.isEmpty)
        #expect(s.total > 0 && s.visited == 3 && s.extraVisited == 0)
    }

    @Test func switchingNationalParksOffKeepsThemInRingsAndCounts() throws {
        let c = try I.mixed()
        let s = summary(c, ["n1", "plain"], enabled: [.landmarks])
        #expect(s.groups.contains { $0.group == .nationalParks })
        #expect(s.visited == 2 && s.extraVisited == 0)
        #expect(s.kinds.first { $0.kind == .national } != nil)
        #expect(s == summary(c, ["n1", "plain"], enabled: Self.allBase))
    }

    @Test func castleCountsInBothGroupsWhateverIsEnabled() throws {
        let c = try I.mixed()
        for enabled in [Set<Category>(), [.castles], [.historicSites], [.castles, .historicSites]] {
            let s = summary(c, ["c1", "c2"], enabled: enabled)
            let castles = try #require(s.groups.first { $0.group == .castles })
            #expect(castles.visited == 2 && castles.total == 2, "c2 (featured) and the visited non-featured c1; the unvisited non-featured cch is out")
            #expect(s.groups.contains { $0.group == .historicSites })
            #expect(s.visited == 2 && s.extraVisited == 0)
        }
    }

    @Test func summaryIsIdenticalForEveryCombinationOfEnabledCategories() throws {
        let c = try I.mixed()
        let all = ["n1", "nf", "l1", "l2", "c1", "c2", "cch", "m1", "m2", "d1", "cv1", "gone", "plain", "nope"]
        for enabled in [Set<Category>(), [.nationalParks], [.landmarks, .historicSites], [.castles], [.mountains, .caves], Self.allBase, Set(CategorySets.stored)] {
            for scope in [Scope.home, .global] {
                for home in ["US", "CH"] {
                    for visits in [[], ["c1"], all] {
                        let s = summary(c, visits, enabled: enabled, scope: scope, home: home)
                        let tag = "\(enabled) \(scope) \(home)"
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

    @Test func aPlaceReachableOnlyThroughADisabledCategoryStillCountsOverall() throws {
        let c = try I.mixed()
        // l1: not featured, only a lighthouse (a visited non-featured place counts on both sides).
        let s = summary(c, ["l1"], enabled: [])
        #expect(s.visited == 1 && s.extraVisited == 0)
        #expect(s.total == reference(c, ["l1"]).total)
        #expect(s.total == reference(c, []).total + 1)
        #expect(s.groups.first { $0.group == .lighthouses }?.visited == 1)
    }

    // MARK: Awards and journal (no `enabled` input at all)

    private var visits: [Visit] { [A.visit("n1", day: 1), A.visit("c2", day: 2), A.visit("plain", day: 3), A.visit("m1", day: 4)] }

    @Test func firstMedalsAreEarnedForEveryKindCategory() throws {
        let f = try A.series(Awards.compute(visits: visits, catalog: try I.mixed(), homeCountry: "US"), .firsts)
        // Earned in date order: national parks (day 1), historic sites (day 2), landmarks (day 3), nature reserves (day 4).
        #expect(f.earned.map(\.id) == ["firsts.nationalParks", "firsts.historicSites", "firsts.landmarks", "firsts.natureReserves"])
        #expect(f.next?.id == "firsts.stateAndRegionalParks")
    }

    @Test func journalCarriesTheMedalsOfTheVisits() throws {
        let labels = ActivityJournal.build(visits: visits, catalog: try I.mixed(), homeCountry: "US").map { e -> String in
            switch e.kind {
            case .visited(let id): return "visited:\(id)"
            case .newCountry(let c): return "country:\(c)"
            case .award(let id): return "award:\(id)"
            case .checkedIn(let id): return "checkin:\(id)"
            case .tip(let id): return "tip:\(id)"
            }
        }
        #expect(labels.contains("award:firsts.historicSites") && labels.contains("award:firsts.nationalParks"))
        // Castles: the featured c2 is the only castle that counts (c1 / cch are non-featured and unvisited), so its medal is the completion one.
        #expect(labels.contains("award:interest.mountains.1") && labels.contains("award:interest.castles.all"))
    }

    // MARK: Real catalog

    @Test func switchingCategoriesOffDoesNotChangeTheRealCatalogRings() throws {
        let c = try CatalogDataTests.load()
        let s = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: [.nationalParks, .landmarks])
        // The browsing-only Cities layer is not part of the rings unless it is enabled, so compare with every award category.
        let all = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Set(Category.awarded))
        #expect(s == all)
        #expect(s.total >= 5_000, "everything shown: \(s.total)")
        #expect(s.groups.prefix(5).map(\.group) == Category.kindDerived)
        #expect(s.groups.reduce(0) { $0 + $1.total } >= s.total)
        #expect(s.kinds.reduce(0) { $0 + $1.total } == s.total)
    }
}
