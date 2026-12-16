import Testing
import Foundation
@testable import RoampassCore

// The Awards screen gets a bottom "Archived" section for earned medals superseded by a higher medal of the same series.
// Pure view split in Core; nothing is stored, removed or renamed (`earned` stays as computed, the journal still lists every medal).
// Assumed Core API:
//   extension AwardSeriesResult {
//       var current: [Award]    // earned medals that stay in the main area, in `earned` order
//       var archived: [Award]   // earned medals superseded by a higher one of the same series, in `earned` order
//   }
//   extension Awards { static func archived(in results: [AwardSeriesResult]) -> [Award] }   // all archived medals, newest first;
//                                                                                          // same day: series order, then id
// Rules pinned here:
//  - Tiered series: places, checkIns, countries, interest.* (ids "<prefix>.<threshold>" plus a completion medal "<prefix>.all").
//    The highest earned medal (greatest progress.target; a completion medal is above every threshold) stays in `current`, every lower
//    earned medal is archived. The locked `next` medal is never archived.
//  - continents: the individual continent medals ("continents.europe", ...) are EQUAL tiers (not ordered by a threshold, like firsts),
//    so they are never archived by each other; only once "continents.all" (the completion, the top) is earned are they all archived.
//    (PRODUCT QUESTION for the coordinator: if the owner wants "most recent continent stays", change test continentsAreEqualTiers...)
//  - firsts, curiosity, supporter are never split; a series with a single earned medal has nothing archived.
struct ArchivedAwardsTests {
    typealias A = AwardFixture

    private func medal(_ id: String, _ series: AwardSeries, day: Double, target: Int, completion: Bool = false) -> Award {
        Award(id: id, series: series, earnedAt: A.date(day), progress: .init(current: target, target: target), isCompletion: completion)
    }
    private func locked(_ id: String, _ series: AwardSeries, current: Int, target: Int, completion: Bool = false) -> Award {
        Award(id: id, series: series, earnedAt: nil, progress: .init(current: current, target: target), isCompletion: completion)
    }
    private func ids(_ a: [Award]) -> [String] { a.map(\.id) }

    // MARK: Tiered series with 1, 2 and 3 earned tiers

    /// (series, id prefix, thresholds, completion id, interest)
    private static let tiered: [(AwardSeries, String, [Int], String)] = [
        (.places, "places", [1, 5, 10, 25], "places.all"), (.checkIns, "checkins", [1, 5, 10], "checkins.all"),
        (.countries, "countries", [3, 5, 10], "countries.all")
    ]

    @Test(arguments: [0, 1, 2])
    func theHighestTierStaysAndEveryLowerOneIsArchived(_ index: Int) {
        let (series, prefix, thresholds, _) = Self.tiered[index % Self.tiered.count]
        for tiers in 1...min(3, thresholds.count) {
            let earned = thresholds.prefix(tiers).enumerated().map { medal("\(prefix).\($1)", series, day: Double($0 + 1), target: $1) }
            let next = thresholds.count > tiers ? locked("\(prefix).\(thresholds[tiers])", series, current: thresholds[tiers - 1], target: thresholds[tiers]) : nil
            let r = AwardSeriesResult(series: series, earned: earned, next: next)
            #expect(ids(r.current) == [earned.last!.id], "\(series) with \(tiers) tiers")
            #expect(ids(r.archived) == ids(Array(earned.dropLast())), "\(series) with \(tiers) tiers")
            #expect(r.earned == earned && r.next == next, "the split is a view: earned and next are untouched")
        }
    }

    @Test func aSingleEarnedMedalHasNothingArchived() {
        let r = AwardSeriesResult(series: .places, earned: [medal("places.1", .places, day: 1, target: 1)],
                                  next: locked("places.5", .places, current: 1, target: 5))
        #expect(ids(r.current) == ["places.1"] && r.archived.isEmpty)
        let none = AwardSeriesResult(series: .places, earned: [], next: locked("places.1", .places, current: 0, target: 1))
        #expect(none.current.isEmpty && none.archived.isEmpty)
    }

