import Testing
import Foundation
@testable import RoampassCore

// Assumed model change (additive, CloudKit compatible):
//   Core:  struct Visit { ...; var checkedInAt: Date? = nil }          // LAST memberwise parameter, defaulted
//   Store: VisitEntity { var checkedInAt: Date? = nil }                 // optional with a default, like visitedAt
//   VisitResolver.resolve keeps the EARLIEST non-nil checkedInAt of a duplicate group
//   ActivityEvent { let checkedIn: Bool }   // true only on .visited events whose (merged) visit has checkedInAt != nil; default false
struct CheckInVisitTests {
    typealias A = AwardFixture
    func t(_ s: Double) -> Date { Date(timeIntervalSince1970: s) }

    func visit(_ place: String, created: Double = 1, checkedIn: Double? = nil, visited: Double? = nil) -> Visit {
        Visit(id: UUID(), placeID: place, visitedAt: visited.map(t), note: "", inscription: "", stampSeed: 0,
              createdAt: t(created), updatedAt: t(created), checkedInAt: checkedIn.map(t))
    }

    // MARK: Model

    @Test func oldStyleConstructionLeavesCheckedInAtNil() {
        let v = Visit(id: UUID(), placeID: "a", visitedAt: nil, note: "", inscription: "", stampSeed: 0, createdAt: t(1), updatedAt: t(1))
        #expect(v.checkedInAt == nil)
        #expect(A.visit("a", day: 1).checkedInAt == nil)
        var w = v
        w.checkedInAt = t(9)
        #expect(w.checkedInAt == t(9) && w != v)
    }

    @Test func theStoredModelStaysCloudKitCompatible() throws {
        // VisitEntity belongs to the app target; pin its source: the new property is optional with a default.
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Roampass/Store/VisitEntity.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        #expect(source.contains("var checkedInAt: Date? = nil"))
        #expect(source.contains("checkedInAt = visit.checkedInAt"), "mapped from the Core value")
        #expect(source.contains("checkedInAt: checkedInAt"), "mapped back to the Core value")
        #expect(!source.contains("@Attribute(.unique)") && !source.contains("#Unique"), "no unique constraints with CloudKit")
        #expect(!source.contains("checkedInAt: Date,") && !source.contains("var checkedInAt: Date\n"))
    }

    // MARK: Resolver

    @Test func resolverKeepsTheEarliestNonNilCheckedInAt() {
        let a = visit("a", created: 1, checkedIn: nil)
        let b = visit("a", created: 2, checkedIn: 500)
        let c = visit("a", created: 3, checkedIn: 300)
        for order in [[a, b, c], [c, b, a], [b, a, c]] {
            let r = VisitResolver.resolve(order)
            #expect(r.count == 1 && r[0].checkedInAt == t(300))
            #expect(r[0].id == a.id, "the primary stays the earliest created")
        }
    }

    @Test func resolverKeepsNilWhenNoDuplicateWasCheckedIn() {
        #expect(VisitResolver.resolve([visit("a", created: 1), visit("a", created: 2)])[0].checkedInAt == nil)
        let single = visit("a", checkedIn: 7)
        #expect(VisitResolver.resolve([single]) == [single])
    }

    @Test func checkedInAtOfOnePlaceDoesNotLeakToAnother() {
        let r = VisitResolver.resolve([visit("a", checkedIn: 5), visit("b")])
        #expect(r.first { $0.placeID == "a" }?.checkedInAt == t(5))
        #expect(r.first { $0.placeID == "b" }?.checkedInAt == nil)
    }

    @Test func checkedInAtDoesNotChangeTheOtherMergedFields() {
        let a = Visit(id: UUID(), placeID: "a", visitedAt: t(50), note: "short", inscription: "", stampSeed: 3, createdAt: t(1), updatedAt: t(1))
        let b = Visit(id: UUID(), placeID: "a", visitedAt: t(40), note: "a longer note", inscription: "i", stampSeed: 4,
                      createdAt: t(2), updatedAt: t(2), checkedInAt: t(9))
        let r = VisitResolver.resolve([a, b])[0]
        #expect(r.visitedAt == t(40) && r.note == "a longer note" && r.inscription == "i" && r.stampSeed == 3 && r.checkedInAt == t(9))
        #expect(VisitResolver.duplicateIDs(in: [a, b]) == [b.id])
    }

    // MARK: Counts, awards and journal

    private func catalog() throws -> Catalog { try InterestFixture.catalog((1...6).map { InterestFixture.place("p\($0)") }) }

