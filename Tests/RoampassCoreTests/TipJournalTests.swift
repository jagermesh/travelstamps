import Testing
import Foundation
@testable import RoampassCore

// Assumed Core API:
//   struct TipRecord: Hashable, Sendable { let id: String; let date: Date; let tierID: String
//                                          init(id: String, date: Date, tierID: String) }
//   ActivityJournal.build(visits:catalog:homeCountry:interests:hiddenBase:tips: [TipRecord] = []) -> [ActivityEvent]
//   ActivityEvent.Kind gains `case tip(id: String)`; event id is "tip:<id>"; `ActivityEvent.tierID: String?` (tip events only, nil otherwise)
//   ActivityJournal.isSupporter(_ tips: [TipRecord]) -> Bool
struct TipJournalTests {
    typealias A = AwardFixture
    static let tier = "com.jagermesh.roampass.tip.large"

    private func tip(_ id: String, day: Double, tier: String = TipJournalTests.tier) -> TipRecord {
        TipRecord(id: id, date: A.date(day), tierID: tier)
    }

    private func label(_ e: ActivityEvent) -> String {
        switch e.kind {
        case .visited(let id): return "visited:\(id)"
        case .newCountry(let code): return "country:\(code)"
        case .award(let id): return "award:\(id)"
        case .checkedIn(let id): return "checkin:\(id)"
        case .tip(let id): return "tip:\(id)"
        }
    }

    /// A tip also earns the supporter badge, whose award event is not part of what these tests are about.
    private func tipEvents(_ events: [ActivityEvent]) -> [ActivityEvent] { events.filter { $0.id.hasPrefix("tip:") } }

    private func catalog() throws -> Catalog { try InterestFixture.catalog((1...4).map { InterestFixture.place("p\($0)") }) }

    private func build(_ visits: [Visit], tips: [TipRecord], home: String = "US", interests: Set<Interest> = [],
                       hidden: Set<PlaceGroup> = []) throws -> [ActivityEvent] {
        ActivityJournal.build(visits: visits, catalog: try catalog(), homeCountry: home, interests: interests, hiddenBase: hidden, tips: tips)
    }

    // MARK: Basics

