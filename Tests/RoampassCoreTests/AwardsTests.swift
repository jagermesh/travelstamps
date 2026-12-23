import Testing
import Foundation
@testable import RoampassCore

/// Shared builders for the awards and journal tests.
enum AwardFixture {
    struct Spec { let id: String; let codes: [String]; let kind: String; let subtype: String; var retired = false; var interests: [String] = []
        init(_ id: String, _ codes: [String] = ["US"], _ kind: String = "national", _ subtype: String = "x", retired: Bool = false, interests: [String] = []) {
            self.id = id; self.codes = codes; self.kind = kind; self.subtype = subtype; self.retired = retired; self.interests = interests
        }
    }

    static func catalog(_ specs: [Spec]) throws -> Catalog {
        let places = specs.map { s in
            let c = s.codes.map { "\"\($0)\"" }.joined(separator: ",")
            let r = (s.retired ? ",\"retired\":true" : "") + (s.interests.isEmpty ? "" : ",\"interests\":[\(s.interests.map { "\"\($0)\"" }.joined(separator: ","))]")
            return "{\"id\":\"\(s.id)\",\"name\":\"Name \(s.id)\",\"countryCodes\":[\(c)],\"kind\":\"\(s.kind)\","
                + "\"subtype\":\"\(s.subtype)\",\"biome\":\"forest\",\"latitude\":10,\"longitude\":20\(r)}"
        }
        return try TestFixtures.catalog(places: places)
    }

    static func date(_ day: Double) -> Date { Date(timeIntervalSince1970: day * 86_400) }

    /// Dated visit (`visitedAt = day`); createdAt is far in the future so it can never be mistaken for the date.
    static func visit(_ place: String, day: Double?, created: Double = 1_000) -> Visit {
        Visit(id: UUID(), placeID: place, visitedAt: day.map(date), note: "", inscription: "", stampSeed: 0,
              createdAt: date(created), updatedAt: date(created))
    }

    /// Flat, comparable form of the results.
    static func snapshot(_ r: [AwardSeriesResult]) -> [String] {
        r.flatMap { res -> [String] in
            let f: (Award) -> String = { "\(res.series.rawValue)|\($0.id)|\($0.earnedAt?.timeIntervalSince1970 ?? -1)|\($0.progress.current)/\($0.progress.target)" }
            return res.earned.map { "E " + f($0) } + [res.next.map { "N " + f($0) } ?? "N none"]
        }
    }

    static func series(_ r: [AwardSeriesResult], _ s: AwardSeries) throws -> AwardSeriesResult {
        try #require(r.first { $0.series == s }, "series \(s) missing")
    }

    /// `n` places "p0001"... of US national parks.
    static func manyPlaces(_ n: Int) -> [Spec] { (1...n).map { Spec(String(format: "p%04d", $0)) } }
}

struct AwardsTests {
    typealias A = AwardFixture

    private func compute(_ visits: [Visit], _ specs: [A.Spec], home: String = "ZZ") throws -> [AwardSeriesResult] {
        Awards.compute(visits: visits, catalog: try A.catalog(specs), homeCountry: home)
    }

    // MARK: Empty

