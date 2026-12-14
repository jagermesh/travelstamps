import Testing
import Foundation
@testable import TrailstampCore

/// Differential and timing tests for the catalog query API on the real bundled catalog (~12,800 places).
/// Behavior must match a straightforward reference; speed must fit a phone-friendly budget.
@Suite(.serialized)
struct CatalogPerformanceTests {
    // MARK: Helpers

    static func load() throws -> Catalog { try CatalogDataTests.load() }

    static func fold(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// Reference: filter, then sort by folded name, then id.
    static func referencePlaces(_ catalog: Catalog, scope: Scope, home: String, kind: PlaceKind?, query: String,
                                featuredOnly: Bool = false) -> [Place] {
        let needle = fold(query.trimmingCharacters(in: .whitespacesAndNewlines))
        let rows: [(Place, String)] = catalog.places.compactMap { p in
            if p.retired || (featuredOnly && !p.isFeatured) { return nil }
            if scope == .home && !p.countryCodes.contains(home) { return nil }
            if let kind, p.kind != kind { return nil }
            let key = fold(p.name)
            if !needle.isEmpty {
                let nameHit = key.range(of: needle) != nil
                let regionHit = p.allRegions.contains { fold($0).range(of: needle) != nil }
                if !nameHit && !regionHit { return nil }
            }
            return (p, key)
        }
        return rows.sorted { a, b in a.1 != b.1 ? a.1 < b.1 : a.0.id < b.0.id }.map(\.0)
    }

    /// Reference for `popular`: popularity desc, then folded name, then id.
    static func referencePopular(_ catalog: Catalog, scope: Scope, home: String, kind: PlaceKind?,
                                 limit: Int, excluding: Set<String>) -> [Place] {
        let rows: [(Place, String)] = catalog.places.compactMap { p in
            if p.retired || !p.isFeatured || excluding.contains(p.id) { return nil }
            if scope == .home && !p.countryCodes.contains(home) { return nil }
            if let kind, p.kind != kind { return nil }
            return (p, fold(p.name))
        }
        let sorted = rows.sorted { a, b in
            if a.0.popularity != b.0.popularity { return a.0.popularity > b.0.popularity }
            return a.1 != b.1 ? a.1 < b.1 : a.0.id < b.0.id
        }
        return Array(sorted.prefix(max(limit, 0))).map(\.0)
    }

    static func referenceGroups(_ catalog: Catalog, scope: Scope, home: String, featuredOnly: Bool = false) -> [PlaceKind] {
        let present = Set(referencePlaces(catalog, scope: scope, home: home, kind: nil, query: "", featuredOnly: featuredOnly).map(\.kind))
        return PlaceKind.allCases.filter { present.contains($0) }
    }

    static func referenceSummary(_ catalog: Catalog, visits: [Visit], scope: Scope, home: String) -> ProgressSummary {
        let all = referencePlaces(catalog, scope: scope, home: home, kind: nil, query: "")
        let inScope = all.filter(\.isFeatured)
        let visited = Set(visits.map(\.placeID))
        var kinds: [KindProgress] = []
        for kind in PlaceKind.allCases {
            let ofKind = inScope.filter { $0.kind == kind }
            if ofKind.isEmpty { continue }
            kinds.append(KindProgress(kind: kind, visited: ofKind.filter { visited.contains($0.id) }.count, total: ofKind.count))
        }
        let extra = all.filter { !$0.isFeatured && visited.contains($0.id) }.count
        return ProgressSummary(visited: kinds.reduce(0) { $0 + $1.visited },
                               total: kinds.reduce(0) { $0 + $1.total }, kinds: kinds, extraVisited: extra)
    }

    /// Deterministic SplitMix64.
    struct SeededGenerator: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    static func randomVisits(_ catalog: Catalog, count: Int, seed: UInt64) -> [Visit] {
        var rng = SeededGenerator(state: seed)
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        return (0..<count).map { i in
            let placeID = i % 25 == 24 ? "wd:Qunknown\(i)" : catalog.places.randomElement(using: &rng)!.id
            return Visit(id: UUID(), placeID: placeID, visitedAt: nil, note: "", inscription: "",
                         stampSeed: i, createdAt: now, updatedAt: now)
        }
    }

    static let homes = ["US", "CA", "AU", "FR", "JP"]
    static let queries = ["", " ", "park", "National", "yosemite", "zürich", "zurich", "ä", "x", "the", "Mount",
                          "maine", "alberta", "bavaria", "île", "ile de france", "catalonia",
                          "montana", "idaho", "north carolina", "mpumalanga", "nova scotia"]
    static let kinds: [PlaceKind?] = [nil] + PlaceKind.allCases.map { Optional($0) }

    static func averageMilliseconds(iterations: Int, _ body: (Int) -> Void) -> Double {
        let clock = ContinuousClock()
        let d = clock.measure { for i in 0..<iterations { body(i) } }
        let c = d.components
        return (Double(c.seconds) * 1000 + Double(c.attoseconds) / 1e15) / Double(iterations)
    }

    // MARK: Equivalence

    @Test func placesMatchReferenceForHomeScopeAcrossKindsAndQueries() throws {
        let catalog = try Self.load()
        for home in Self.homes {
            for kind in Self.kinds {
                for q in Self.queries {
                    let got = catalog.places(in: .home, homeCountry: home, kind: kind, query: q).map(\.id)
                    let want = Self.referencePlaces(catalog, scope: .home, home: home, kind: kind, query: q).map(\.id)
                    #expect(got == want, "home=\(home) kind=\(String(describing: kind)) q='\(q)'")
                }
            }
        }
    }

    @Test func placesMatchReferenceForGlobalScopeAcrossKindsAndQueries() throws {
        let catalog = try Self.load()
        for kind in Self.kinds {
            for q in Self.queries {
                let got = catalog.places(in: .global, homeCountry: "US", kind: kind, query: q).map(\.id)
                let want = Self.referencePlaces(catalog, scope: .global, home: "US", kind: kind, query: q).map(\.id)
                #expect(got == want, "global kind=\(String(describing: kind)) q='\(q)'")
            }
        }
    }

    @Test func featuredOnlyPlacesMatchReferenceForHomeScope() throws {
        let catalog = try Self.load()
        for home in Self.homes {
            for kind in Self.kinds {
                for q in Self.queries {
                    let got = catalog.places(in: .home, homeCountry: home, kind: kind, query: q, featuredOnly: true).map(\.id)
                    let want = Self.referencePlaces(catalog, scope: .home, home: home, kind: kind, query: q, featuredOnly: true).map(\.id)
                    #expect(got == want, "featured home=\(home) kind=\(String(describing: kind)) q='\(q)'")
                }
            }
        }
    }

    @Test func featuredOnlyPlacesMatchReferenceForGlobalScope() throws {
        let catalog = try Self.load()
        for kind in Self.kinds {
            for q in Self.queries {
                let got = catalog.places(in: .global, homeCountry: "US", kind: kind, query: q, featuredOnly: true).map(\.id)
                let want = Self.referencePlaces(catalog, scope: .global, home: "US", kind: kind, query: q, featuredOnly: true).map(\.id)
                #expect(got == want, "featured global kind=\(String(describing: kind)) q='\(q)'")
            }
        }
    }

    @Test func featuredOnlyGroupsMatchReference() throws {
        let catalog = try Self.load()
        for home in Self.homes {
            #expect(catalog.groups(in: .home, homeCountry: home, featuredOnly: true)
                    == Self.referenceGroups(catalog, scope: .home, home: home, featuredOnly: true), "home=\(home)")
        }
        #expect(catalog.groups(in: .global, homeCountry: "US", featuredOnly: true)
                == Self.referenceGroups(catalog, scope: .global, home: "US", featuredOnly: true))
    }

    @Test func featuredOnlyIsAStrictSubsetOfAllPlacesInTheRealCatalog() throws {
        // Guards the featured differential tests against being vacuous.
        let catalog = try Self.load()
        let all = catalog.places(in: .global, homeCountry: "US", kind: nil, query: "")
        let featured = catalog.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true)
        #expect(!featured.isEmpty)
        #expect(featured.count < all.count)
        #expect(featured.allSatisfy { $0.isFeatured })
    }

    @Test func popularMatchesReferenceAcrossScopesKindsAndLimits() throws {
        let catalog = try Self.load()
        let excluded = Set(catalog.places.filter { !$0.retired }.prefix(20).map(\.id))
            .union(catalog.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: []).map(\.id))
        var configs: [(Scope, String)] = [(.global, "US")]
        for home in ["US", "CA", "FR"] { configs.append((.home, home)) }
        for (scope, home) in configs {
            for kind in Self.kinds {
                for limit in [10, 300] {
                    for ex in [Set<String>(), excluded] {
                        let got = catalog.popular(in: scope, homeCountry: home, kind: kind, limit: limit, excluding: ex).map(\.id)
                        let want = Self.referencePopular(catalog, scope: scope, home: home, kind: kind, limit: limit, excluding: ex).map(\.id)
                        #expect(got == want, "scope=\(scope) home=\(home) kind=\(String(describing: kind)) limit=\(limit) ex=\(ex.count)")
                    }
                }
            }
        }
    }

    @Test func referencePopularIsNotVacuous() throws {
        let catalog = try Self.load()
        let r = Self.referencePopular(catalog, scope: .global, home: "US", kind: nil, limit: 300, excluding: [])
        #expect(r.count == 300)
        #expect(r.first!.popularity > r.last!.popularity)
    }

    @Test func referenceQueriesAreNotAllEmpty() throws {
        // Guards against a vacuous differential test.
        let catalog = try Self.load()
        let nonEmpty = Self.queries.filter {
            !Self.referencePlaces(catalog, scope: .global, home: "US", kind: nil, query: $0).isEmpty
        }
        #expect(nonEmpty.count >= 6)
        #expect(Self.referencePlaces(catalog, scope: .global, home: "US", kind: nil, query: "").count > 5000)
    }

    @Test func groupsMatchReferenceForEveryScopeAndHome() throws {
        let catalog = try Self.load()
        for home in Self.homes {
            #expect(catalog.groups(in: .home, homeCountry: home) == Self.referenceGroups(catalog, scope: .home, home: home), "home=\(home)")
        }
        #expect(catalog.groups(in: .global, homeCountry: "US") == Self.referenceGroups(catalog, scope: .global, home: "US"))
    }

    @Test func progressSummaryMatchesReferenceWithNoVisits() throws {
        let catalog = try Self.load()
        for home in Self.homes {
            #expect(Progress.summary(catalog: catalog, visits: [], scope: .home, homeCountry: home)
                    == Self.referenceSummary(catalog, visits: [], scope: .home, home: home), "home=\(home)")
        }
        #expect(Progress.summary(catalog: catalog, visits: [], scope: .global, homeCountry: "US")
                == Self.referenceSummary(catalog, visits: [], scope: .global, home: "US"))
    }

    @Test func progressSummaryMatchesReferenceWithRandomVisits() throws {
        let catalog = try Self.load()
        let visits = Self.randomVisits(catalog, count: 200, seed: 42)
        for home in Self.homes {
            #expect(Progress.summary(catalog: catalog, visits: visits, scope: .home, homeCountry: home)
                    == Self.referenceSummary(catalog, visits: visits, scope: .home, home: home), "home=\(home)")
        }
        let global = Progress.summary(catalog: catalog, visits: visits, scope: .global, homeCountry: "US")
        #expect(global == Self.referenceSummary(catalog, visits: visits, scope: .global, home: "US"))
        #expect(global.visited > 0)
    }

    // MARK: Identity

    @Test func repeatedPlacesCallsReturnIdenticalArrays() throws {
        let catalog = try Self.load()
        for q in ["", "national", "ä"] {
            let first = catalog.places(in: .global, homeCountry: "US", kind: nil, query: q)
            let second = catalog.places(in: .global, homeCountry: "US", kind: nil, query: q)
            let third = catalog.places(in: .home, homeCountry: "US", kind: .national, query: q)
            let fourth = catalog.places(in: .home, homeCountry: "US", kind: .national, query: q)
            #expect(first == second)
            #expect(third == fourth)
            #expect(first.map(\.id) == second.map(\.id))
        }
    }

    // MARK: Performance budgets (debug configuration)

    @Test func typingNationalParkGloballyAveragesUnderBudgetPerCall() throws {
        let catalog = try Self.load()
        let full = Array("national park")
        let prefixes = (0..<100).map { i in String(full.prefix(1 + i % full.count)) }
        let avg = Self.averageMilliseconds(iterations: 100) { i in
            _ = catalog.places(in: .global, homeCountry: "US", kind: nil, query: prefixes[i])
        }
        #expect(avg < 4, "average \(avg) ms per call")
    }

    @Test func homeScopePlacesAveragesUnderBudgetPerCall() throws {
        let catalog = try Self.load()
        let avg = Self.averageMilliseconds(iterations: 50) { i in
            _ = catalog.places(in: .home, homeCountry: Self.homes[i % Self.homes.count], kind: nil, query: "")
        }
        #expect(avg < 4, "average \(avg) ms per call")
    }

    @Test func progressSummaryWith200VisitsAveragesUnderBudget() throws {
        let catalog = try Self.load()
        let visits = Self.randomVisits(catalog, count: 200, seed: 7)
        let avg = Self.averageMilliseconds(iterations: 20) { i in
            _ = Progress.summary(catalog: catalog, visits: visits, scope: i % 2 == 0 ? .global : .home, homeCountry: "US")
        }
        #expect(avg < 8, "average \(avg) ms per call")
    }

    @Test func firstCallIncludingIndexBuildStaysUnderBudget() throws {
        let catalog = try Self.load()
        let clock = ContinuousClock()
        let d = clock.measure { _ = catalog.places(in: .global, homeCountry: "US", kind: nil, query: "park") }
        let c = d.components
        let ms = Double(c.seconds) * 1000 + Double(c.attoseconds) / 1e15
        #expect(ms < 400, "first call \(ms) ms")
    }
}
