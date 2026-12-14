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
        #expect(A.snapshot(Awards.compute(visits: plain, catalog: c, homeCountry: "US"))
                == A.snapshot(Awards.compute(visits: checked, catalog: c, homeCountry: "US")))
        #expect(Progress.summary(catalog: c, visits: plain, scope: .global, homeCountry: "US")
                == Progress.summary(catalog: c, visits: checked, scope: .global, homeCountry: "US"))
        #expect(ActivityJournal.build(visits: plain, catalog: c, homeCountry: "US").map(\.id)
                == ActivityJournal.build(visits: checked, catalog: c, homeCountry: "US").map(\.id))
        #expect(ActivityJournal.build(visits: plain, catalog: c, homeCountry: "US").map(\.date)
                == ActivityJournal.build(visits: checked, catalog: c, homeCountry: "US").map(\.date))
    }

    @Test func journalVisitedEventsCarryTheCheckedInFlag() throws {
        let c = try catalog()
        var v = (1...4).map { A.visit("p\($0)", day: Double($0)) }
        v[1].checkedInAt = t(77)
        let events = ActivityJournal.build(visits: v, catalog: c, homeCountry: "US")
        for e in events {
            if case .visited(let id) = e.kind { #expect(e.checkedIn == (id == "p2"), "\(id)") }
            else { #expect(!e.checkedIn, "only visited events can be checked in: \(e.id)") }
        }
        #expect(events.filter(\.checkedIn).count == 1)
    }

    @Test func journalFlagDefaultsToFalseAndEventIdsAreUnchanged() throws {
        let c = try catalog()
        let events = ActivityJournal.build(visits: [A.visit("p1", day: 1)], catalog: c, homeCountry: "US")
        #expect(events.allSatisfy { !$0.checkedIn })
        #expect(events.contains { $0.id == "visited:p1" })
        let manual = ActivityEvent(id: "visited:x", date: t(1), kind: .visited(placeID: "x"))
        #expect(manual.checkedIn == false)
    }

    @Test func journalFlagIsTrueWhenAnyDuplicateVisitWasCheckedIn() throws {
        let c = try catalog()
        let a = A.visit("p1", day: 5, created: 10)
        var b = A.visit("p1", day: 6, created: 20)
        b.checkedInAt = t(6)
        for order in [[a, b], [b, a]] {
            let e = try #require(ActivityJournal.build(visits: order, catalog: c, homeCountry: "US").first { $0.id == "visited:p1" })
            #expect(e.checkedIn)
            #expect(e.date == t(5) || e.date == A.date(5), "the earliest dated visit still dates the event")
        }
    }
}
