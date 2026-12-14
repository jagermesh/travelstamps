import Testing
import Foundation
@testable import RoampassCore

// Assumed Core API:
//   AwardSeries gains `case supporter` (LAST in allCases, raw value "supporter").
//   Awards.compute(visits:catalog:homeCountry:interests:hiddenBase:tips: [TipRecord] = []) and
//   Awards.compute(dated:interests:hiddenBase:tips: [TipRecord] = [])
//   With at least one distinct tip the result gets one extra AwardSeriesResult, appended after the interest series:
//     series .supporter, earned [Award(id: "supporter.trailCompanion", series: .supporter, earnedAt: earliest tip date,
//     progress 1/1)], next nil, interest nil. With no tips there is NO such series and no locked badge.
//   ActivityJournal.build(..., tips:) derives its award events from the same result, so "award:supporter.trailCompanion"
//   is dated by the earned date (existing award-event rules: awards first on a day).
struct SupporterAwardTests {
    typealias A = AwardFixture
    static let id = "supporter.trailCompanion"

    private func tip(_ id: String, day: Double, tier: String = "com.jagermesh.roampass.tip.large") -> TipRecord {
        TipRecord(id: id, date: A.date(day), tierID: tier)
    }

    private func catalog() throws -> Catalog { try InterestFixture.catalog((1...4).map { InterestFixture.place("p\($0)") }) }

    private func compute(_ visits: [Visit] = [], tips: [TipRecord], home: String = "US", interests: Set<Interest> = [],
                         hidden: Set<PlaceGroup> = []) throws -> [AwardSeriesResult] {
        Awards.compute(visits: visits, catalog: try catalog(), homeCountry: home, interests: interests, hiddenBase: hidden, tips: tips)
    }

    private func supporter(_ r: [AwardSeriesResult]) -> AwardSeriesResult? { r.first { $0.series == .supporter } }

    // MARK: Listed only when earned

    @Test func withoutTipsTheBadgeIsNotListedNotEvenLocked() throws {
        let v = [A.visit("p1", day: 1)]
        let r = try compute(v, tips: [])
        #expect(supporter(r) == nil)
        #expect(!r.contains { ($0.earned + ($0.next.map { [$0] } ?? [])).contains { $0.id.hasPrefix("supporter.") } })
        #expect(A.snapshot(r) == A.snapshot(Awards.compute(visits: v, catalog: try catalog(), homeCountry: "US")))
        #expect(supporter(try compute([], tips: [])) == nil, "also with no visits")
        #expect(AwardSeries.supporter.rawValue == "supporter")
    }

    @Test func anyTipEarnsExactlyOneBadgeWithoutNextOrCounts() throws {
        let r = try compute([], tips: [tip("a", day: 4)])
        let s = try #require(supporter(r))
        #expect(s.earned.map(\.id) == [Self.id])
        #expect(s.earned.first?.series == .supporter)
        #expect(s.earned.first?.earnedAt == A.date(4))
        #expect(s.earned.first?.progress == Award.Progress(current: 1, target: 1))
        #expect(s.next == nil, "no locked follow-up medal")
        #expect(s.interest == nil)
    }

