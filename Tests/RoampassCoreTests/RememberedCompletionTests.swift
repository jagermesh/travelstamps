import Testing
import Foundation
@testable import RoampassCore

// Owner decision: COMPLETION medals (countries.all, continents.all, curiosity.all, interest.<raw>.all) are remembered once
// earned, so they never disappear when the catalog grows.
//
// Assumed Core API:
//   struct RememberedCompletion: Hashable, Sendable { let id: String; let date: Date }   (memberwise init(id:date:))
//   Awards.compute(visits:catalog:homeCountry:interests:hiddenBase:tips:remembered: [RememberedCompletion] = [])
//   ActivityJournal.build(visits:catalog:homeCountry:interests:hiddenBase:tips:remembered: [RememberedCompletion] = [])
//   Awards.newlyCompleted(visits:catalog:homeCountry:remembered:) -> [RememberedCompletion]
//       completion medals earned by computation whose id is NOT in `remembered`, with the computed date, sorted by id
//       (what the Store should persist).
//   RememberedCompletion.merged(_ a: [RememberedCompletion], _ b: [RememberedCompletion]) -> [RememberedCompletion]
//       union by id, earliest date wins, sorted by id, idempotent and commutative (iCloud sync merge).
struct RememberedCompletionTests {
    typealias A = AwardFixture
    typealias I = InterestFixture
    typealias X = AwardsExtendedTests

    private func rc(_ id: String, _ day: Double) -> RememberedCompletion { RememberedCompletion(id: id, date: A.date(day)) }

    private func compute(_ v: [Visit], _ c: Catalog, _ remembered: [RememberedCompletion] = [], home: String = "ZZ",
                         interests: Set<Interest> = [], hidden: Set<PlaceGroup> = [], tips: [TipRecord] = []) -> [AwardSeriesResult] {
        Awards.compute(visits: v, catalog: c, homeCountry: home, interests: interests, hiddenBase: hidden, tips: tips, remembered: remembered)
    }

    // MARK: Fixtures

    /// `total` tagged castles (t001...).
    private func castles(_ total: Int) throws -> Catalog {
        try I.catalog((1...total).map { I.place(String(format: "t%03d", $0), ["US"], "landmark", "x", feat: $0 % 2 == 0,
                                                 interests: [Interest.castles.rawValue]) } + [I.place("n1")])
    }

    private func castleVisits(_ n: Int, startDay: Double = 1) -> [Visit] {
        (1...n).map { X.visit(String(format: "t%03d", $0), day: startDay + Double($0 - 1)) }
    }

    private func continentCatalog(_ codes: [String]) throws -> Catalog {
        try I.catalog(codes.enumerated().map { I.place("k\($0.offset)", [$0.element]) })
    }

    /// One place per base group and one tagged place per interest.
    private func curiosityCatalog() throws -> (Catalog, [String]) {
        var specs = [I.place("g_nat", ["US"], "national", "x"), I.place("g_reg", ["US"], "regional", "x"),
                     I.place("g_pro", ["US"], "protected", "x"),
                     I.place("g_his", ["US"], "landmark", "castle"), I.place("g_lm", ["US"], "landmark", "tower")]
        var ids = ["g_nat", "g_reg", "g_pro", "g_his", "g_lm"]
        for i in Interest.awardInterests {
            specs.append(I.place("i_\(i.rawValue)", ["US"], "landmark", "x", feat: false, interests: [i.rawValue]))
            ids.append("i_\(i.rawValue)")
        }
        return (try I.catalog(specs), ids)
    }

    // MARK: (1) a remembered completion survives catalog growth

    @Test func aRememberedInterestCompletionIsEarnedEvenThoughTheCatalogGrew() throws {
        let c = try castles(12)                                   // grew from 10 to 12 tagged castles
        let v = castleVisits(10)
        let without = try X.interest(compute(v, c), .castles)
        #expect(!without.earned.contains { $0.id == "interest.castles.all" }, "premise: not complete by the current totals")
        let s = try X.interest(compute(v, c, [rc("interest.castles.all", 100)]), .castles)
        #expect(s.earned.map(\.id) == ["interest.castles.1", "interest.castles.5", "interest.castles.10", "interest.castles.all"])
        let all = try #require(s.earned.last)
        #expect(all.earnedAt == A.date(100) && all.isCompletion)
        #expect(s.next == nil, "no duplicate locked next for a remembered medal")
        #expect(s.earned.dropLast().map(\.earnedAt) == without.earned.map(\.earnedAt), "other medals keep their computed dates")
    }

