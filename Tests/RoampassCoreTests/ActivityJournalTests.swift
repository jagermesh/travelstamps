import Testing
import Foundation
@testable import RoampassCore

struct ActivityJournalTests {
    typealias A = AwardFixture

    private func label(_ e: ActivityEvent) -> String {
        switch e.kind {
        case .visited(let id): return "visited:\(id)"
        case .newCountry(let code): return "country:\(code)"
        case .award(let id): return "award:\(id)"
        case .checkedIn(let id): return "checkin:\(id)"
        case .tip(let id): return "tip:\(id)"
        }
    }

    private func build(_ visits: [Visit], _ specs: [A.Spec], home: String = "ZZ") throws -> [ActivityEvent] {
        ActivityJournal.build(visits: visits, catalog: try A.catalog(specs), homeCountry: home)
    }

    private func labels(_ e: [ActivityEvent]) -> Set<String> { Set(e.map(label)) }

    private let specs = [A.Spec("us1", ["US"]), A.Spec("us2", ["US"]), A.Spec("fr1", ["FR"], "landmark", "castle"),
                         A.Spec("gone", ["US"], retired: true), A.Spec("none", [])]

    @Test func emptyVisitsGiveNoEvents() throws {
        #expect(try build([], specs).isEmpty)
    }

    @Test func firstVisitProducesVisitedCountryAndAwardEventsOnItsDate() throws {
        let e = try build([A.visit("us1", day: 3)], specs)
        #expect(labels(e) == ["visited:us1", "country:US", "award:places.1", "award:continents.northAmerica",
                              "award:firsts.nationalParks", "award:collection.northAmerica.us"])   // the country item of the North America collection
        #expect(e.allSatisfy { $0.date == A.date(3) })
        #expect(Set(e.map(\.id)).count == e.count, "event ids must be unique")
    }

    @Test func sameDayEventsAreOrderedAwardThenCountryThenVisitedNewestOnTop() throws {
        let e = try build([A.visit("us1", day: 3)], specs)
        let kindRank: (ActivityEvent) -> Int = {
            switch $0.kind { case .award: return 0; case .newCountry: return 1; case .visited: return 2; case .checkedIn: return 3; case .tip: return 4 }
        }
        #expect(e.map(kindRank) == e.map(kindRank).sorted())
        let awards = e.filter { kindRank($0) == 0 }
        #expect(awards.map(\.id) == awards.map(\.id).sorted(), "same-kind ties keep ascending id")
        // Causal order within a day is visit -> new country -> award, so newest-first reverses it.
        #expect(kindRank(e[e.count - 1]) == 2 && kindRank(e[e.count - 2]) == 1)
        #expect(kindRank(e[0]) == 0)
        #expect(label(e[e.count - 1]) == "visited:us1" && label(e[e.count - 2]) == "country:US")
    }

    @Test func eventsAreNewestFirst() throws {
        let e = try build([A.visit("us1", day: 1), A.visit("fr1", day: 9), A.visit("us2", day: 5)], specs)
        #expect(e.map(\.date) == e.map(\.date).sorted(by: >))
        if case .award = e[0].kind {} else { Issue.record("newest event must be an award of the latest day, got \(label(e[0]))") }
        #expect(label(e[e.count - 1]) == "visited:us1", "oldest event is the first visit")
        #expect(e.first?.date == A.date(9) && e.last?.date == A.date(1))
    }

    @Test func oneVisitedEventPerDistinctPlaceAtTheEarliestDate() throws {
        let e = try build([A.visit("us1", day: 9), A.visit("us1", day: 2), A.visit("us1", day: nil, created: 5)], specs)
        let visited = e.filter { label($0).hasPrefix("visited:") }
        #expect(visited.count == 1)
        #expect(visited[0].date == A.date(2))
    }

    @Test func oneNewCountryEventPerPrimaryCountryAtItsFirstVisit() throws {
        let e = try build([A.visit("us2", day: 6), A.visit("us1", day: 4), A.visit("fr1", day: 8)], specs)
        let countries = e.filter { label($0).hasPrefix("country:") }
        #expect(Set(countries.map(label)) == ["country:US", "country:FR"])
        #expect(countries.count == 2)
        #expect(countries.first { label($0) == "country:US" }?.date == A.date(4))
        #expect(countries.first { label($0) == "country:FR" }?.date == A.date(8))
    }

    @Test func awardEventsCarryTheEarnedDateOfEachMedal() throws {
        let many = A.manyPlaces(5)
        let visits = (1...5).map { A.visit("p000\($0)", day: Double($0)) }
        let e = try build(visits, many)
        #expect(e.first { label($0) == "award:places.1" }?.date == A.date(1))
        #expect(e.first { label($0) == "award:places.5" }?.date == A.date(5))
        #expect(e.first { label($0) == "award:places.10" } == nil)
        #expect(e.filter { label($0).hasPrefix("visited:") }.count == 5)
    }

    @Test func undatedVisitsUseCreatedAtAndRetiredOrUnknownAreIgnored() throws {
        let e = try build([A.visit("us1", day: nil, created: 12), A.visit("gone", day: 1), A.visit("wd:nope", day: 1)], specs)
        #expect(labels(e).contains("visited:us1"))
        #expect(!labels(e).contains("visited:gone") && !labels(e).contains("visited:wd:nope"))
        #expect(e.allSatisfy { $0.date == A.date(12) })
    }

    @Test func editingADateMovesItsEvents() throws {
        var visits = [A.visit("us1", day: 2), A.visit("fr1", day: 3)]
        let before = try build(visits, specs)
        #expect(before.first { label($0) == "visited:us1" }?.date == A.date(2))
        visits[0].visitedAt = A.date(30)
        let after = try build(visits, specs)
        #expect(after.first { label($0) == "visited:us1" }?.date == A.date(30))
        #expect(after.first { label($0) == "country:US" }?.date == A.date(30))
        #expect(after.first { label($0) == "award:firsts.nationalParks" }?.date == A.date(30))
        #expect(after.first?.date == A.date(30))
        #expect(labels(before) == labels(after))
    }

    @Test func deletingAVisitRemovesItsEventsAndTheAwardsThatDependedOnIt() throws {
        let both = [A.visit("us1", day: 1), A.visit("fr1", day: 2)]
        let full = try build(both, specs)
        #expect(labels(full).isSuperset(of: ["visited:fr1", "country:FR", "award:continents.europe", "award:firsts.historicSites"]))
        let only = try build([both[0]], specs)
        #expect(labels(only).isDisjoint(with: ["visited:fr1", "country:FR", "award:continents.europe", "award:firsts.historicSites"]))
        #expect(try build([], specs).isEmpty)
    }

    @Test func homeCountrySelectsTheCountryOfAMultiCountryPlace() throws {
        let s = [A.Spec("niagara", ["CA", "US"])]
        #expect(labels(try build([A.visit("niagara", day: 1)], s, home: "US")).contains("country:US"))
        #expect(labels(try build([A.visit("niagara", day: 1)], s, home: "CA")).contains("country:CA"))
        #expect(!labels(try build([A.visit("niagara", day: 1)], s, home: "CA")).contains("country:US"))
    }

    @Test func placeWithoutCountryCodesHasNoCountryEvent() throws {
        let e = try build([A.visit("none", day: 1)], specs)
        #expect(labels(e).contains("visited:none"))
        #expect(!e.contains { label($0).hasPrefix("country:") })
    }

    @Test func journalIsDeterministicAndIndependentOfVisitOrder() throws {
        let visits = [A.visit("us1", day: 2), A.visit("fr1", day: 2), A.visit("us2", day: 2), A.visit("none", day: 5)]
        let first = try build(visits, specs, home: "US")
        #expect(first.map(label) == (try build(visits, specs, home: "US")).map(label))
        for _ in 0..<5 {
            #expect(first.map(label) == (try build(visits.shuffled(), specs, home: "US")).map(label))
            #expect(first.map(\.id) == (try build(visits.shuffled(), specs, home: "US")).map(\.id))
        }
        #expect(Set(first.map(\.id)).count == first.count)
    }
}