    @Test func aCompletionMedalIsTheTopAndArchivesEveryThreshold() {
        let earned = [medal("countries.3", .countries, day: 1, target: 3), medal("countries.5", .countries, day: 2, target: 5),
                      medal("countries.all", .countries, day: 3, target: 7, completion: true)]
        let r = AwardSeriesResult(series: .countries, earned: earned, next: nil)
        #expect(ids(r.current) == ["countries.all"] && ids(r.archived) == ["countries.3", "countries.5"])
        // The completion wins even when its target is smaller than a threshold's (it cannot happen, but the rule is "completion is top")
        // and when `earned` is not in date order.
        let shuffled = AwardSeriesResult(series: .countries, earned: [earned[2], earned[0], earned[1]], next: nil)
        #expect(ids(shuffled.current) == ["countries.all"] && Set(ids(shuffled.archived)) == ["countries.3", "countries.5"])
    }

    @Test func theHighestIsDecidedByThresholdNotByListOrder() {
        let a = medal("places.5", .places, day: 2, target: 5), b = medal("places.25", .places, day: 4, target: 25), c = medal("places.10", .places, day: 3, target: 10)
        let r = AwardSeriesResult(series: .places, earned: [b, a, c], next: nil)
        #expect(ids(r.current) == ["places.25"] && Set(ids(r.archived)) == ["places.5", "places.10"])
    }

    @Test func interestSeriesAreTieredPerInterestWithTheirOwnCompletion() {
        var r = AwardSeriesResult(series: .interest, earned: [medal("interest.castles.1", .interest, day: 1, target: 1),
                                                              medal("interest.castles.5", .interest, day: 2, target: 5),
                                                              medal("interest.castles.all", .interest, day: 3, target: 12, completion: true)], next: nil)
        r.interest = .castles
        #expect(ids(r.current) == ["interest.castles.all"] && ids(r.archived) == ["interest.castles.1", "interest.castles.5"])
        var two = AwardSeriesResult(series: .interest, earned: [medal("interest.lakes.1", .interest, day: 1, target: 1),
                                                                medal("interest.lakes.5", .interest, day: 2, target: 5)],
                                    next: locked("interest.lakes.10", .interest, current: 5, target: 10))
        two.interest = .lakes
        #expect(ids(two.current) == ["interest.lakes.5"] && ids(two.archived) == ["interest.lakes.1"])
    }

    @Test func theLockedNextMedalIsNeverArchivedNorMovedIntoCurrent() {
        let next = locked("places.10", .places, current: 5, target: 10)
        let r = AwardSeriesResult(series: .places, earned: [medal("places.1", .places, day: 1, target: 1), medal("places.5", .places, day: 2, target: 5)], next: next)
        #expect(r.next == next && !r.current.contains(next) && !r.archived.contains(next))
        let lockedCompletion = locked("countries.all", .countries, current: 25, target: 50, completion: true)
        let s = AwardSeriesResult(series: .countries, earned: [medal("countries.3", .countries, day: 1, target: 3), medal("countries.5", .countries, day: 2, target: 5),
                                                               medal("countries.10", .countries, day: 3, target: 10)], next: lockedCompletion)
        #expect(ids(s.current) == ["countries.10"] && ids(s.archived) == ["countries.3", "countries.5"] && s.next == lockedCompletion)
    }

    // MARK: Continents, firsts, curiosity, supporter

    @Test func continentsAreEqualTiersUntilTheCompletionIsEarned() {
        let eu = medal("continents.europe", .continents, day: 1, target: 1), asia = medal("continents.asia", .continents, day: 2, target: 1)
        let some = AwardSeriesResult(series: .continents, earned: [eu, asia], next: locked("continents.next", .continents, current: 2, target: 6))
        #expect(some.current == [eu, asia] && some.archived.isEmpty)
        let all = medal("continents.all", .continents, day: 9, target: 6, completion: true)
        let done = AwardSeriesResult(series: .continents, earned: [eu, asia, all], next: nil)
        #expect(ids(done.current) == ["continents.all"] && ids(done.archived) == ["continents.europe", "continents.asia"])
    }

    @Test func firstsCuriosityAndSupporterAreNeverSplit() {
        let firsts = AwardSeriesResult(series: .firsts, earned: [medal("firsts.nationalParks", .firsts, day: 1, target: 1),
                                                                 medal("firsts.landmarks", .firsts, day: 2, target: 1),
                                                                 medal("firsts.historicSites", .firsts, day: 3, target: 1)], next: nil)
        #expect(firsts.current == firsts.earned && firsts.archived.isEmpty)
        let curiosity = AwardSeriesResult(series: .curiosity, earned: [medal("curiosity.all", .curiosity, day: 1, target: 22, completion: true)], next: nil)
        #expect(curiosity.current == curiosity.earned && curiosity.archived.isEmpty)
        let supporter = AwardSeriesResult(series: .supporter, earned: [medal(Awards.supporterID, .supporter, day: 1, target: 1)], next: nil)
        #expect(supporter.current == supporter.earned && supporter.archived.isEmpty)
    }