    @Test func aRememberedCountriesCompletionSurvivesGrowth() throws {
        let c = try X.countryCatalog(5)
        let v = X.countryVisits(3)
        let s = try X.series(compute(v, c, [rc("countries.all", 50)]), .countries)
        #expect(s.earned.map(\.id) == ["countries.3", "countries.all"])
        #expect(s.earned.last?.earnedAt == A.date(50) && s.earned.last?.isCompletion == true && s.next == nil)
    }

    @Test func aRememberedContinentsCompletionSurvivesWithOnlySomeContinentsVisited() throws {
        let c = try continentCatalog(["EG", "JP"])
        let v = [X.visit("k0", day: 3), X.visit("k1", day: 4)]
        let s = try X.series(compute(v, c, [rc("continents.all", 60)]), .continents)
        #expect(s.earned.count == 3 && s.earned.last?.id == "continents.all")
        #expect(s.earned.last?.earnedAt == A.date(60) && s.earned.last?.isCompletion == true)
        #expect(s.earned.dropLast().allSatisfy { $0.id != "continents.all" && !$0.isCompletion })
        #expect(s.next == nil, "no locked continents.next next to a remembered continents.all")
    }

    @Test func aRememberedCuriosityCompletionSurvivesWithoutTheVisits() throws {
        let (c, ids) = try curiosityCatalog()
        let v = ids.prefix(5).enumerated().map { X.visit($0.element, day: Double($0.offset + 1)) }
        let s = try X.series(compute(v, c, [rc("curiosity.all", 77)]), .curiosity)
        #expect(s.earned.map(\.id) == ["curiosity.all"] && s.earned.first?.earnedAt == A.date(77) && s.earned.first?.isCompletion == true)
        #expect(s.next == nil, "no curiosity.next next to a remembered curiosity.all")
    }

    @Test func rememberedCompletionsWorkWithoutAnyVisits() throws {
        let c = try castles(12)
        let r = compute([], c, [rc("interest.castles.all", 9), rc("countries.all", 8)])
        #expect(try X.interest(r, .castles).earned.map(\.id) == ["interest.castles.all"])
        #expect(try X.series(r, .countries).earned.map(\.id) == ["countries.all"])
    }

    // MARK: (2) computed and not remembered

