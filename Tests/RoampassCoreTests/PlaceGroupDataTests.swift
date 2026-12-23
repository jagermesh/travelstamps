import Testing
import Foundation
@testable import RoampassCore

/// The six place groups on the real bundled catalog.
struct PlaceGroupDataTests {
    // Measured on the catalog of 2026-12-14 (featured places Worldwide): nationalParks 2517,
    // stateAndRegionalParks 988, natureReserves 716, historicSites 256, landmarks 199.
    // The lower bound of 50 is far below those numbers: it only guards against an empty or collapsed group.
    @Test func everyPlaceHasExactlyOneGroupAndGroupsPartitionTheFeaturedSet() throws {
        let c = try CatalogDataTests.load()
        // Country-only places (Russian, Saudi holy sites) are not listed in Global, so they are outside these Global comparisons.
        // Unvisited series umbrellas are hidden from every list and count too (owner decision 2026-12-20), so they are outside as well.
        let live = c.places.filter { !$0.retired && !$0.isCountryOnly && !$0.umbrella }
        let all = Set(Interest.allCases)
        // No interests: the five base groups partition the base-featured set.
        var perGroup: [PlaceGroup: Int] = [:]
        // Cities and capitals (landmark kind) have no base group, so they are outside the partition.
        func hasBase(_ p: Place) -> Bool { !(p.kind == .landmark && NoBaseGroupSubtypeTests.noBaseSubtypes.contains(p.subtype)) }
        for p in live where hasBase(p) { perGroup[p.group, default: 0] += p.isFeatured ? 1 : 0 }
        #expect(live.allSatisfy { $0.group(enabled: []) == $0.group && PlaceGroup.baseGroups.contains($0.group) })
        let totalFeatured = live.filter { $0.isFeatured && hasBase($0) }.count
        let viaCounts = PlaceGroup.baseGroups.map { c.featuredCount(in: .global, homeCountry: "US", group: $0) }
        #expect(viaCounts.reduce(0, +) == totalFeatured)
        for (g, n) in zip(PlaceGroup.baseGroups, viaCounts) {
            #expect(n >= 50, "\(g): \(n) featured")
            #expect(n == perGroup[g, default: 0], "\(g) featuredCount vs Place.group")
        }
        let split = PlaceGroup.baseGroups.reduce(0) { $0 + c.places(in: .global, homeCountry: "US", group: $1, query: "").count }
        #expect(split == live.filter(hasBase).count)
        // All interests enabled: every place still maps to at least one of the thirteen groups; interests only add memberships.
        let groups = PlaceGroup.groups(enabling: all)
        let splitAll = groups.reduce(0) { $0 + c.places(in: .global, homeCountry: "US", group: $1, query: "", interests: all).count }
        #expect(splitAll >= live.count)
        let shown = live.filter { $0.isShown(enabled: all) }.count
        let shownViaCounts = groups.reduce(0) { $0 + c.featuredCount(in: .global, homeCountry: "US", group: $1, interests: all) }
        #expect(shownViaCounts >= shown)
        for p in live where p.interests.isEmpty { #expect(p.group(enabled: all) == p.group) }
    }

    @Test func realSummaryGroupsCoverTheOverallTotals() throws {
        let c = try CatalogDataTests.load()
        let order = PlaceGroup.groups(enabling: Set(Interest.allCases))
        for (scope, home) in [(Scope.global, "US"), (.home, "US"), (.home, "FR"), (.home, "JP")] {
            let s = Progress.summary(catalog: c, visits: [], scope: scope, homeCountry: home)
            // Rings cover every group, and a place with interests is in several: the sum is at least the total.
            #expect(s.groups.reduce(0) { $0 + $1.total } >= s.total, "\(scope) \(home)")
            #expect(s.groups.map(\.group) == order.filter { g in s.groups.contains { $0.group == g } })
            #expect(s.kinds.reduce(0) { $0 + $1.total } == s.total, "\(scope) \(home)")
        }
        let global = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US")
        #expect(global.groups.prefix(5).map(\.group) == PlaceGroup.baseGroups)
    }
}