    @Test func emptyVisitsEarnNothingAndPointAtTheFirstMedals() throws {
        let r = try compute([], [A.Spec("a")])
        // Six base series, then one series per AWARD interest (always, whatever is enabled in Settings). The browsing-only
        // `regionalCities` interest has no series.
        #expect(r.map(\.series) == [.places, .checkIns, .countries, .continents, .firsts, .curiosity]
                + Array(repeating: AwardSeries.interest, count: Interest.awardInterests.count))
        #expect(r.compactMap(\.interest) == Interest.awardInterests)
        #expect(AwardSeries.allCases == [.places, .checkIns, .countries, .continents, .firsts, .curiosity, .interest, .collection, .supporter])
        #expect(r.allSatisfy { $0.earned.isEmpty })
        let next = r.map(\.next)
        // The catalog has one country, so only the completion medal exists for countries; no interest has a place, so
        // the interest series have no medal at all.
        #expect(next.prefix(6).map { $0?.id } == ["places.1", "checkins.1", "countries.all", "continents.next", "firsts.nationalParks", "curiosity.next"])
        #expect(next.dropFirst(6).allSatisfy { $0 == nil })
        #expect(next.allSatisfy { $0?.earnedAt == nil })
        #expect(next.prefix(6).map { $0?.progress.current } == Array(repeating: 0, count: 6))
        #expect(next.prefix(6).map { $0?.progress.target } == [1, 1, 1, 6, 1, 23])
    }

    // MARK: Places

    @Test func placeThresholdsEarnOnTheDateTheCountReachedThem() throws {
        let specs = A.manyPlaces(30)
        let visits = (1...30).map { A.visit(String(format: "p%04d", $0), day: Double($0)) }
        let places = try A.series(try compute(visits, specs), .places)
        #expect(places.earned.map(\.id) == ["places.1", "places.5", "places.10", "places.25"])
        #expect(places.earned.map(\.earnedAt) == [1, 5, 10, 25].map { A.date(Double($0)) })
        let next = try #require(places.next)
        #expect(next.id == "places.50")
        #expect(next.earnedAt == nil)
        #expect(next.progress.current == 30 && next.progress.target == 50)
    }

    @Test func belowTheFirstThresholdOnlyTheFirstPlaceIsEarned() throws {
        let places = try A.series(try compute([A.visit("p0001", day: 3), A.visit("p0002", day: 4)], A.manyPlaces(5)), .places)
        #expect(places.earned.map(\.id) == ["places.1"])
        #expect(places.next?.id == "places.5")
        #expect(places.next?.progress.current == 2)
    }

    @Test func allNineThresholdsEarnedLeavesNoNextMedal() throws {
        let visits = (1...1000).map { A.visit(String(format: "p%04d", $0), day: Double($0)) }
        let places = try A.series(try compute(visits, A.manyPlaces(1000)), .places)
        #expect(places.earned.map(\.id) == ["places.1", "places.5", "places.10", "places.25", "places.50", "places.100",
                                            "places.250", "places.500", "places.1000"])
        #expect(places.earned.last?.earnedAt == A.date(1000))
        #expect(places.next == nil)
        #expect(places.earned.allSatisfy { $0.progress.current >= $0.progress.target })
    }

    @Test func thresholdDateComesFromVisitsSortedByDateNotInputOrder() throws {
        // Input is newest first; the 5th place by date is the one visited on day 50.
        let visits = [50, 40, 30, 20, 10].map { A.visit("p000\($0 / 10)", day: Double($0)) }
        let places = try A.series(try compute(visits, A.manyPlaces(5)), .places)
        #expect(places.earned.map(\.id) == ["places.1", "places.5"])
        #expect(places.earned.map(\.earnedAt) == [A.date(10), A.date(50)])
    }

    @Test func sameDayVisitsGiveTheSameEarnedDate() throws {
        let visits = (1...5).map { A.visit("p000\($0)", day: 7) }
        let places = try A.series(try compute(visits, A.manyPlaces(5)), .places)
        #expect(places.earned.map(\.earnedAt) == [A.date(7), A.date(7)])
    }

    @Test func undatedVisitsUseCreatedAt() throws {
        let v = [A.visit("p0001", day: nil, created: 12), A.visit("p0002", day: 20)]
        let places = try A.series(try compute(v, A.manyPlaces(2)), .places)
        #expect(places.earned.map(\.earnedAt) == [A.date(12)])
    }

    @Test func duplicateVisitsOfOnePlaceCountOnceAtTheEarliestDate() throws {
        let v = [A.visit("p0001", day: 9), A.visit("p0001", day: 2), A.visit("p0001", day: nil, created: 5)]
        let places = try A.series(try compute(v, A.manyPlaces(2)), .places)
        #expect(places.earned.map(\.earnedAt) == [A.date(2)])
        #expect(places.next?.progress.current == 1)
    }

    @Test func retiredAndUnknownPlacesAreIgnored() throws {
        let specs = [A.Spec("a"), A.Spec("gone", retired: true)]
        let places = try A.series(try compute([A.visit("gone", day: 1), A.visit("wd:nope", day: 1)], specs), .places)
        #expect(places.earned.isEmpty)
        #expect(places.next?.id == "places.1")
        #expect(places.next?.progress.current == 0)
    }

    @Test func countsAreWorldwideAndIgnoreFeaturedFlags() throws {
        // Non-featured places and places of any country count.
        let nf = "{\"id\":\"nf\",\"name\":\"N\",\"countryCodes\":[\"FR\"],\"kind\":\"regional\",\"subtype\":\"x\",\"biome\":\"forest\","
            + "\"latitude\":1,\"longitude\":1,\"rps_featured\":false}"
        let c = try TestFixtures.catalog(places: [nf])
        let r = Awards.compute(visits: [A.visit("nf", day: 1)], catalog: c, homeCountry: "US")
        #expect(try A.series(r, .places).earned.map(\.id) == ["places.1"])
    }

    // MARK: Editing and deleting

    @Test func editingADateMovesTheAward() throws {
        let specs = A.manyPlaces(5)
        var visits = (1...5).map { A.visit("p000\($0)", day: Double($0)) }
        let before = try A.series(try compute(visits, specs), .places)
        #expect(before.earned.last?.earnedAt == A.date(5))
        visits[4].visitedAt = A.date(80)
        let after = try A.series(try compute(visits, specs), .places)
        #expect(after.earned.map(\.id) == ["places.1", "places.5"])
        #expect(after.earned.last?.earnedAt == A.date(80))
    }

    @Test func deletingAVisitRemovesTheAwardsThatDependedOnIt() throws {
        let specs = A.manyPlaces(5)
        let visits = (1...5).map { A.visit("p000\($0)", day: Double($0)) }
        #expect(try A.series(try compute(visits, specs), .places).earned.map(\.id) == ["places.1", "places.5"])
        let fewer = Array(visits.dropLast())
        let r = try A.series(try compute(fewer, specs), .places)
        #expect(r.earned.map(\.id) == ["places.1"])
        #expect(r.next?.id == "places.5" && r.next?.progress.current == 4)
        let none = try compute([], specs)
        #expect(none.allSatisfy { $0.earned.isEmpty })
    }

    // MARK: Countries

    private func countrySpecs(_ n: Int) -> [A.Spec] {
        (0..<n).map { i in
            let code = String(UnicodeScalar(UInt8(65 + (i < 26 ? 0 : 1)))) + String(UnicodeScalar(UInt8(65 + i % 26)))
            return A.Spec("c\(i)", [code])
        }
    }

    @Test func countryThresholdsUseDistinctPrimaryCountries() throws {
        var specs = countrySpecs(7)
        specs.append(A.Spec("c0b", [specs[0].codes[0]]))   // second place of the first country
        var visits = (0..<7).map { A.visit("c\($0)", day: Double($0 + 1)) }
        visits.append(A.visit("c0b", day: 0.5))
        let countries = try A.series(try compute(visits, specs), .countries)
        // The catalog has 7 countries: thresholds 3 and 5 are below it, then the completion medal.
        #expect(countries.earned.map(\.id) == ["countries.3", "countries.5", "countries.all"])
        #expect(countries.earned.map(\.earnedAt) == [A.date(3), A.date(5), A.date(7)])
        #expect(countries.next == nil)
    }

    @Test func twoCountriesAreNotEnoughForTheFirstCountryMedal() throws {
        let countries = try A.series(try compute([A.visit("c0", day: 1), A.visit("c1", day: 2)], countrySpecs(3)), .countries)
        // Three countries in the catalog: 3 is not below it, so only the completion medal exists.
        #expect(countries.earned.isEmpty)
        #expect(countries.next?.id == "countries.all" && countries.next?.progress.current == 2 && countries.next?.progress.target == 3)
    }

    @Test func fiftyCountriesEarnEverythingAndLeaveNoNext() throws {
        let visits = (0..<50).map { A.visit("c\($0)", day: Double($0 + 1)) }
        let countries = try A.series(try compute(visits, countrySpecs(50)), .countries)
        #expect(countries.earned.map(\.id) == ["countries.3", "countries.5", "countries.10", "countries.25", "countries.all"])
        #expect(countries.earned.last?.earnedAt == A.date(50))
        #expect(countries.next == nil)
    }

    // MARK: Continents

    @Test func continentAwardsAreEarnedAtTheFirstVisitOnThatContinentInDateOrder() throws {
        let specs = [A.Spec("au", ["AU"]), A.Spec("us", ["US"]), A.Spec("fr", ["FR"]), A.Spec("us2", ["CA"])]
        let visits = [A.visit("fr", day: 3), A.visit("au", day: 1), A.visit("us", day: 2), A.visit("us2", day: 1.5)]
        let c = try A.series(try compute(visits, specs), .continents)
        #expect(c.earned.map(\.id) == ["continents.oceania", "continents.northAmerica", "continents.europe"])
        #expect(c.earned.map(\.earnedAt) == [A.date(1), A.date(1.5), A.date(3)])
        #expect(c.next?.id == "continents.next")
        #expect(c.next?.earnedAt == nil)
        #expect(c.next?.progress.current == 3 && c.next?.progress.target == 6)
    }

    @Test func continentTiesOnTheSameDateOrderById() throws {
        let specs = [A.Spec("fr", ["FR"]), A.Spec("us", ["US"])]
        let c = try A.series(try compute([A.visit("us", day: 4), A.visit("fr", day: 4)], specs), .continents)
        #expect(c.earned.map(\.id) == ["continents.europe", "continents.northAmerica"])
    }

    // The medals cover the six continents that have catalog places. Add Antarctica to the series once the
    // catalog has Antarctic places.
    @Test func allSixContinentsLeaveNoNextMedal() throws {
        let codes = ["EG", "JP", "FR", "US", "AU", "BR"]
        let specs = codes.enumerated().map { A.Spec("k\($0.offset)", [$0.element]) }
        let visits = codes.indices.map { A.visit("k\($0)", day: Double($0 + 1)) }
        let c = try A.series(try compute(visits, specs), .continents)
        #expect(c.earned.map(\.id).filter { $0 != "continents.all" } == ["africa", "asia", "europe", "northAmerica", "oceania", "southAmerica"]
                    .map { "continents.\($0)" })
        #expect(c.earned.last?.id == "continents.all" || c.earned.contains { $0.id == "continents.all" })
        #expect(c.next == nil)
    }

    @Test func fiveContinentsPointAtTheSixthWithProgressOutOfSix() throws {
        let codes = ["EG", "JP", "FR", "US", "AU"]
        let specs = codes.enumerated().map { A.Spec("k\($0.offset)", [$0.element]) }
        let visits = codes.indices.map { A.visit("k\($0)", day: Double($0 + 1)) }
        let c = try A.series(try compute(visits, specs), .continents)
        #expect(c.earned.count == 5)
        #expect(c.next?.id == "continents.next")
        #expect(c.next?.progress.current == 5 && c.next?.progress.target == 6)
    }

    @Test func antarcticPlaceGivesNoContinentMedalAndNoProgress() throws {
        let only = try A.series(try compute([A.visit("aq", day: 1)], [A.Spec("aq", ["AQ"])]), .continents)
        #expect(only.earned.isEmpty)
        #expect(only.next?.progress.current == 0 && only.next?.progress.target == 6)
        // Still no `antarctica` medal next to all six others.
        let codes = ["EG", "JP", "FR", "US", "AU", "BR", "AQ"]
        let specs = codes.enumerated().map { A.Spec("k\($0.offset)", [$0.element]) }
        let visits = codes.indices.map { A.visit("k\($0)", day: Double($0 + 1)) }
        let all = try A.series(try compute(visits, specs), .continents)
        #expect(all.earned.count == 7, "six continents plus the completion medal")
        #expect(!all.earned.contains { $0.id == "continents.antarctica" })
        #expect(all.next == nil)
    }

    @Test func unknownCountryCodesGiveNoContinent() throws {
        let c = try A.series(try compute([A.visit("z", day: 1)], [A.Spec("z", ["ZZ"])]), .continents)
        #expect(c.earned.isEmpty)
        #expect(c.next?.progress.current == 0)
    }

    // MARK: Firsts

    private var groupSpecs: [A.Spec] {
        [A.Spec("n1", ["US"], "national"), A.Spec("n2", ["US"], "national"), A.Spec("r1", ["US"], "regional"),
         A.Spec("p1", ["US"], "protected"), A.Spec("w1", ["US"], "landmark", "castle", interests: ["unesco"]),
         A.Spec("h1", ["US"], "landmark", "castle"), A.Spec("l1", ["US"], "landmark", "tower")]
    }

    @Test func firstsAreEarnedByTheFirstVisitToEachGroupAndNextIsTheFirstMissingInGroupOrder() throws {
        let visits = [A.visit("n2", day: 5), A.visit("n1", day: 2), A.visit("w1", day: 3), A.visit("l1", day: 4)]
        let f = try A.series(try compute(visits, groupSpecs), .firsts)
        // w1 is a unesco-tagged castle: it earns the Historic sites first AND the World Heritage first (ties ordered by id).
        #expect(f.earned.map(\.id) == ["firsts.nationalParks", "firsts.historicSites", "firsts.worldHeritage", "firsts.landmarks"])
        #expect(f.earned.map(\.earnedAt) == [A.date(2), A.date(3), A.date(3), A.date(4)])
        #expect(f.next?.id == "firsts.stateAndRegionalParks")
        #expect(f.next?.progress.current == 0 && f.next?.progress.target == 1)
        #expect(f.next?.earnedAt == nil)
    }

    @Test func allSixFirstsLeaveNoNext() throws {
        let ids = ["n1", "r1", "p1", "w1", "h1", "l1"]
        let f = try A.series(try compute(ids.enumerated().map { A.visit($0.element, day: Double($0.offset + 1)) }, groupSpecs), .firsts)
        #expect(f.earned.map(\.id) == ["firsts.nationalParks", "firsts.stateAndRegionalParks", "firsts.natureReserves", "firsts.historicSites",
                                      "firsts.worldHeritage", "firsts.landmarks"])
        #expect(f.next == nil)
    }

    @Test func firstsFollowTheEarliestVisitOfAGroupAfterADateEdit() throws {
        var visits = [A.visit("n1", day: 2), A.visit("n2", day: 9)]
        #expect(try A.series(try compute(visits, groupSpecs), .firsts).earned.first?.earnedAt == A.date(2))
        visits[1].visitedAt = A.date(1)
        #expect(try A.series(try compute(visits, groupSpecs), .firsts).earned.first?.earnedAt == A.date(1))
    }

    // MARK: Home country, empty codes, determinism

    @Test func homeCountryChangesThePrimaryCountryButNotContinentsOrFirsts() throws {
        let specs = [A.Spec("niagara", ["CA", "US"]), A.Spec("u1", ["US"])]
        let visitsOne = [A.visit("niagara", day: 1)]
        let us = try compute(visitsOne, specs, home: "US"), ca = try compute(visitsOne, specs, home: "CA")
        // One place: continents, firsts and places agree. The country completion differs (the catalog has 1 country with
        // home US and 2 with home CA), so only the countries series is compared separately.
        for s in AwardSeries.allCases where s != .countries {
            #expect(A.snapshot(us.filter { $0.series == s }) == A.snapshot(ca.filter { $0.series == s }), "\(s)")
        }
        // With a second US place the number of distinct primary countries differs.
        let visitsTwo = [A.visit("niagara", day: 1), A.visit("u1", day: 2)]
        let usTwo = try A.series(try compute(visitsTwo, specs, home: "US"), .countries)
        let caTwo = try A.series(try compute(visitsTwo, specs, home: "CA"), .countries)
        #expect(usTwo.earned.map(\.id) == ["countries.all"] && usTwo.earned.first?.progress.target == 1)   // one primary country
        #expect(caTwo.earned.map(\.id) == ["countries.all"] && caTwo.earned.first?.progress.target == 2)   // two primary countries
        #expect(try A.series(try compute(visitsTwo, specs, home: "US"), .continents).earned.map(\.id) == ["continents.northAmerica"])
    }

    @Test func placesWithoutCountryCodesCountAsPlacesOnly() throws {
        let r = try compute([A.visit("none", day: 1)], [A.Spec("none", [])])
        #expect(try A.series(r, .places).earned.map(\.id) == ["places.1"])
        let countries = try A.series(r, .countries)
        #expect(countries.earned.isEmpty && countries.next == nil, "no country in the catalog: no country medal at all")
        #expect(try A.series(r, .continents).earned.isEmpty)
        #expect(try A.series(r, .firsts).earned.map(\.id) == ["firsts.nationalParks"])
    }

    @Test func resultsAreDeterministicAndIndependentOfVisitOrder() throws {
        let specs = A.manyPlaces(12) + [A.Spec("fr", ["FR"], "landmark", "castle")]
        let visits = (1...12).map { A.visit(String(format: "p%04d", $0), day: Double($0 % 4)) } + [A.visit("fr", day: 2)]
        let c = try A.catalog(specs)
        let first = Awards.compute(visits: visits, catalog: c, homeCountry: "US")
        #expect(A.snapshot(first) == A.snapshot(Awards.compute(visits: visits, catalog: c, homeCountry: "US")))
        for _ in 0..<5 {
            let shuffled = Awards.compute(visits: visits.shuffled(), catalog: c, homeCountry: "US")
            #expect(A.snapshot(first) == A.snapshot(shuffled))
        }
        var ids: [String] = []
        for res in first {
            ids.append(contentsOf: res.earned.map { $0.id })
            if let n = res.next { ids.append(n.id) }
        }
        #expect(ids.count == Set(ids).count, "award ids must be unique")
    }

    @Test func earnedAreOrderedByDateThenIdAcrossASeries() throws {
        // continents: earlier date first, equal dates by id.
        let specs = [A.Spec("a", ["JP"]), A.Spec("b", ["FR"]), A.Spec("c", ["EG"])]
        let c = try A.series(try compute([A.visit("a", day: 1), A.visit("b", day: 1), A.visit("c", day: 0.5)], specs), .continents)
        #expect(c.earned.map(\.id) == ["continents.africa", "continents.asia", "continents.europe"])
    }
}