    @Test func awardsAndProgressIgnoreCheckInTimes() throws {
        let c = try catalog()
        let plain = (1...6).map { A.visit("p\($0)", day: Double($0)) }
        var checked = plain
        for i in checked.indices where i % 2 == 0 { checked[i].checkedInAt = t(Double(i) + 100) }
        // Check-ins only feed the check-in series; every other series is identical.
        let otherSeries: ([AwardSeriesResult]) -> [AwardSeriesResult] = { $0.filter { $0.series != .checkIns } }
        #expect(A.snapshot(otherSeries(Awards.compute(visits: plain, catalog: c, homeCountry: "US")))
                == A.snapshot(otherSeries(Awards.compute(visits: checked, catalog: c, homeCountry: "US"))))
        #expect(Progress.summary(catalog: c, visits: plain, scope: .global, homeCountry: "US")
                == Progress.summary(catalog: c, visits: checked, scope: .global, homeCountry: "US"))
        // The journal only gains the checkin:* events; everything else is identical.
        let jp = ActivityJournal.build(visits: plain, catalog: c, homeCountry: "US")
        let jc = ActivityJournal.build(visits: checked, catalog: c, homeCountry: "US")
        let rest = jc.filter { !$0.id.hasPrefix("checkin:") && !$0.id.hasPrefix("award:checkins.") }
        #expect(rest.map(\.id) == jp.map(\.id) && rest.map(\.date) == jp.map(\.date))
        let expected = checked.filter { $0.checkedInAt != nil }.map { "checkin:\($0.placeID)" }
        #expect(jc.filter { $0.id.hasPrefix("checkin:") }.map(\.id).sorted() == expected.sorted())
        #expect(jc.filter { $0.id.hasPrefix("award:checkins.") }.map(\.id) == ["award:checkins.1"], "three check-ins: the first check-in medal")
        #expect(jp.count + expected.count + 1 == jc.count)
    }

    // MARK: Journal: a separate "checked in" event
    // Assumed API: ActivityEvent.Kind gets `case checkedIn(placeID: String)`, event id "checkin:<place>".

    private func label(_ e: ActivityEvent) -> String {
        switch e.kind {
        case .visited(let id): return "visited:\(id)"
        case .newCountry(let code): return "country:\(code)"
        case .award(let id): return "award:\(id)"
        case .checkedIn(let id): return "checkin:\(id)"
        case .tip(let id): return "tip:\(id)"
        }
    }

    @Test func aCheckedInVisitProducesBothAVisitedAndACheckedInEvent() throws {
        let c = try catalog()
        var v = (1...4).map { A.visit("p\($0)", day: Double($0)) }
        v[1].checkedInAt = A.date(2)
        let events = ActivityJournal.build(visits: v, catalog: c, homeCountry: "US")
        let names = events.map(label)
        #expect(names.contains("visited:p2") && names.contains("checkin:p2"))
        #expect(names.filter { $0.hasPrefix("checkin:") } == ["checkin:p2"], "only the checked-in visit")
        #expect(names.filter { $0.hasPrefix("visited:") }.count == 4)
        #expect(Set(events.map(\.id)).count == events.count)
        #expect(events.first { $0.id == "checkin:p2" }?.id == "checkin:p2")
        // No marker on the visited event any more: it is identical with and without the check-in.
        let plain = ActivityJournal.build(visits: (1...4).map { A.visit("p\($0)", day: Double($0)) }, catalog: c, homeCountry: "US")
        #expect(events.filter { !label($0).hasPrefix("checkin:") && !$0.id.hasPrefix("award:checkins.") }.map(\.id) == plain.map(\.id))
    }

    @Test func aVisitWithoutCheckedInAtOnlyProducesTheVisitedEvent() throws {
        let events = ActivityJournal.build(visits: [A.visit("p1", day: 1)], catalog: try catalog(), homeCountry: "US")
        #expect(!events.contains { label($0).hasPrefix("checkin:") })
        #expect(events.contains { $0.id == "visited:p1" })
    }

    @Test func theCheckedInEventIsDatedByCheckedInAt() throws {
        let c = try catalog()
        var v = A.visit("p1", day: 3)
        v.checkedInAt = A.date(10)
        let events = ActivityJournal.build(visits: [v], catalog: c, homeCountry: "US")
        let visited = try #require(events.first { $0.id == "visited:p1" })
        let checkin = try #require(events.first { $0.id == "checkin:p1" })
        #expect(visited.date == A.date(3), "visited keeps the visit date")
        #expect(checkin.date == A.date(10))
        // The later check-in is above the visit in a newest-first list.
        let order = events.map(label)
        #expect(try #require(order.firstIndex(of: "checkin:p1")) < (try #require(order.firstIndex(of: "visited:p1"))))
    }

    @Test func sameDayOrderIsAwardCountryVisitedThenCheckedIn() throws {
        let c = try catalog()
        var v = A.visit("p1", day: 3)
        v.checkedInAt = A.date(3)
        let order = ActivityJournal.build(visits: [v], catalog: c, homeCountry: "US").map(label)
        #expect(order.last == "checkin:p1")
        let iVisited = try #require(order.firstIndex(of: "visited:p1")), iCountry = try #require(order.firstIndex(of: "country:US"))
        let iAward = try #require(order.firstIndex { $0.hasPrefix("award:") })
        #expect(iAward < iCountry && iCountry < iVisited && iVisited < order.count - 1)
    }

    @Test func sameDayCheckedInEventsTieBreakByPlaceId() throws {
        let c = try catalog()
        var a = A.visit("p3", day: 5), b = A.visit("p1", day: 5), d = A.visit("p2", day: 5)
        
        a.checkedInAt = A.date(5); b.checkedInAt = A.date(5); d.checkedInAt = A.date(5)
        for visits in [[a, b, d], [d, b, a]] {
            let order = ActivityJournal.build(visits: visits, catalog: c, homeCountry: "US").map(label)
            #expect(order.filter { $0.hasPrefix("checkin:") } == ["checkin:p1", "checkin:p2", "checkin:p3"])
            #expect(order.suffix(3) == ["checkin:p1", "checkin:p2", "checkin:p3"], "checked-in events come last of the day")
        }
    }

    @Test func anUndatedVisitStillGetsItsCheckedInEvent() throws {
        let c = try catalog()
        var v = A.visit("p1", day: nil, created: 12)
        v.checkedInAt = A.date(40)
        let events = ActivityJournal.build(visits: [v], catalog: c, homeCountry: "US")
        let visited = try #require(events.first { $0.id == "visited:p1" })
        #expect(visited.date == A.date(12), "undated handling is unchanged: created date")
        let checkin = try #require(events.first { $0.id == "checkin:p1" })
        #expect(checkin.date == A.date(40))
    }

    @Test func duplicateVisitsGiveOneCheckedInEventWithTheEarliestCheckIn() throws {
        let c = try catalog()
        var a = A.visit("p1", day: 5, created: 10), b = A.visit("p1", day: 6, created: 20)
        a.checkedInAt = A.date(30); b.checkedInAt = A.date(20)
        for order in [[a, b], [b, a]] {
            let events = ActivityJournal.build(visits: order, catalog: c, homeCountry: "US")
            let checkins = events.filter { $0.id == "checkin:p1" }
            #expect(checkins.count == 1)
            #expect(try #require(checkins.first).date == A.date(20))
            #expect(events.filter { $0.id == "visited:p1" }.count == 1)
        }
    }

    @Test func unknownAndRetiredPlacesGiveNoCheckedInEvents() throws {
        var unknown = A.visit("nope", day: 1)
        unknown.checkedInAt = A.date(1)
        #expect(ActivityJournal.build(visits: [unknown], catalog: try catalog(), homeCountry: "US").isEmpty)
        // A retired place with a check-in gives no visited, no checkin and no award event.
        let withRetired = try InterestFixture.catalog([InterestFixture.place("p1"), InterestFixture.place("r1", retired: true)])
        var retired = A.visit("r1", day: 2)
        retired.checkedInAt = A.date(3)
        var live = A.visit("p1", day: 4)
        live.checkedInAt = A.date(5)
        let events = ActivityJournal.build(visits: [retired, live], catalog: withRetired, homeCountry: "US")
        #expect(!events.contains { $0.id == "checkin:r1" || $0.id == "visited:r1" })
        #expect(events.contains { $0.id == "checkin:p1" })
        let checkInAwards = Awards.compute(visits: [retired], catalog: withRetired, homeCountry: "US").first { $0.series == .checkIns }
        #expect(checkInAwards?.earned.isEmpty == true)
    }

    @Test func checkedInEventsAreIndependentOfTheEnabledGroupsAndKeepNewestFirst() throws {
        let c = try catalog()
        var v = (1...4).map { A.visit("p\($0)", day: Double($0)) }
        v[0].checkedInAt = A.date(9); v[2].checkedInAt = A.date(2)
        let reference = ActivityJournal.build(visits: v, catalog: c, homeCountry: "US", interests: Set(Interest.allCases))
        for enabled in [Set<Interest>(), [.castles]] {
            for hidden in [Set<PlaceGroup>(), Set(PlaceGroup.baseGroups)] {
                #expect(ActivityJournal.build(visits: v, catalog: c, homeCountry: "US", interests: enabled, hiddenBase: hidden).map(\.id)
                        == reference.map(\.id))
            }
        }
        #expect(reference.map(\.date) == reference.map(\.date).sorted(by: >))
        #expect(reference.filter { $0.id.hasPrefix("checkin:") }.count == 2)
    }

    @Test func awardsAndCountsIgnoreTheCheckInEvent() throws {
        let c = try catalog()
        var v = (1...6).map { A.visit("p\($0)", day: Double($0)) }
        let plain = ActivityJournal.build(visits: v, catalog: c, homeCountry: "US").filter { !$0.id.hasPrefix("checkin:") }
        v[3].checkedInAt = A.date(50)
        let with = ActivityJournal.build(visits: v, catalog: c, homeCountry: "US")
            .filter { !$0.id.hasPrefix("checkin:") && !$0.id.hasPrefix("award:checkins.") }
        #expect(with.map(\.id) == plain.map(\.id) && with.map(\.date) == plain.map(\.date))
    }
}
