import Testing
import Foundation
@testable import RoampassCore

/// Series umbrellas (owner decision 2026-12-20). Catalog key `umbrella` (optional Bool, absent = false) marks a place that is
/// only the umbrella of a serial nomination whose parts are their own places. Rule: an umbrella is HIDDEN from every list,
/// search, suggestion, count, and every total / denominator, unless the user has a visit on it (by canonical id); then it is
/// a normal visible place and counts like any visited place. Lookup by id always works. Visits are never touched.
///
/// This file uses only the EXISTING public Core API (no new symbols): the catalog JSON carries the key, the default call
/// shapes (no visited ids) must hide unvisited umbrellas, and `Progress` / `Awards` derive visibility from the visits they get.
struct UmbrellaHiddenTests {
    typealias U = UmbrellaFixture
    private static let all = Set(CategorySets.stored)

    private func cat() throws -> Catalog { try U.catalog(U.rows()) }

    // MARK: lists, search, feeds

    @Test func unvisitedUmbrellaIsAbsentFromEveryScopedList() throws {
        let c = try cat()
        for (scope, home) in [(Scope.global, "US"), (.home, "DE"), (.home, "FR"), (.home, "IT")] {
            for interests in [Set<Category>(), Self.all] {
                let any = U.ids(c.places(in: scope, homeCountry: home, kind: nil, query: "", enabled: Enabled.of(interests)))
                #expect(!any.contains("wd:um"), "\(scope) \(home)")
                let feat = U.ids(c.places(in: scope, homeCountry: home, kind: nil, query: "", featuredOnly: true, enabled: Enabled.of(interests)))
                #expect(!feat.contains("wd:um"), "featured \(scope) \(home)")
                for kind in PlaceKind.allCases {
                    #expect(!U.ids(c.places(in: scope, homeCountry: home, kind: kind, query: "", enabled: Enabled.of(interests))).contains("wd:um"))
                }
                for g in Category.allCases {
                    #expect(!U.ids(c.places(in: scope, homeCountry: home, group: g, query: "", enabled: Enabled.of(interests))).contains("wd:um"), "\(g)")
                }
            }
        }
        #expect(Set(U.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()))) == ["wd:part1", "wd:part2", "wd:norm"])
        #expect(Set(U.ids(c.places(in: .home, homeCountry: "DE", kind: nil, query: "", enabled: Enabled.of()))) == ["wd:part1", "wd:norm"])
        #expect(c.places(in: .home, homeCountry: "IT", kind: nil, query: "", enabled: Enabled.of()).isEmpty, "Italy has only the umbrella")
    }

    @Test func unvisitedUmbrellaIsNotFoundBySearchEvenByExactName() throws {
        let c = try cat()
        for q in ["Alpha Series Umbrella", "alpha series umbrella", "Umbrella", "Series"] {
            for (scope, home) in [(Scope.global, "US"), (.home, "DE")] {
                #expect(c.places(in: scope, homeCountry: home, kind: nil, query: q, enabled: Enabled.of()).isEmpty, "\(q) \(scope)")
                #expect(c.places(in: scope, homeCountry: home, group: .landmarks, query: q, enabled: Enabled.of(Self.all)).isEmpty, "\(q) group")
            }
        }
        // A part of the same series is found normally, and the common word finds the visible places only.
        #expect(U.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "Part German", enabled: Enabled.of())) == ["wd:part1"])
        #expect(Set(U.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "Alpha", enabled: Enabled.of()))) == ["wd:part1", "wd:part2", "wd:norm"])
    }

