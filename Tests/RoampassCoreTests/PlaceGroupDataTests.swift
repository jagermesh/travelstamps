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
        let all = Set(CategorySets.stored)
        // No interests: the five base groups partition the base-featured set.
        var perGroup: [Category: Int] = [:]
        // Cities and capitals (landmark kind) have no base group, so they are outside the partition.
        func hasBase(_ p: Place) -> Bool { !(p.kind == .landmark && NoBaseGroupSubtypeTests.noBaseSubtypes.contains(p.subtype)) }
        for p in live where hasBase(p) { perGroup[p.kindCategory!, default: 0] += 1 }   // D3: the chip count is every member, featured or not
        #expect(live.allSatisfy { $0.primaryCategory(enabled: Enabled.of([])) == $0.kindCategory })
        #expect(live.filter(hasBase).allSatisfy { $0.kindCategory.map(Category.kindDerived.contains) == true })
        #expect(live.filter { !hasBase($0) }.allSatisfy { $0.kindCategory == nil })
        let totalFeatured = live.filter { hasBase($0) }.count   // every member since D3
        let viaCounts = Category.kindDerived.map { c.chipCount(in: .global, homeCountry: "US", group: $0, enabled: Enabled.of()) }
        #expect(viaCounts.reduce(0, +) == totalFeatured)
        for (g, n) in zip(Category.kindDerived, viaCounts) {
            #expect(n >= 50, "\(g): \(n) featured")
            #expect(n == perGroup[g, default: 0], "\(g) chipCount vs the kind category")
        }
        let split = Category.kindDerived.reduce(0) { $0 + c.places(in: .global, homeCountry: "US", group: $1, query: "", enabled: Enabled.of()).count }
        #expect(split == live.filter(hasBase).count)
        // All interests enabled: every place still maps to at least one of the thirteen groups; interests only add memberships.
        let groups = Category.ordered(Enabled.of(all))
        let splitAll = groups.reduce(0) { $0 + c.places(in: .global, homeCountry: "US", group: $1, query: "", enabled: Enabled.of(all)).count }
        #expect(splitAll >= live.count)
        let shown = live.filter { $0.isShown(in: Enabled.of(all)) }.count
        let shownViaCounts = groups.reduce(0) { $0 + c.chipCount(in: .global, homeCountry: "US", group: $1, enabled: Enabled.of(all)) }
        #expect(shownViaCounts >= shown)
        for p in live where p.interests.isEmpty { #expect(p.primaryCategory(enabled: Enabled.of(all)) == p.kindCategory) }
    }

    @Test func realSummaryGroupsCoverTheOverallTotals() throws {
        let c = try CatalogDataTests.load()
        let order = Category.ordered(Enabled.of(Set(CategorySets.stored)))
        for (scope, home) in [(Scope.global, "US"), (.home, "US"), (.home, "FR"), (.home, "JP")] {
            let s = Progress.summary(catalog: c, visits: [], scope: scope, homeCountry: home, enabled: Enabled.of())
            // Rings cover every group, and a place with interests is in several: the sum is at least the total.
            #expect(s.groups.reduce(0) { $0 + $1.total } >= s.total, "\(scope) \(home)")
            #expect(s.groups.map(\.group) == order.filter { g in s.groups.contains { $0.group == g } })
            #expect(s.kinds.reduce(0) { $0 + $1.total } == s.total, "\(scope) \(home)")
        }
        let global = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(global.groups.prefix(5).map(\.group) == Category.kindDerived)
    }
}