    @Test func aComputedCompletionKeepsItsComputedDateAndIsReportedAsNew() throws {
        let c = try castles(12)
        let v = castleVisits(12)
        let s = try X.interest(compute(v, c), .castles)
        #expect(s.earned.last?.id == "interest.castles.all" && s.earned.last?.earnedAt == A.date(12))
        let fresh = Awards.newlyCompleted(visits: v, catalog: c, homeCountry: "ZZ", remembered: [])
        #expect(fresh.contains(rc("interest.castles.all", 12)))
        #expect(fresh.map(\.id) == fresh.map(\.id).sorted(), "sorted by id")
        #expect(fresh.allSatisfy { $0.id == "countries.all" || $0.id == "continents.all" || $0.id == "curiosity.all"
                                   || ($0.id.hasPrefix("interest.") && $0.id.hasSuffix(".all")) })
    }

    @Test func newlyCompletedListsEveryEarnedCompletionNotYetRemembered() throws {
        let (c, ids) = try curiosityCatalog()
        let v = ids.enumerated().map { X.visit($0.element, day: Double($0.offset + 1)) }
        let all = Awards.newlyCompleted(visits: v, catalog: c, homeCountry: "ZZ", remembered: [])
        let expected = ["countries.all", "curiosity.all"] + Interest.awardInterests.map { "interest.\($0.rawValue).all" }
        #expect(all.map(\.id) == expected.sorted())
        let curiosity = try #require(all.first { $0.id == "curiosity.all" })
        #expect(curiosity.date == A.date(Double(ids.count)))
        // Remembering some of them removes exactly those.
        let some = [rc("curiosity.all", 1), rc("interest.caves.all", 1)]
        let rest = Awards.newlyCompleted(visits: v, catalog: c, homeCountry: "ZZ", remembered: some)
        #expect(rest.map(\.id) == expected.sorted().filter { $0 != "curiosity.all" && $0 != "interest.caves.all" })
    }

    @Test func nothingIsNewWhenNothingIsCompleteAndRememberedIdsAreNeverNew() throws {
        let c = try castles(12)
        // Five castles: only the one-country completion is earned (all places are in the US).
        #expect(Awards.newlyCompleted(visits: castleVisits(5), catalog: c, homeCountry: "ZZ", remembered: []).map(\.id) == ["countries.all"])
        #expect(Awards.newlyCompleted(visits: [], catalog: c, homeCountry: "ZZ", remembered: []).isEmpty)
        // A remembered medal that is also computed is not new, whichever date is earlier.
        for day in [1.0, 100.0] {
            let n = Awards.newlyCompleted(visits: castleVisits(12), catalog: c, homeCountry: "ZZ", remembered: [rc("interest.castles.all", day)])
            #expect(!n.contains { $0.id == "interest.castles.all" }, "remembered at day \(day)")
        }
    }

    // MARK: (3) the earlier date wins

    /// The computed date of `interest.castles.all` is day 12 (the 12th visit).
    @Test(arguments: [3.0, 5.0, 12.0, 30.0])
    func theEarlierOfRememberedAndComputedDateWins(_ remembered: Double) throws {
        let cat = try castles(12)
        let s = try X.interest(compute(castleVisits(12), cat, [rc("interest.castles.all", remembered)]), .castles)
        #expect(s.earned.last?.id == "interest.castles.all")
        #expect(s.earned.last?.earnedAt == A.date(min(remembered, 12)), "remembered \(remembered)")
    }

    @Test func duplicateRememberedEntriesOfOneIdUseTheEarliestDate() throws {
        let c = try castles(12)
        let list = [rc("interest.castles.all", 40), rc("interest.castles.all", 20), rc("interest.castles.all", 90)]
        let s = try X.interest(compute(castleVisits(10), c, list), .castles)
        #expect(s.earned.last?.earnedAt == A.date(20))
    }

    // MARK: (4) and (8) ignored safely

    @Test func unknownAndNonCompletionIdsAreIgnored() throws {
        let c = try castles(12)
        let v = castleVisits(10)
        let base = A.snapshot(compute(v, c))
        let junk = ["foo.all", "", "interest.nope.all", "places.5", "countries.5", "continents.europe", "continents.next",
                    "curiosity.next", "interest.castles.5", "interest.castles.10", "checkins.100", "firsts.nationalParks",
                    "supporter.trailCompanion", "interest.castles.all.extra", "Interest.castles.all", "interest.castles.ALL"]
        #expect(A.snapshot(compute(v, c, junk.map { rc($0, 1) })) == base)
        #expect(Awards.newlyCompleted(visits: v, catalog: c, homeCountry: "ZZ", remembered: junk.map { rc($0, 1) })
                == Awards.newlyCompleted(visits: v, catalog: c, homeCountry: "ZZ", remembered: []), "junk ids remember nothing")
    }

    @Test func aRememberedMedalThatNoLongerExistsInTheCatalogLeavesNoGhost() throws {
        // No tagged lighthouses (ALL = 0), no catalog countries at all: both medals cannot exist.
        let c = try I.catalog([I.place("only", ["US"], "national", "x")])
        let r = compute([], c, [rc("interest.lighthouses.all", 5)])
        let s = try X.interest(r, .lighthouses)
        #expect(s.earned.isEmpty && s.next == nil)
        #expect(A.snapshot(r) == A.snapshot(compute([], c)))
        // A catalog without places has no countries: countries.all cannot exist.
        let empty = try I.catalog([])
        let e = try X.series(compute([], empty, [rc("countries.all", 5)]), .countries)
        #expect(e.earned.isEmpty && e.next == nil)
    }

    // MARK: (5) position in the series and next logic

    @Test func aRememberedCompletionStaysLastWhateverItsDate() throws {
        let c = try castles(12)
        for day in [-50.0, 0.5, 5.0, 11.0, 5_000.0] {
            let s = try X.interest(compute(castleVisits(10), c, [rc("interest.castles.all", day)]), .castles)
            #expect(s.earned.last?.id == "interest.castles.all", "remembered at day \(day)")
            #expect(s.earned.map(\.id).filter { $0 == "interest.castles.all" }.count == 1)
            #expect(s.next == nil)
        }
    }

    @Test func aRememberedCompletionNeverHidesTheOtherLockedMedalsOfOtherSeries() throws {
        let c = try castles(12)
        let r = compute(castleVisits(10), c, [rc("interest.castles.all", 100)])
        for i in Interest.awardInterests where i != .castles {
            let s = try X.interest(r, i)
            #expect(s.earned.isEmpty)
        }
        #expect(try X.series(r, .places).next != nil)
        #expect(try X.series(r, .curiosity).next?.id == "curiosity.next")
    }

    @Test func aMedalEarnedByComputationNeverGetsALockedNextTwice() throws {
        let c = try castles(12)
        let s = try X.interest(compute(castleVisits(12), c, [rc("interest.castles.all", 50)]), .castles)
        #expect(s.earned.map(\.id).filter { $0 == "interest.castles.all" }.count == 1)
        #expect(s.next == nil)
    }

    // MARK: (6) journal

    @Test func theJournalEmitsRememberedCompletionsDatedByTheRememberedDate() throws {
        let c = try castles(12)
        let v = castleVisits(10)
        let before = ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ")
        #expect(!before.contains { $0.id == "award:interest.castles.all" })
        let events = ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ", remembered: [rc("interest.castles.all", 100)])
        let e = try #require(events.first { $0.id == "award:interest.castles.all" })
        #expect(e.date == A.date(100))
        #expect(events.map(\.date) == events.map(\.date).sorted(by: >), "still newest first")
        #expect(events.filter { $0.id != "award:interest.castles.all" }.map(\.id) == before.map(\.id))
    }

    @Test func aRememberedCompletionOnTheSameDayFollowsTheAwardFirstOrder() throws {
        let c = try castles(12)
        let v = castleVisits(10)
        let events = ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ", remembered: [rc("interest.castles.all", 7)])
        let ids = events.map(\.id)
        let award = try #require(ids.firstIndex(of: "award:interest.castles.all"))
        let visited = try #require(ids.firstIndex(of: "visited:t007"))
        #expect(award < visited, "awards come before visited places of the same day")
        // Same day as the other awards: ordered by id.
        let other = ids.indices.filter { ids[$0].hasPrefix("award:") && events[$0].date == A.date(7) }
        #expect(other.map { ids[$0] } == other.map { ids[$0] }.sorted())
    }

    @Test func theJournalKeepsTheEarlierDateOfRememberedAndComputed() throws {
        let c = try castles(12)
        let v = castleVisits(12)
        for (remembered, expected) in [(3.0, 3.0), (40.0, 12.0)] {
            let events = ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ", remembered: [rc("interest.castles.all", remembered)])
            #expect(events.first { $0.id == "award:interest.castles.all" }?.date == A.date(expected))
            #expect(events.filter { $0.id == "award:interest.castles.all" }.count == 1)
        }
    }

    @Test func theJournalIgnoresJunkRememberedIds() throws {
        let c = try castles(12)
        let v = castleVisits(10)
        let base = ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ")
        let junk = ["foo.all", "places.5", "interest.castles.5", "interest.nope.all", "continents.next"].map { rc($0, 3) }
        #expect(ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ", remembered: junk) == base)
    }

    // MARK: (7) independence, determinism, extreme dates

    @Test func rememberedCompletionsAreIndependentOfScopeHomeAndEnabledGroups() throws {
        let c = try castles(12)
        let v = castleVisits(10)
        let list = [rc("interest.castles.all", 100)]
        let reference = A.snapshot(compute(v, c, list))
        for home in ["US", "FR", "ZZ", ""] {
            for interests in [Set<Interest>(), [.castles], Set(Interest.allCases)] {
                for hidden in [Set<PlaceGroup>(), Set(PlaceGroup.baseGroups)] {
                    #expect(A.snapshot(compute(v, c, list, home: home, interests: interests, hidden: hidden)) == reference,
                            "\(home) \(interests) \(hidden)")
                }
            }
        }
        let j = ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ", remembered: list)
        for home in ["US", ""] {
            #expect(ActivityJournal.build(visits: v, catalog: c, homeCountry: home, interests: [.castles], remembered: list)
                        .filter { $0.id == "award:interest.castles.all" } == j.filter { $0.id == "award:interest.castles.all" })
        }
    }

    @Test func theOrderOfVisitsAndRememberedEntriesDoesNotMatter() throws {
        let c = try castles(12)
        let v = castleVisits(10)
        let list = [rc("interest.castles.all", 100), rc("countries.all", 30), rc("curiosity.all", 9), rc("interest.castles.all", 120)]
        let reference = A.snapshot(compute(v, c, list))
        for _ in 0..<5 {
            #expect(A.snapshot(compute(v.shuffled(), c, list.shuffled())) == reference)
        }
        #expect(ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ", remembered: list)
                == ActivityJournal.build(visits: v.reversed(), catalog: c, homeCountry: "ZZ", remembered: list.reversed()))
    }

    @Test func defaultParameterLeavesEveryExistingCallUnchanged() throws {
        let c = try castles(12)
        let v = castleVisits(12)
        #expect(Awards.compute(visits: v, catalog: c, homeCountry: "ZZ") == compute(v, c, []))
        #expect(ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ")
                == ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ", remembered: []))
    }

    @Test func distantDatesDoNotCrashAndKeepTheirValue() throws {
        let c = try castles(12)
        let past = RememberedCompletion(id: "interest.castles.all", date: .distantPast)
        let future = RememberedCompletion(id: "countries.all", date: .distantFuture)
        let r = compute(castleVisits(10), c, [past, future])
        #expect(try X.interest(r, .castles).earned.last?.earnedAt == .distantPast)
        // The visits complete countries.all too (one country, day 1): the earlier computed date beats distantFuture.
        #expect(try X.series(r, .countries).earned.last?.earnedAt == A.date(1))
        let events = ActivityJournal.build(visits: castleVisits(10), catalog: c, homeCountry: "ZZ", remembered: [past, future])
        #expect(events.first { $0.id == "award:interest.castles.all" }?.date == .distantPast)
        #expect(events.map(\.date) == events.map(\.date).sorted(by: >))
    }

    @Test func rememberedCompletionsDoNotTouchTheSupporterSeriesOrCheckIns() throws {
        let c = try castles(12)
        let tips = [TipRecord(id: "t", date: A.date(2), tierID: "x")]
        let a = compute(castleVisits(3), c, [], tips: tips)
        let b = compute(castleVisits(3), c, [rc("checkins.100", 1), rc("supporter.trailCompanion", 1)], tips: tips)
        #expect(A.snapshot(a) == A.snapshot(b))
    }

    // MARK: union merge for iCloud sync

    @Test func mergeTakesTheUnionByIdWithTheEarliestDateSortedById() {
        let a = [rc("interest.castles.all", 30), rc("countries.all", 5)]
        let b = [rc("interest.castles.all", 10), rc("curiosity.all", 50)]
        let m = RememberedCompletion.merged(a, b)
        #expect(m == [rc("countries.all", 5), rc("curiosity.all", 50), rc("interest.castles.all", 10)])
    }

    @Test func mergeIsIdempotentCommutativeAndHandlesEmptyAndDuplicates() {
        let a = [rc("x.all", 30), rc("a.all", 5), rc("x.all", 7)]
        let b = [rc("b.all", 9), rc("a.all", 1)]
        let m = RememberedCompletion.merged(a, b)
        #expect(m == [rc("a.all", 1), rc("b.all", 9), rc("x.all", 7)])
        #expect(RememberedCompletion.merged(b, a) == m)
        #expect(RememberedCompletion.merged(m, m) == m)
        #expect(RememberedCompletion.merged(m, a) == m && RememberedCompletion.merged(m, b) == m)
        #expect(RememberedCompletion.merged([], []).isEmpty)
        #expect(RememberedCompletion.merged(a, []) == [rc("a.all", 5), rc("x.all", 7)])
        #expect(RememberedCompletion.merged([], b) == [rc("a.all", 1), rc("b.all", 9)])
    }

    @Test func mergeHandlesDistantDatesAndIsAssociative() {
        let a = [RememberedCompletion(id: "p", date: .distantFuture)]
        let b = [RememberedCompletion(id: "p", date: .distantPast)]
        let c = [rc("q", 3)]
        #expect(RememberedCompletion.merged(a, b) == b)
        #expect(RememberedCompletion.merged(RememberedCompletion.merged(a, b), c)
                == RememberedCompletion.merged(a, RememberedCompletion.merged(b, c)))
    }
}
