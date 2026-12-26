import Testing
import Foundation
@testable import RoampassCore

// Id stability and the real catalog (support/categories-design.md sections 2.5 and 5; owner decisions D4, D5, D7, D12, D14, 2026-12-23).
// Award ids are remembered by users (`CompletionLedger`): they are recorded here as literals and must never change. These tests use the
// `enabled:` API only (Awards and ActivityJournal take no enabled set at all).
struct CategoryIdStabilityTests {
    typealias F = CategoryFixtures

    /// Five visited places on five days, in two countries: a national park (US), a castle with `castles` + `unesco` (US), an iconic city (FR),
    /// a lighthouse (US) and a Cities-layer-only town (US).
    private func catalogAndVisits() throws -> (Catalog, [Visit]) {
        func p(_ id: String, _ name: String, _ code: String, _ kind: String, _ subtype: String, _ interests: [String] = []) -> String {
            let iv = interests.isEmpty ? "" : ",\"interests\":[\(interests.map { "\"\($0)\"" }.joined(separator: ","))]"
            return "{\"id\":\"\(id)\",\"name\":\"\(name)\",\"countryCodes\":[\"\(code)\"],\"kind\":\"\(kind)\",\"subtype\":\"\(subtype)\","
                + "\"biome\":\"forest\",\"latitude\":10,\"longitude\":20\(iv)}"
        }
        let c = try TestFixtures.catalog(places: [
            p("p1", "Alpha Park", "US", "national", "national_park"),
            p("p2", "Beta Castle", "US", "landmark", "castle", ["castles", "unesco"]),
            p("p3", "Gamma City", "FR", "landmark", "city", ["cities"]),
            p("p4", "Delta Light", "US", "landmark", "tower", ["lighthouses"]),
            p("p5", "Epsilon Town", "US", "landmark", "city", ["regionalCities"]),
        ])
        let visits = ["p1", "p2", "p3", "p4", "p5"].enumerated().map { F.visit($1, day: Double($0 + 1)) }
        return (c, visits)
    }

    @Test func everyAwardIdOfAFixedVisitSetEqualsTheRecordedList() throws {
        let (c, visits) = try catalogAndVisits()
        let results = Awards.compute(visits: visits, catalog: c, homeCountry: "US")
        let earned = results.flatMap(\.earned).map(\.id)
        let locked = results.compactMap(\.next).map(\.id)
        #expect(earned == [
            "places.1", "places.5",
            "countries.all",
            "continents.northAmerica", "continents.europe",
            "firsts.nationalParks", "firsts.historicSites", "firsts.worldHeritage", "firsts.landmarks",
            "interest.lighthouses.all", "interest.castles.all", "interest.cities.all", "interest.unesco.all",
        ])
        #expect(locked == ["places.10", "checkins.1", "continents.next", "firsts.stateAndRegionalParks", "curiosity.next"])
    }

    @Test func theCitiesLayerHasNoAwardSeriesAndNoCuriosityShare() throws {
        let (c, visits) = try catalogAndVisits()
        let results = Awards.compute(visits: visits, catalog: c, homeCountry: "US")
        let ids = results.flatMap(\.earned).map(\.id) + results.compactMap(\.next).map(\.id)
        #expect(!ids.contains { $0.contains("regionalCities") }, "D7: regionalCities has no award ids")
        #expect(results.filter { $0.series == .interest }.count == 18, "D5: 18 interest ladders, no new ones for the former base groups")
        #expect(!results.contains { $0.interest == .nationalParks || $0.interest == .landmarks })
    }

    @Test func curiosityTotalIsTwentyThreeAndCountsTheCoveredCategories() throws {
        let (c, visits) = try catalogAndVisits()
        let curiosity = try #require(Awards.compute(visits: visits, catalog: c, homeCountry: "US").first { $0.series == .curiosity })
        let next = try #require(curiosity.next)
        #expect(next.id == "curiosity.next")
        #expect(next.progress.target == 23)
        // nationalParks, historicSites, landmarks (kind) + castles, unesco, cities, lighthouses (interests); the city has no kind category and
        // regionalCities is not part of Curiosity.
        #expect(next.progress.current == 7)
        #expect(Category.awarded.count == 23)
    }

    @Test func interestSeriesAreInCanonicalOrderForTheEighteenAwardCategories() throws {
        let (c, visits) = try catalogAndVisits()
        let series = Awards.compute(visits: visits, catalog: c, homeCountry: "US").filter { $0.series == .interest }
        #expect(series.compactMap(\.interest).map(\.rawValue) == [
            "lighthouses", "castles", "mountains", "diveSites", "caves", "capitals", "cities", "beaches", "skiResorts", "sacredPlaces",
            "airports", "entertainmentParks", "zoosAndGardens", "museums", "lakes", "waterfalls", "unesco", "filmLocations",
        ])
    }

    @Test func theActivityJournalAwardEventsAreTheSameIds() throws {
        let (c, visits) = try catalogAndVisits()
        let events = ActivityJournal.build(visits: visits, catalog: c, homeCountry: "US")
        let seriesPrefixes = ["places.", "checkins.", "countries.", "continents.", "firsts.", "curiosity.", "interest.", "supporter."]
        let awardIDs = events.compactMap { e -> String? in
            guard case .award(let id) = e.kind, seriesPrefixes.contains(where: id.hasPrefix) else { return nil }
            return id
        }
        #expect(awardIDs.sorted() == [
            "continents.europe", "continents.northAmerica", "countries.all", "firsts.historicSites", "firsts.landmarks", "firsts.nationalParks",
            "firsts.worldHeritage", "interest.castles.all", "interest.cities.all", "interest.lighthouses.all", "interest.unesco.all",
            "places.1", "places.5",
        ])
        #expect(events.filter { if case .award = $0.kind { return true } else { return false } }.allSatisfy { $0.id.hasPrefix("award:") })
    }

    // MARK: The real bundled catalog (read-only, the one database testing.md allows)

    /// Featured, non-retired, non-umbrella places of the scope that belong to a progress category (an award category; the Cities layer on request).
    private func expectedTotals(_ c: Catalog, scope: Scope, home: String, layer: Bool) -> (total: Int, kinds: [PlaceKind: Int], groups: [Category: Int]) {
        var total = 0
        var kinds: [PlaceKind: Int] = [:]
        var groups: [Category: Int] = [:]
        for p in c.places where p.isFeatured && !p.retired && !p.umbrella {
            if scope == .home ? !p.countryCodes.contains(home) : p.isHidden(in: scope) { continue }
            let cats = p.categories.filter { Category.awarded.contains($0) || (layer && $0 == .regionalCities) }
            guard !cats.isEmpty else { continue }
            total += 1
            kinds[p.kind, default: 0] += 1
            for g in cats { groups[g, default: 0] += 1 }
        }
        return (total, kinds, groups)
    }

    @Test func bundledProgressTotalsAreTheFeaturedPlacesWithACategory() throws {
        let c = try BundledRpsCatalog.load()
        for (scope, home) in [(Scope.global, "US"), (.home, "US"), (.home, "DE"), (.home, "JP")] {
            for layer in [false, true] {
                let want = expectedTotals(c, scope: scope, home: home, layer: layer)
                let s = Progress.summary(catalog: c, visits: [], scope: scope, homeCountry: home, enabled: layer ? [.regionalCities] : [.nationalParks, .cities])
                #expect(s.total == want.total, "\(scope)/\(home) layer=\(layer)")
                #expect(Dictionary(uniqueKeysWithValues: s.kinds.map { ($0.kind, $0.total) }) == want.kinds, "\(scope)/\(home) layer=\(layer) kinds")
                #expect(Dictionary(uniqueKeysWithValues: s.groups.map { ($0.group, $0.total) }) == want.groups, "\(scope)/\(home) layer=\(layer) groups")
                #expect(s.visited == 0)
                #expect(s.extraVisited == 0)
            }
        }
        #expect(expectedTotals(c, scope: .global, home: "US", layer: false).total > 1_000, "the real catalog is large; an empty derivation would pass vacuously")
    }

    @Test func bundledProgressNeverDropsAVisitedPlaceAndNeverExceedsAHundredPercent() throws {
        let c = try BundledRpsCatalog.load()
        // Visit every 41st non-retired place, rated or not.
        let ids = c.places.filter { !$0.retired }.sorted { $0.id < $1.id }.enumerated().filter { $0.offset % 41 == 0 }.map(\.element.id)
        let s = Progress.summary(catalog: c, visits: ids.map { F.visit($0) }, scope: .global, homeCountry: "US", enabled: [])
        #expect(s.kinds.allSatisfy { $0.visited <= $0.total })
        #expect(s.groups.allSatisfy { $0.visited <= $0.total })
        let want = expectedTotals(c, scope: .global, home: "US", layer: false)
        // Visited places that carry a category and are not in the featured base join both sides.
        let visited = ids.compactMap { c.place(id: $0) }
        let extraSide = visited.filter { !$0.isFeatured || $0.umbrella || $0.isHidden(in: .global) }
            .filter { !$0.categories.filter { Category.awarded.contains($0) }.isEmpty }.count
        #expect(s.total == want.total + extraSide)
    }
}
