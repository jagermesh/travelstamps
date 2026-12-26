import Testing
import Foundation
@testable import RoampassCore

struct ProgressTests {
    typealias F = TestFixtures

    func visit(_ place: String, created: Double = 1) -> Visit {
        Visit(id: UUID(), placeID: place, visitedAt: nil, note: "", inscription: "", stampSeed: 0,
              createdAt: Date(timeIntervalSince1970: created), updatedAt: Date(timeIntervalSince1970: created))
    }

    @Test func homeScopeCountsPerKindAndOverall() throws {
        let c = try F.standard()
        let s = Progress.summary(catalog: c, visits: [visit("wd:1"), visit("wd:3")], scope: .home, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 2)
        #expect(s.total == 4)
        #expect(s.kinds.map(\.kind) == [.national, .regional, .protected])
        #expect(s.kinds.map(\.visited) == [1, 1, 0])
        #expect(s.kinds.map(\.total) == [2, 1, 1])
    }

    @Test func globalScopeCountsAllNonRetired() throws {
        let c = try F.standard()
        let s = Progress.summary(catalog: c, visits: [visit("wd:6")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.total == 7)
        #expect(s.visited == 1)
    }

    @Test func visitsOutsideScopeAreNotCounted() throws {
        let c = try F.standard()
        let s = Progress.summary(catalog: c, visits: [visit("wd:7")], scope: .home, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 0)
    }

    @Test func retiredAndUnknownPlacesAreExcludedFromVisitedAndTotal() throws {
        let c = try F.standard()
        let s = Progress.summary(catalog: c, visits: [visit("wd:5"), visit("wd:nope")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 0)
        #expect(s.total == 7)
    }

    @Test func duplicateVisitsCountPlaceOnce() throws {
        let c = try F.standard()
        let s = Progress.summary(catalog: c, visits: [visit("wd:1", created: 1), visit("wd:1", created: 2)],
                                 scope: .home, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 1)
        #expect(s.kinds.first?.visited == 1)
    }

    @Test func emptyCatalogGivesZeroSummary() throws {
        let c = try F.catalog(places: [], profiles: [])
        let s = Progress.summary(catalog: c, visits: [visit("wd:1")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 0 && s.total == 0 && s.kinds.isEmpty)
    }

    @Test func noVisitsKeepsTotals() throws {
        let c = try F.standard()
        let s = Progress.summary(catalog: c, visits: [], scope: .home, homeCountry: "CH", enabled: Enabled.of())
        #expect(s.visited == 0)
        #expect(s.total == 2)
        #expect(s.kinds.map(\.kind) == [.landmark])
    }

    @Test func kindsKeepFixedOrderRegardlessOfInsertionOrder() throws {
        let c = try F.catalog(places: [
            F.place("l", "L", ["US"], "landmark"), F.place("p", "P", ["US"], "protected"),
            F.place("r", "R", ["US"], "regional"), F.place("n", "N", ["US"], "national"),
        ])
        let s = Progress.summary(catalog: c, visits: [visit("l")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.kinds.map(\.kind) == [.national, .regional, .protected, .landmark])
        #expect(s.kinds.map(\.visited) == [0, 0, 0, 1])
    }
}