    @Test func aTipBecomesOneEventDatedByTheTipDate() throws {
        let all = try build([], tips: [tip("1000000001", day: 7)])
        #expect(all.map(label) == ["award:supporter.trailCompanion", "tip:1000000001"], "the badge comes first on the same day")
        let events = tipEvents(all)
        #expect(events.map(label) == ["tip:1000000001"])
        #expect(events[0].id == "tip:1000000001")
        #expect(events[0].date == A.date(7))
        #expect(events[0].tierID == Self.tier)
        if case .tip(let id) = events[0].kind { #expect(id == "1000000001") } else { Issue.record("expected a tip event") }
    }

    @Test func theSameTransactionTwiceGivesExactlyOneEvent() throws {
        let t = tip("42", day: 3)
        let events = try build([], tips: [t, t, tip("42", day: 3)])
        #expect(events.filter { $0.id == "tip:42" }.count == 1)
        #expect(events.count == 2, "one tip event and one badge event")
        // A replay with a different date or tier still counts once; the first one given wins.
        let replay = tipEvents(try build([], tips: [tip("42", day: 3), tip("42", day: 9, tier: "other")]))
        #expect(replay.count == 1 && replay[0].date == A.date(3) && replay[0].tierID == Self.tier)
        #expect(tipEvents(try build([], tips: [tip("a", day: 1), tip("b", day: 1)])).count == 2)
    }

    @Test func emptyTipsChangeNothingForExistingJournals() throws {
        let v = (1...4).map { A.visit("p\($0)", day: Double($0)) }
        let without = ActivityJournal.build(visits: v, catalog: try catalog(), homeCountry: "US")
        #expect(try build(v, tips: []) == without)
        #expect(!without.contains { label($0).hasPrefix("tip:") })
        #expect(try build([], tips: []).isEmpty)
    }

    // MARK: Independence

    @Test func tipsAreIndependentOfScopeHomeCountryAndEnabledGroups() throws {
        let v = (1...3).map { A.visit("p\($0)", day: Double($0)) }
        let tips = [tip("t1", day: 2), tip("t2", day: 10)]
        let reference = tipEvents(try build(v, tips: tips))
        #expect(reference.count == 2)
        for home in ["US", "FR", "ZZ", ""] {
            for interests in [Set<Interest>(), [.castles], Set(Interest.allCases)] {
                for hidden in [Set<PlaceGroup>(), Set(PlaceGroup.baseGroups)] {
                    let tipEvents = try build(v, tips: tips, home: home, interests: interests, hidden: hidden)
                        .filter { label($0).hasPrefix("tip:") }
                    #expect(tipEvents == reference, "\(home) \(interests) \(hidden)")
                }
            }
        }
        // And they do not disturb the other events.
        let others = try build(v, tips: tips).filter { !label($0).hasPrefix("tip:") && $0.id != "award:supporter.trailCompanion" }
        #expect(others == (try build(v, tips: [])))
    }

    // MARK: Order

    @Test func newestFirstAcrossAllKinds() throws {
        let v = [A.visit("p1", day: 1), A.visit("p2", day: 5)]
        let events = try build(v, tips: [tip("a", day: 3), tip("b", day: 8), tip("c", day: 0)])
        #expect(events.map(\.date) == events.map(\.date).sorted(by: >))
        let order = events.map(label)
        #expect(order.first == "tip:b")
        #expect(order.suffix(2) == ["award:supporter.trailCompanion", "tip:c"], "the badge is dated by the earliest tip, before it")
        let iA = try #require(order.firstIndex(of: "tip:a")), iV2 = try #require(order.firstIndex(of: "visited:p2"))
        let iV1 = try #require(order.firstIndex(of: "visited:p1"))
        #expect(iV2 < iA && iA < iV1)
    }

    @Test func sameDayOrderIsAwardCountryVisitedCheckedInThenTipThenId() throws {
        var v = A.visit("p1", day: 3)
        v.checkedInAt = A.date(3)
        let order = try build([v], tips: [tip("z", day: 3), tip("m", day: 3)]).map(label)
        #expect(order.suffix(3) == ["checkin:p1", "tip:m", "tip:z"])
        #expect(order.suffix(2) == ["tip:m", "tip:z"], "tips are last of the day, ordered by id")
        #expect(order.contains("award:supporter.trailCompanion"))
        let iAward = try #require(order.firstIndex { $0.hasPrefix("award:") }), iCountry = try #require(order.firstIndex(of: "country:US"))
        let iVisited = try #require(order.firstIndex(of: "visited:p1")), iCheck = try #require(order.firstIndex(of: "checkin:p1"))
        let iTip = try #require(order.firstIndex(of: "tip:m"))
        #expect(iAward < iCountry && iCountry < iVisited && iVisited < iCheck && iCheck < iTip)
    }

    @Test func equalTimestampsAreOrderedDeterministicallyById() throws {
        let tips = ["c", "a", "d", "b"].map { tip($0, day: 5) }
        for _ in 0..<5 {
            let order = try build([], tips: tips.shuffled()).map(label)
            #expect(order == ["award:supporter.trailCompanion", "tip:a", "tip:b", "tip:c", "tip:d"])
        }
    }

    @Test func distantDatesAreListedInThePlaceTheyBelongAndDoNotCrash() throws {
        let tips = [TipRecord(id: "future", date: .distantFuture, tierID: Self.tier), TipRecord(id: "past", date: .distantPast, tierID: Self.tier),
                    tip("mid", day: 4)]
        let events = try build([A.visit("p1", day: 2)], tips: tips)
        let order = events.map(label)
        #expect(order.first == "tip:future")
        #expect(order.suffix(2) == ["award:supporter.trailCompanion", "tip:past"])
        #expect(events.map(\.date) == events.map(\.date).sorted(by: >))
        #expect(order.contains("tip:mid") && order.contains("visited:p1"))
    }

    // MARK: Tips without visits, privacy, supporter

    @Test func aUserWithTipsAndNoVisitsGetsOnlyTipEvents() throws {
        let events = try build([], tips: [tip("a", day: 2), tip("b", day: 1)])
        #expect(!events.isEmpty)
        #expect(events.map(label) == ["tip:a", "award:supporter.trailCompanion", "tip:b"], "newest first; the badge is dated by the earliest tip (b)")
        // Only the tips and the supporter badge: no visit, country or other award events.
        #expect(tipEvents(events).map(label) == ["tip:a", "tip:b"])
        #expect(events.allSatisfy { if case .visited = $0.kind { return false } else { return true } })
    }

    @Test func theEventCarriesTheTierButNoMoneyOrPersonalData() throws {
        let events = try build([A.visit("p1", day: 1)], tips: [tip("t", day: 2)])
        let tipEvent = try #require(events.first { $0.id == "tip:t" })
        #expect(tipEvent.tierID == Self.tier)
        #expect(events.filter { $0.tierID != nil }.count == 1, "only tip events carry a tier")
        let names = Mirror(reflecting: tipEvent).children.compactMap(\.label).map { $0.lowercased() }
        for forbidden in ["price", "amount", "money", "currency", "cost", "name", "email", "user", "account"] {
            #expect(!names.contains { $0.contains(forbidden) }, "ActivityEvent must not carry '\(forbidden)': \(names)")
        }
        let recordNames = Mirror(reflecting: tip("x", day: 1)).children.compactMap(\.label)
        #expect(Set(recordNames) == ["id", "date", "tierID"])
    }

    @Test func isSupporterIsTrueWithAtLeastOneTip() {
        #expect(!ActivityJournal.isSupporter([]))
        #expect(ActivityJournal.isSupporter([tip("a", day: 1)]))
        #expect(ActivityJournal.isSupporter([tip("a", day: 1), tip("a", day: 1), tip("b", day: 2)]))
    }
}