    @Test func oneBadgeWhateverTheNumberOfTipsOrTiersDatedByTheEarliestTip() throws {
        let tips = [tip("c", day: 30, tier: "tier.huge"), tip("a", day: 9, tier: "tier.small"), tip("b", day: 12, tier: "tier.large"),
                    tip("d", day: 9, tier: "tier.medium")]
        for order in [tips, tips.reversed(), tips.shuffled()] {
            let s = try #require(supporter(try compute([], tips: Array(order))))
            #expect(s.earned.count == 1 && s.earned[0].id == Self.id && s.earned[0].earnedAt == A.date(9))
            #expect(s.earned[0].progress == Award.Progress(current: 1, target: 1), "no level, count or amount")
        }
        #expect(try compute([], tips: [tip("x", day: 1)]) == (try compute([], tips: [tip("y", day: 1, tier: "other")])),
                "the tier does not change the badge")
    }

    @Test func aDuplicateTipIdCountsOnce() throws {
        let t = tip("42", day: 3)
        let r = try compute([], tips: [t, t, tip("42", day: 3)])
        #expect(try #require(supporter(r)).earned.count == 1)
        let journal = ActivityJournal.build(visits: [], catalog: try catalog(), homeCountry: "US", tips: [t, t])
        #expect(journal.filter { $0.id == "award:\(Self.id)" }.count == 1)
        #expect(journal.filter { $0.id == "tip:42" }.count == 1)
    }

    // MARK: Independence and no side effects

    @Test func independentOfScopeHomeCountryAndEnabledGroups() throws {
        let v = [A.visit("p1", day: 2), A.visit("p2", day: 3)]
        let tips = [tip("a", day: 5)]
        let reference = A.snapshot(try compute(v, tips: tips, interests: Set(Interest.allCases)))
        for home in ["US", "FR", "ZZ", ""] {
            for interests in [Set<Interest>(), [.castles], Set(Interest.allCases)] {
                for hidden in [Set<PlaceGroup>(), Set(PlaceGroup.baseGroups)] {
                    #expect(A.snapshot(try compute(v, tips: tips, home: home, interests: interests, hidden: hidden)) == A.snapshot(try compute(v, tips: tips, home: home)),
                            "\(home) \(interests) \(hidden)")
                    #expect(supporter(try compute(v, tips: tips, home: home, interests: interests, hidden: hidden))?.earned.map(\.id) == [Self.id])
                }
            }
        }
        #expect(!reference.isEmpty)
    }

    @Test func otherSeriesAreUnchangedAndTheSupporterSeriesComesLast() throws {
        let v = (1...4).map { A.visit("p\($0)", day: Double($0)) }
        let without = try compute(v, tips: [])
        let with = try compute(v, tips: [tip("a", day: 1)])
        #expect(with.count == without.count + 1)
        #expect(with.last?.series == .supporter, "after the places, countries, continents, firsts and interest series")
        #expect(A.snapshot(Array(with.dropLast())) == A.snapshot(without))
        #expect(with.map(\.series).dropLast() == without.map(\.series)[...])
        // The visits' own progress is untouched: places still point at the next place threshold.
        #expect(try A.series(with, .places).next?.progress.current == 4)
    }

    @Test func theBadgeCarriesNoMoneyOrTierData() throws {
        let tier = "com.jagermesh.roampass.tip.large"
        let s = try #require(supporter(try compute([], tips: [tip("1000000007", day: 2, tier: tier)])))
        let award = try #require(s.earned.first)
        #expect(!award.id.contains(tier) && !award.id.contains("1000000007"))
        for names in [Mirror(reflecting: award).children.compactMap(\.label), Mirror(reflecting: s).children.compactMap(\.label)] {
            for forbidden in ["price", "amount", "money", "currency", "tier", "tip", "cost"] {
                #expect(!names.contains { $0.lowercased().contains(forbidden) }, "'\(forbidden)' in \(names)")
            }
        }
    }

    @Test func distantTipDatesDoNotCrash() throws {
        let past = try #require(supporter(try compute([], tips: [TipRecord(id: "p", date: .distantPast, tierID: "t"), tip("a", day: 1)])))
        #expect(past.earned.first?.earnedAt == .distantPast)
        let future = try #require(supporter(try compute([], tips: [TipRecord(id: "f", date: .distantFuture, tierID: "t")])))
        #expect(future.earned.first?.earnedAt == .distantFuture)
    }

    // MARK: Journal

    @Test func theJournalHasTheAwardEventDatedByTheEarnedDate() throws {
        let v = [A.visit("p1", day: 2)]
        let tips = [tip("late", day: 9), tip("early", day: 5)]
        let events = ActivityJournal.build(visits: v, catalog: try catalog(), homeCountry: "US", tips: tips)
        let award = try #require(events.first { $0.id == "award:\(Self.id)" })
        #expect(award.date == A.date(5))
        if case .award(let id) = award.kind { #expect(id == Self.id) } else { Issue.record("expected an award event") }
        #expect(events.map(\.date) == events.map(\.date).sorted(by: >))
        // Same day as the earliest tip event: the award comes before the tip (awards first).
        let order = events.map(\.id)
        #expect(try #require(order.firstIndex(of: "award:\(Self.id)")) < (try #require(order.firstIndex(of: "tip:early"))))
        // Without tips there is no such award event; other award events are unchanged.
        let none = ActivityJournal.build(visits: v, catalog: try catalog(), homeCountry: "US")
        #expect(!none.contains { $0.id.hasPrefix("award:supporter") })
        #expect(events.filter { !$0.id.hasPrefix("tip:") && !$0.id.hasPrefix("award:supporter") } == none)
    }

    @Test func aTipOnlyUserGetsTheBadgeAndTheTipInTheJournal() throws {
        let events = ActivityJournal.build(visits: [], catalog: try catalog(), homeCountry: "US", tips: [tip("a", day: 3)])
        #expect(events.map(\.id) == ["award:\(Self.id)", "tip:a"])
    }
}
