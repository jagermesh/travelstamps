import Testing
import Foundation
@testable import RoampassCore

/// Series umbrellas: caches across visit sets, group branches, totals, and edge cases (review round 1).
struct UmbrellaCacheTests {
    typealias U = UmbrellaFixture
    private static let all = Set(CategorySets.stored)

    private func cat() throws -> Catalog { try U.catalog(U.rows()) }

    /// Four umbrellas u1..u4 (DE) plus one ordinary landmark.
    private func four() throws -> Catalog {
        try U.catalog((1...4).map { U.row("wd:u\($0)", "Alpha Umbrella \($0)", ["DE"], pop: 100 - $0, umbrella: "true") }
                      + [U.row("wd:n", "Alpha Normal", ["DE"], pop: 5, interests: [])])
    }

    private func shown(_ c: Catalog, _ seen: Set<String>) -> Set<String> {
        Set(U.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: seen)))
    }

    // MARK: 1. category list cache across visit sets

    @Test func categoryListNeverServesAnotherVisitSet() throws {
        let c = try cat()
        func has(_ seen: Set<String>) -> Bool {
            U.ids(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(), visitedIDs: seen)).contains("wd:um")
        }
        #expect(!has([]))
        #expect(has(["wd:um"]))
        #expect(!has([]), "back to no visit: the umbrella must be gone again")
        #expect(has(["wd:um"]))
        // The same list through the multi-group overload.
        func hasMulti(_ seen: Set<String>) -> Bool {
            U.ids(c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .unesco], enabled: Enabled.of(Self.all),
                                   visitedIDs: seen)).contains("wd:um")
        }
        #expect(!hasMulti([]))
        #expect(hasMulti(["wd:um"]))
        #expect(!hasMulti([]))
    }

    // MARK: 2. multi-category and single-category branches

    @Test func unvisitedUmbrellaIsAbsentFromMultiCategoryAndSingleCategoryLists() throws {
        let c = try cat()
        let multi = c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .unesco], enabled: Enabled.of(Self.all))
        #expect(!U.ids(multi).contains("wd:um"))
        #expect(Set(U.ids(multi)) == ["wd:part1", "wd:part2"])
        let unesco = c.categoryPlaces(in: .global, homeCountry: "US", group: .unesco, enabled: Enabled.of(Self.all))
        #expect(Set(U.ids(unesco)) == ["wd:part1", "wd:part2"])
        #expect(c.categoryPlaces(in: .home, homeCountry: "IT", group: .unesco, enabled: Enabled.of(Self.all)).isEmpty)
    }

    @Test func visitedUmbrellaIsInMultiGroupAndInterestGroupLists() throws {
        let c = try cat()
        let seen: Set<String> = ["wd:um"]
        let multi = c.categoryPlaces(in: .global, homeCountry: "US", groups: [.landmarks, .unesco], enabled: Enabled.of(Self.all), visitedIDs: seen)
        #expect(Set(U.ids(multi)) == ["wd:um", "wd:part1", "wd:part2"])
        #expect(U.ids(multi).count == 3, "no duplicate from the two groups")
        let unesco = c.categoryPlaces(in: .global, homeCountry: "US", group: .unesco, enabled: Enabled.of(Self.all), visitedIDs: seen)
        #expect(Set(U.ids(unesco)) == ["wd:um", "wd:part1", "wd:part2"])
        #expect(U.ids(c.categoryPlaces(in: .home, homeCountry: "IT", group: .unesco, enabled: Enabled.of(Self.all), visitedIDs: seen)) == ["wd:um"])
    }

    // MARK: 3. lookup cache with several umbrellas

    @Test func everyVisitSetSeesExactlyItsOwnUmbrellasThroughTheLookupCache() throws {
        let c = try four()
        let sequence: [Set<String>] = [["wd:u1"], ["wd:u2"], ["wd:u3"], ["wd:u4"], ["wd:u1"], ["wd:u1", "wd:u2"], ["wd:u2", "wd:u1"], [],
                                       ["wd:u4", "wd:u3"], ["wd:u2"]]
        for seen in sequence {
            #expect(shown(c, seen) == seen.union(["wd:n"]), "\(seen.sorted())")
            #expect(c.activeCount(in: .global, homeCountry: "US", kind: .landmark, visitedIDs: seen) == 1 + seen.count, "\(seen.sorted())")
            #expect(c.activeCount(in: .home, homeCountry: "DE", kind: .landmark, visitedIDs: seen) == 1 + seen.count)
        }
        // Unrelated ids never reveal anything.
        #expect(shown(c, ["wd:other"]) == ["wd:n"])
    }

    @Test func manyUmbrellasStayCorrectAndFast() throws {
        let rows = (1...2_000).map { U.row(String(format: "wd:m%04d", $0), "Beta Series \($0)", ["DE"], pop: 2_000 - $0, umbrella: "true") }
            + (1...3).map { U.row("wd:n\($0)", "Beta Normal \($0)", ["DE"], pop: 3, interests: []) }
        let c = try U.catalog(rows)
        let start = ContinuousClock.now
        #expect(shown(c, []) == ["wd:n1", "wd:n2", "wd:n3"])
        #expect(shown(c, ["wd:m0005"]) == ["wd:n1", "wd:n2", "wd:n3", "wd:m0005"])
        #expect(shown(c, ["wd:m0005", "wd:m1999"]).count == 5)
        let r = Awards.compute(visits: [U.visit("wd:m0005")], catalog: c, homeCountry: "DE")
        let unesco = try #require(r.first { $0.interest == .unesco })
        #expect(unesco.earned.map(\.id) == ["interest.unesco.all"], "only the visited umbrella is in the total (1)")
        #expect(Progress.summary(catalog: c, visits: [U.visit("wd:m0005")], scope: .global, homeCountry: "DE", enabled: Enabled.of()).total == 4)
        #expect(ContinuousClock.now - start < .seconds(60), "generous sanity bound, not a timing pin")
    }

    @Test func parallelCallsWithDifferentVisitSetsStayCorrect() async throws {
        let c = try four()
        let sets: [Set<String>] = [["wd:u1"], ["wd:u2"], ["wd:u3"], ["wd:u4"]]
        let results = await withTaskGroup(of: (Int, Set<String>).self) { group in
            for round in 0..<20 {
                for (i, seen) in sets.enumerated() {
                    group.addTask { (i, Set(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: seen).map(\.id))) }
                }
                _ = round
            }
            var out: [(Int, Set<String>)] = []
            for await r in group { out.append(r) }
            return out
        }
        #expect(results.count == 80)
        for (i, got) in results { #expect(got == sets[i].union(["wd:n"]), "set \(i)") }
    }

    // MARK: 4. country total

    private func solo(aliases: String? = nil) throws -> Catalog {
        try U.catalog([
            U.row("wd:um", "Alpha Series Umbrella", ["IT"], pop: 9, umbrella: "true"),
            U.row("wd:a", "Alpha A", ["DE"], pop: 5), U.row("wd:b", "Alpha B", ["FR"], pop: 4),
        ], aliases: aliases)
    }

    @Test func visitedUmbrellaAddsItsOwnCountryToTheTotal() throws {
        let c = try solo()
        #expect(c.countryTotal(home: "US") == 2)
        #expect(c.countryTotal(home: "US", visitedIDs: ["wd:um"]) == 3)
        let r = Awards.compute(visits: [U.visit("wd:a", day: 1), U.visit("wd:b", day: 2), U.visit("wd:um", day: 3)], catalog: c, homeCountry: "US")
        let countries = try #require(r.first { $0.series == .countries })
        #expect(countries.earned.map(\.id) == ["countries.all"] && countries.earned.last?.progress == Award.Progress(current: 3, target: 3))
        let partial = try #require(Awards.compute(visits: [U.visit("wd:a"), U.visit("wd:um", day: 2)], catalog: c, homeCountry: "US")
            .first { $0.series == .countries })
        #expect(partial.next?.progress == Award.Progress(current: 2, target: 3), "the umbrella's country is in the total once visited")
    }

    @Test func anUmbrellaInAnAlreadyKnownCountryAddsNothing() throws {
        let c = try U.catalog([
            U.row("wd:um", "Alpha Series Umbrella", ["DE", "FR"], pop: 9, umbrella: "true"),
            U.row("wd:a", "Alpha A", ["DE"], pop: 5), U.row("wd:b", "Alpha B", ["FR"], pop: 4),
        ])
        #expect(c.countryTotal(home: "US", visitedIDs: ["wd:um"]) == 2)
        #expect(c.countryTotal(home: "FR", visitedIDs: ["wd:um"]) == 2)
        #expect(c.countryTotal(home: "US") == 2)
    }

    @Test func aVisitThroughAnAliasIdCountsTheUmbrellaInAwards() throws {
        let c = try solo(aliases: "{\"wd:umold\":\"wd:um\"}")
        #expect(c.countryTotal(home: "US", visitedIDs: ["wd:umold"]) == 3)
        let r = Awards.compute(visits: [U.visit("wd:a", day: 1), U.visit("wd:umold", day: 2)], catalog: c, homeCountry: "US")
        let countries = try #require(r.first { $0.series == .countries })
        #expect(countries.next?.progress == Award.Progress(current: 2, target: 3))
        let unesco = try #require(r.first { $0.interest == .unesco })
        #expect(unesco.next?.progress.target == 3 || unesco.earned.contains { $0.id == "interest.unesco.all" })
        let two = try #require(Awards.compute(visits: [U.visit("wd:a"), U.visit("wd:b", day: 2)], catalog: c, homeCountry: "US")
            .first { $0.series == .countries })
        #expect(two.earned.map(\.id) == ["countries.all"], "control: total 2 without the umbrella")
    }

    // MARK: 6. edge cases

    @Test func aRetiredUmbrellaNeverShowsEvenWhenVisited() throws {
        let c = try U.catalog([U.row("wd:um", "Alpha Old Umbrella", ["DE"], pop: 9, umbrella: "true", retired: true),
                               U.row("wd:n", "Alpha Normal", ["DE"], pop: 5, interests: [])])
        let seen: Set<String> = ["wd:um"]
        #expect(shown(c, seen) == ["wd:n"])
        #expect(c.activeCount(in: .global, homeCountry: "US", kind: .landmark, visitedIDs: seen) == 1)
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "Old Umbrella", enabled: Enabled.of(), visitedIDs: seen).isEmpty)
        #expect(c.place(id: "wd:um")?.retired == true, "lookup by id still resolves it")
        let s = Progress.summary(catalog: c, visits: [U.visit("wd:um")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 0 && s.total == 1)
        #expect(c.countryTotal(home: "US", visitedIDs: seen) == 1)
    }

    @Test func aVisitedUmbrellaOutsideTheScopeChangesNothing() throws {
        let c = try cat()
        let base = Progress.summary(catalog: c, visits: [], scope: .home, homeCountry: "US", enabled: Enabled.of())
        let withVisit = Progress.summary(catalog: c, visits: [U.visit("wd:um")], scope: .home, homeCountry: "US", enabled: Enabled.of())
        #expect(withVisit.visited == 0 && withVisit.total == base.total && withVisit.extraVisited == 0)
        #expect(withVisit == base)
        #expect(c.places(in: .home, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: ["wd:um"]).isEmpty)
    }

    @Test func groupsFeaturedOnlyFollowsTheVisit() throws {
        let c = try cat()
        #expect(c.groups(in: .home, homeCountry: "IT", featuredOnly: true).isEmpty)
        #expect(c.groups(in: .home, homeCountry: "IT", featuredOnly: true, visitedIDs: ["wd:um"]) == [.landmark])
        #expect(c.groups(in: .home, homeCountry: "IT", featuredOnly: true, visitedIDs: ["wd:part1"]).isEmpty)
    }

    @Test func aNonFeaturedUmbrellaIsListedWhenVisitedIsNotFeaturedButCountsInProgress() throws {
        let c = try U.catalog([U.row("wd:um", "Alpha Quiet Umbrella", ["IT"], pop: 9, umbrella: "true", interests: [], featured: false),
                               U.row("wd:n", "Alpha Normal", ["DE"], pop: 5, interests: [])])
        let seen: Set<String> = ["wd:um"]
        #expect(U.ids(c.places(in: .home, homeCountry: "IT", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: seen)) == ["wd:um"])
        #expect(c.places(in: .home, homeCountry: "IT", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of(), visitedIDs: seen).isEmpty)
        #expect(c.places(in: .home, homeCountry: "IT", kind: nil, query: "", enabled: Enabled.of()).isEmpty, "unvisited: hidden")
        #expect(c.featuredCount(in: .home, homeCountry: "IT", kind: .landmark, enabled: Enabled.of(), visitedIDs: seen) == 0)
        let s = Progress.summary(catalog: c, visits: [U.visit("wd:um")], scope: .home, homeCountry: "IT", enabled: Enabled.of())
        #expect(s.visited == 1 && s.total == 1 && s.extraVisited == 0, "a visited non-featured place counts on both sides")
    }

    @Test func aCountryOnlyUmbrellaFollowsBothRules() throws {
        let c = try U.catalog([U.row("wd:um", "Alpha Holy Umbrella", ["DE"], pop: 9, umbrella: "true", countryOnly: true),
                               U.row("wd:n", "Alpha Normal", ["DE"], pop: 5, interests: [])])
        let seen: Set<String> = ["wd:um"]
        #expect(U.ids(c.places(in: .home, homeCountry: "DE", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: seen)).contains("wd:um"))
        #expect(!U.ids(c.places(in: .home, homeCountry: "DE", kind: nil, query: "", enabled: Enabled.of())).contains("wd:um"), "unvisited: hidden at home")
        #expect(!U.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: seen)).contains("wd:um"),
                "country-only: still out of the Global browse lists")
        let journey = c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), includingCountryOnly: true, visitedIDs: seen)
        #expect(U.ids(journey).contains("wd:um"), "the Journey path shows the visited one")
        #expect(!U.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), includingCountryOnly: true)).contains("wd:um"))
        let g = Progress.summary(catalog: c, visits: [U.visit("wd:um")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(g.kinds.first { $0.kind == .landmark }.map { [$0.visited, $0.total] } == [1, 2])
        let none = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(none.kinds.first { $0.kind == .landmark }.map { [$0.visited, $0.total] } == [0, 1])
    }
}