    // MARK: Whole-result view

    @Test func archivedMedalsAreListedNewestFirstThenBySeriesOrderThenId() {
        let results = [
            AwardSeriesResult(series: .places, earned: [medal("places.1", .places, day: 3, target: 1), medal("places.5", .places, day: 8, target: 5)], next: nil),
            AwardSeriesResult(series: .countries, earned: [medal("countries.3", .countries, day: 3, target: 3), medal("countries.5", .countries, day: 9, target: 5)], next: nil),
            AwardSeriesResult(series: .checkIns, earned: [medal("checkins.1", .checkIns, day: 1, target: 1), medal("checkins.5", .checkIns, day: 4, target: 5),
                                                          medal("checkins.10", .checkIns, day: 10, target: 10)], next: nil),
        ]
        // archived: places.1 (day 3), countries.3 (day 3), checkins.1 (day 1), checkins.5 (day 4)
        #expect(ids(Awards.archived(in: results)) == ["checkins.5", "places.1", "countries.3", "checkins.1"])
        // Same day and same series: by id.
        let sameDay = AwardSeriesResult(series: .places, earned: [medal("places.1", .places, day: 2, target: 1), medal("places.5", .places, day: 2, target: 5),
                                                                  medal("places.10", .places, day: 2, target: 10)], next: nil)
        #expect(ids(Awards.archived(in: [sameDay])) == ["places.1", "places.5"])
    }

    @Test func nothingSupersededMeansAnEmptyArchive() {
        #expect(Awards.archived(in: []).isEmpty)
        let r = [AwardSeriesResult(series: .places, earned: [medal("places.1", .places, day: 1, target: 1)], next: nil),
                 AwardSeriesResult(series: .firsts, earned: [medal("firsts.a", .firsts, day: 1, target: 1), medal("firsts.b", .firsts, day: 2, target: 1)], next: nil)]
        #expect(Awards.archived(in: r).isEmpty)
    }

    // MARK: Computed results (real compute path)

    private func catalog(_ n: Int) throws -> Catalog { try A.catalog(A.manyPlaces(n)) }

    @Test func theComputedPlacesSeriesSplitsAsDescribedAndEarnedIsUnchanged() throws {
        let c = try catalog(30)
        let v = (1...30).map { A.visit(String(format: "p%04d", $0), day: Double($0)) }
        let r = Awards.compute(visits: v, catalog: c, homeCountry: "US")
        let places = try A.series(r, .places)
        #expect(places.earned.map(\.id) == ["places.1", "places.5", "places.10", "places.25"])
        #expect(ids(places.current) == ["places.25"] && ids(places.archived) == ["places.1", "places.5", "places.10"])
        // Every medal of every series is still listed by the journal, whatever is archived.
        let events = ActivityJournal.build(visits: v, catalog: c, homeCountry: "US")
        // Collection medals are listed too (AwardCollectionsTests); the ladder medals must all be there.
        let journalAwards = Set(events.compactMap { e -> String? in if case .award(let id) = e.kind, !id.hasPrefix("collection.") { return id } else { return nil } })
        let allEarned = Set(r.flatMap(\.earned).map(\.id))
        #expect(journalAwards == allEarned, "journal awards \(journalAwards.subtracting(allEarned)) / \(allEarned.subtracting(journalAwards))")
        // Archived + current of each series is exactly its earned set.
        for s in r { #expect(Set(ids(s.current + s.archived)) == Set(ids(s.earned)) && s.current.count + s.archived.count == s.earned.count, "\(s.series)") }
    }

    @Test func aComputedSeriesWithOneMedalOrNoneArchivesNothing() throws {
        let c = try catalog(3)
        let r = Awards.compute(visits: [A.visit("p0001", day: 1)], catalog: c, homeCountry: "US")
        #expect(Awards.archived(in: r).isEmpty)
        #expect(Awards.archived(in: Awards.compute(visits: [], catalog: c, homeCountry: "US")).isEmpty)
    }
}