    @Test func unvisitedUmbrellaIsNotSuggestedOrListedAsTheRest() throws {
        let c = try cat()
        for interests in [Set<Category>(), Self.all] {
            let pop = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 50, excluding: [], enabled: Enabled.of(interests))
            #expect(!U.ids(pop).contains("wd:um"))
            let rest = c.restOfPlaces(in: .global, homeCountry: "US", kind: nil, enabled: Enabled.of(interests, hidden: []), excluding: [],
                                      offset: 0, limit: 50)
            #expect(!U.ids(rest).contains("wd:um"))
            let homeIT = c.popular(in: .home, homeCountry: "IT", kind: nil, limit: 50, excluding: [], enabled: Enabled.of(interests))
            #expect(homeIT.isEmpty)
        }
        #expect(U.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 50, excluding: [], enabled: Enabled.of())) == ["wd:norm", "wd:part2", "wd:part1"], "nothing is rated: folded name")
    }

    @Test func categoryListsAndTheJourneyPathDoNotShowAnUnvisitedUmbrella() throws {
        let c = try cat()
        let cat = c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(Self.all))
        #expect(!U.ids(cat).contains("wd:um"))
        let journey = c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), includingCountryOnly: true)
        #expect(!U.ids(journey).contains("wd:um"), "the unfiltered Journey path hides it too unless visited")
    }

    // MARK: counts and totals

    @Test func unvisitedUmbrellaIsNotCounted() throws {
        let c = try cat()
        #expect(c.activeCount(in: .global, homeCountry: "US", kind: .landmark) == 2)
        #expect(c.activeCount(in: .home, homeCountry: "DE", kind: .landmark) == 1)
        #expect(c.activeCount(in: .home, homeCountry: "FR", kind: .landmark) == 1)
        #expect(c.activeCount(in: .home, homeCountry: "IT", kind: .landmark) == 0)
        #expect(c.featuredCount(in: .global, homeCountry: "US", kind: .landmark, enabled: Enabled.of()) == 2)
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()) == 2)
        #expect(c.featuredCount(in: .global, homeCountry: "US", kind: .landmark, enabled: Enabled.of(Self.all)) == 2)
        #expect(c.featuredCount(in: .home, homeCountry: "IT", kind: .landmark, enabled: Enabled.of()) == 0)
        #expect(!c.groups(in: .home, homeCountry: "IT").contains(.landmark), "no kind chip for a country with only an umbrella")
        #expect(c.groups(in: .home, homeCountry: "IT").isEmpty)
        #expect(c.groups(in: .home, homeCountry: "DE") == [.national, .landmark])
    }

    @Test func progressTotalsLeaveOutAnUnvisitedUmbrella() throws {
        let c = try cat()
        let g = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(g.total == 3 && g.visited == 0)
        #expect(g.kinds.first { $0.kind == .landmark }.map { [$0.visited, $0.total] } == [0, 2])
        let it = Progress.summary(catalog: c, visits: [], scope: .home, homeCountry: "IT", enabled: Enabled.of())
        #expect(it.total == 0 && it.kinds.isEmpty && it.groups.isEmpty)
        let parts = Progress.summary(catalog: c, visits: [U.visit("wd:part1"), U.visit("wd:part2")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(parts.visited == 2 && parts.total == 3)
    }

    @Test func awardDenominatorsLeaveOutAnUnvisitedUmbrella() throws {
        let c = try cat()
        // Category UNESCO has two live places (the parts); visiting both completes the series.
        let r = Awards.compute(visits: [U.visit("wd:part1", day: 1), U.visit("wd:part2", day: 2)], catalog: c, homeCountry: "DE")
        let unesco = try #require(r.first { $0.series == .interest && $0.interest == .unesco })
        #expect(unesco.earned.last?.id == "interest.unesco.all" && unesco.next == nil, "total is 2, not 3")
        // Countries: DE, FR (the umbrella's first code DE adds nothing; an umbrella-only country would).
        let solo = try U.catalog([
            UmbrellaFixture.row("wd:um", "Alpha Series Umbrella", ["IT"], pop: 9, umbrella: "true"),
            UmbrellaFixture.row("wd:a", "Alpha A", ["DE"], pop: 5), UmbrellaFixture.row("wd:b", "Alpha B", ["FR"], pop: 4),
        ])
        let c2 = Awards.compute(visits: [U.visit("wd:a", day: 1), U.visit("wd:b", day: 2)], catalog: solo, homeCountry: "US")
        let countries = try #require(c2.first { $0.series == .countries })
        #expect(countries.earned.map(\.id) == ["countries.all"] && countries.next == nil, "Italy exists only through the hidden umbrella")
    }

    // MARK: visited umbrella behaves like a normal place

    @Test func visitedUmbrellaIsCountedInProgressInEveryScope() throws {
        let c = try cat()
        let v = [U.visit("wd:um")]
        let g = Progress.summary(catalog: c, visits: v, scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(g.visited == 1 && g.total == 4, "3 shown + the visited umbrella")
        #expect(g.kinds.first { $0.kind == .landmark }.map { [$0.visited, $0.total] } == [1, 3])
        for home in ["DE", "FR", "IT"] {
            let h = Progress.summary(catalog: c, visits: v, scope: .home, homeCountry: home, enabled: Enabled.of())
            #expect(h.visited == 1, "home \(home)")
            #expect(h.kinds.first { $0.kind == .landmark }.map { $0.visited <= $0.total } == true, "never visited > total: \(home)")
        }
        let it = Progress.summary(catalog: c, visits: v, scope: .home, homeCountry: "IT", enabled: Enabled.of())
        #expect(it.kinds.first { $0.kind == .landmark }.map { [$0.visited, $0.total] } == [1, 1])
        // Duplicate visits count once.
        let dup = Progress.summary(catalog: c, visits: [U.visit("wd:um"), U.visit("wd:um", day: 2)], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(dup.visited == 1 && dup.total == 4)
    }

    @Test func visitedUmbrellaViaAnAliasIdIsCountedOnce() throws {
        let c = try U.catalog(U.rows(), aliases: "{\"wd:umold\":\"wd:um\"}")
        let s = Progress.summary(catalog: c, visits: [U.visit("wd:umold")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 1 && s.total == 4)
        let both = Progress.summary(catalog: c, visits: [U.visit("wd:umold"), U.visit("wd:um")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(both.visited == 1 && both.total == 4)
        #expect(c.canonicalID("wd:umold") == "wd:um")
    }

    @Test func visitedUmbrellaCompletesTheInterestSeriesAndCountsInTheTotal() throws {
        let c = try cat()
        let v = [U.visit("wd:part1", day: 1), U.visit("wd:part2", day: 2)]
        let without = try #require(Awards.compute(visits: v, catalog: c, homeCountry: "DE").first { $0.interest == .unesco })
        #expect(without.earned.contains { $0.id == "interest.unesco.all" }, "control: the umbrella is hidden while unvisited")
        // With a visit on the umbrella the total is 3, so two visits are not enough; three are.
        let withUm = try #require(Awards.compute(visits: v + [U.visit("wd:um", day: 3)], catalog: c, homeCountry: "DE").first { $0.interest == .unesco })
        #expect(withUm.earned.last?.id == "interest.unesco.all" && withUm.earned.last?.progress == Award.Progress(current: 3, target: 3))
        let onlyUm = try #require(Awards.compute(visits: [U.visit("wd:um", day: 3)], catalog: c, homeCountry: "DE").first { $0.interest == .unesco })
        #expect(onlyUm.next?.progress == Award.Progress(current: 1, target: 3), "visited umbrella joins the total: 1 of 3")
    }

    @Test func collectionsEarnOnlyWhatVisitsNameAndUmbrellaHidingChangesNoTotal() throws {
        let c = try cat()
        let none = Awards.collections(visits: [], catalog: c, homeCountry: "US")
        #expect(none.allSatisfy { $0.visited == 0 && $0.items.allSatisfy { $0.earnedAt == nil } }, "an unvisited umbrella earns nothing")
        #expect(none.first { $0.collection == .europe }?.total == 43)
        let part = Awards.collections(visits: [U.visit("wd:part1")], catalog: c, homeCountry: "US")
        let europe = try #require(part.first { $0.collection == .europe })
        #expect(europe.items.filter { $0.earnedAt != nil }.map(\.key) == ["de"], "only the part's own country, not fr / it")
        #expect(europe.total == 43)
    }

    // MARK: lookup by id always works

    @Test func lookupByIdAlwaysResolvesAnUmbrella() throws {
        let c = try U.catalog(U.rows(), aliases: "{\"wd:umold\":\"wd:um\"}")
        #expect(c.place(id: "wd:um")?.name == "Alpha Series Umbrella")
        #expect(c.place(id: "wd:umold")?.id == "wd:um")
        #expect(c.canonicalID("wd:umold") == "wd:um")
        #expect(c.place(id: "wd:um")?.countryCodes == ["DE", "FR", "IT"])
    }

    // MARK: parts and old catalogs unaffected

    @Test func partsAndOrdinaryPlacesAreUnaffected() throws {
        let c = try cat()
        #expect(c.place(id: "wd:part1")?.countryCodes == ["DE"])
        #expect(U.ids(c.places(in: .home, homeCountry: "FR", kind: nil, query: "", enabled: Enabled.of())) == ["wd:part2"])
        #expect(U.ids(c.places(in: .home, homeCountry: "DE", kind: .national, query: "", enabled: Enabled.of())) == ["wd:norm"])
    }

    @Test(arguments: [nil, "false"] as [String?])
    func aCatalogWithoutUmbrellasBehavesAsBefore(_ value: String?) throws {
        let c = try U.catalog(U.rows(umbrellaValue: value))
        #expect(Set(U.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()))) == ["wd:um", "wd:part1", "wd:part2", "wd:norm"])
        #expect(U.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "Alpha Series Umbrella", enabled: Enabled.of())) == ["wd:um"])
        #expect(c.activeCount(in: .global, homeCountry: "US", kind: .landmark) == 3)
        #expect(c.featuredCount(in: .home, homeCountry: "IT", kind: .landmark, enabled: Enabled.of()) == 1)
        #expect(Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of()).total == 4)
        let r = Awards.compute(visits: [U.visit("wd:part1"), U.visit("wd:part2")], catalog: c, homeCountry: "DE")
        let unesco = try #require(r.first { $0.interest == .unesco })
        #expect(unesco.next?.progress == Award.Progress(current: 2, target: 3), "the flag is off: three UNESCO places")
    }
}
