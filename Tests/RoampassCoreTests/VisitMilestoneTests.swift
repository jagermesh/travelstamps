import Testing
import Foundation
@testable import RoampassCore

struct VisitMilestoneTests {
    private func p(_ id: String, _ codes: [String] = ["US"], retired: Bool? = nil) -> String {
        TestFixtures.place(id, "Place \(id)", codes, "national", retired: retired)
    }

    private func cat(_ places: [String]) throws -> Catalog { try TestFixtures.catalog(places: places) }

    /// `n` US places with ids "us:1"..."us:n".
    private func usCatalog(_ n: Int, extra: [String] = []) throws -> Catalog {
        try cat((1...n).map { p("us:\($0)") } + extra)
    }

    private func ids(_ range: ClosedRange<Int>) -> Set<String> { Set(range.map { "us:\($0)" }) }

    // MARK: no event

    @Test func unknownPlaceGivesNoMilestones() throws {
        let c = try cat([p("a")])
        #expect(VisitMilestones.after(marking: "nope", visitedBefore: [], catalog: c, homeCountry: "ZZ").isEmpty)
    }

    @Test func retiredPlaceGivesNoMilestones() throws {
        let c = try cat([p("a", retired: true)])
        #expect(VisitMilestones.after(marking: "a", visitedBefore: [], catalog: c, homeCountry: "ZZ").isEmpty)
    }

    @Test func alreadyVisitedPlaceGivesNoMilestones() throws {
        let c = try cat([p("a"), p("b", ["FR"])])
        #expect(VisitMilestones.after(marking: "a", visitedBefore: ["a"], catalog: c, homeCountry: "ZZ").isEmpty)
        #expect(VisitMilestones.after(marking: "b", visitedBefore: ["a", "b"], catalog: c, homeCountry: "ZZ").isEmpty)
    }

    // MARK: first stamp and countries

    @Test func firstPlaceEverEmitsFirstStampThenNewCountryOrdinalOne() throws {
        let c = try cat([p("a", ["CH"])])
        #expect(VisitMilestones.after(marking: "a", visitedBefore: [], catalog: c, homeCountry: "ZZ")
                == [.firstStampEver, .newCountry(code: "CH", ordinal: 1)])
    }

    @Test func secondPlaceInSameCountryGivesNothing() throws {
        let c = try cat([p("a"), p("b")])
        #expect(VisitMilestones.after(marking: "b", visitedBefore: ["a"], catalog: c, homeCountry: "ZZ").isEmpty)
    }

    @Test func newCountryOrdinalTwoAndThree() throws {
        let c = try cat([p("a", ["US"]), p("b", ["FR"]), p("c", ["JP"]), p("d", ["FR"])])
        #expect(VisitMilestones.after(marking: "b", visitedBefore: ["a"], catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "FR", ordinal: 2)])
        #expect(VisitMilestones.after(marking: "c", visitedBefore: ["a", "b"], catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "JP", ordinal: 3)])
        // A further place in an already visited country is not a new country.
        #expect(VisitMilestones.after(marking: "d", visitedBefore: ["a", "b", "c"], catalog: c, homeCountry: "ZZ").isEmpty)
    }

    @Test func ordinalCountsDistinctCountriesNotPlaces() throws {
        let c = try cat([p("a", ["US"]), p("b", ["US"]), p("c", ["US"]), p("d", ["DE"])])
        #expect(VisitMilestones.after(marking: "d", visitedBefore: ["a", "b", "c"], catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "DE", ordinal: 2)])
    }

    // MARK: multi-country rules

    @Test func multiCountryMarkedPlaceUsesItsFirstCodeForNewCountry() throws {
        let c = try cat([p("fr1", ["FR"]), p("mb", ["CH", "FR"])])
        // First code CH is not covered by a FR-only history: new country CH, ordinal 2.
        #expect(VisitMilestones.after(marking: "mb", visitedBefore: ["fr1"], catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "CH", ordinal: 2)])
    }

    @Test func secondCodeOfAVisitedMultiCountryPlaceDoesNotCoverThatCountry() throws {
        let c = try cat([p("mb", ["CH", "FR"]), p("fr1", ["FR"])])
        // Owner decision: a visited place covers only its primary country (CH for home ZZ), like the passport page.
        #expect(VisitMilestones.after(marking: "fr1", visitedBefore: ["mb"], catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "FR", ordinal: 2)])
        // With home FR the visited place's primary is FR, so a later FR place is not new.
        #expect(VisitMilestones.after(marking: "fr1", visitedBefore: ["mb"], catalog: c, homeCountry: "FR").isEmpty)
    }

    @Test func multiCountryMarkedPlaceWithCoveredFirstCodeIsNotNew() throws {
        let c = try cat([p("fr1", ["FR"]), p("mb", ["FR", "CH"])])
        #expect(VisitMilestones.after(marking: "mb", visitedBefore: ["fr1"], catalog: c, homeCountry: "ZZ").isEmpty)
    }

    @Test func newCountryOrdinalCountsDistinctFirstCodesLikeThePassport() throws {
        // Owner decision: the ordinal counts distinct FIRST country codes of visited places (as passport pages
        // do), so the second code FR of the visited CH/FR place adds nothing: firsts {CH} + DE = ordinal 2.
        let c = try cat([p("mb", ["CH", "FR"]), p("de1", ["DE"])])
        #expect(VisitMilestones.after(marking: "de1", visitedBefore: ["mb"], catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "DE", ordinal: 2)])
    }

    @Test func firstEverMultiCountryPlaceReportsFirstCode() throws {
        let c = try cat([p("mb", ["CH", "FR"])])
        #expect(VisitMilestones.after(marking: "mb", visitedBefore: [], catalog: c, homeCountry: "ZZ")
                == [.firstStampEver, .newCountry(code: "CH", ordinal: 1)])
    }

    // MARK: place count thresholds

    @Test func everyThresholdEmitsPlaceCountOnlyAtThatCount() throws {
        let c = try usCatalog(1001)
        for t in [5, 10, 25, 50, 100, 250, 500, 1000] {
            #expect(VisitMilestones.after(marking: "us:\(t)", visitedBefore: ids(1...(t - 1)), catalog: c, homeCountry: "ZZ")
                    == [.placeCount(t)], "threshold \(t)")
            #expect(VisitMilestones.after(marking: "us:\(t + 1)", visitedBefore: ids(1...t), catalog: c, homeCountry: "ZZ").isEmpty,
                    "just above \(t)")
        }
    }

    @Test func countsAroundThresholdsGiveNothing() throws {
        let c = try usCatalog(1001)
        for n in [2, 3, 4, 6, 9, 11, 24, 26, 49, 51, 99, 101, 249, 251, 499, 501, 999, 1001] {
            #expect(VisitMilestones.after(marking: "us:\(n)", visitedBefore: ids(1...(n - 1)), catalog: c, homeCountry: "ZZ").isEmpty,
                    "count \(n)")
        }
    }

    @Test func oneIsFirstStampNotPlaceCount() throws {
        let c = try usCatalog(1)
        let r = VisitMilestones.after(marking: "us:1", visitedBefore: [], catalog: c, homeCountry: "ZZ")
        #expect(!r.contains(.placeCount(1)))
        #expect(r.contains(.firstStampEver))
    }

    @Test func newCountryComesBeforePlaceCountAndNothingElseIsEmitted() throws {
        // firstStampEver (count 0) and placeCount (>= 5) can never meet, so the longest list is
        // newCountry then placeCount.
        let c = try cat((1...9).map { p("us:\($0)") } + [p("jp:1", ["JP"]), p("de:1", ["DE"])])
        #expect(VisitMilestones.after(marking: "de:1", visitedBefore: ids(1...4), catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "DE", ordinal: 2), .placeCount(5)])
        #expect(VisitMilestones.after(marking: "jp:1", visitedBefore: ids(1...9), catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "JP", ordinal: 2), .placeCount(10)])
    }

    @Test func multiCountryFirstPlaceEmitsEachEventOnceWithoutSecondCodeCountry() throws {
        let c = try cat([p("a", ["CH", "FR"])])
        let r = VisitMilestones.after(marking: "a", visitedBefore: [], catalog: c, homeCountry: "ZZ")
        #expect(r == [.firstStampEver, .newCountry(code: "CH", ordinal: 1)])
        #expect(!r.contains(.newCountry(code: "FR", ordinal: 2)))
    }

    @Test func placeWithoutCountryCodesGivesNoNewCountryButThresholdsStillApply() throws {
        let c = try cat((1...4).map { p("us:\($0)") } + [p("none", [])])
        #expect(VisitMilestones.after(marking: "none", visitedBefore: ids(1...4), catalog: c, homeCountry: "ZZ") == [.placeCount(5)])
        let solo = try cat([p("none", [])])
        #expect(VisitMilestones.after(marking: "none", visitedBefore: [], catalog: solo, homeCountry: "ZZ") == [.firstStampEver])
    }

    // MARK: ignored ids in visitedBefore

    @Test func unknownAndRetiredIdsInVisitedBeforeDoNotCountTowardsThresholds() throws {
        // 3 real + 2 retired + 2 unknown before; marking the 4th real place is count 4, not 5 or 9.
        let places = (1...4).map { p("us:\($0)") } + [p("old1", retired: true), p("old2", retired: true)]
        let c = try cat(places)
        let before: Set<String> = ["us:1", "us:2", "us:3", "old1", "old2", "ghost1", "ghost2"]
        #expect(VisitMilestones.after(marking: "us:4", visitedBefore: before, catalog: c, homeCountry: "ZZ").isEmpty)
    }

    @Test func ignoredIdsDoNotPreventReachingThreshold() throws {
        let places = (1...5).map { p("us:\($0)") } + [p("old1", retired: true)]
        let c = try cat(places)
        let before: Set<String> = ["us:1", "us:2", "us:3", "us:4", "old1", "ghost"]
        #expect(VisitMilestones.after(marking: "us:5", visitedBefore: before, catalog: c, homeCountry: "ZZ") == [.placeCount(5)])
    }

    @Test func onlyIgnoredIdsBeforeMeansFirstStampEver() throws {
        let c = try cat([p("a", ["CH"]), p("old", ["CH"], retired: true)])
        #expect(VisitMilestones.after(marking: "a", visitedBefore: ["old", "ghost"], catalog: c, homeCountry: "ZZ")
                == [.firstStampEver, .newCountry(code: "CH", ordinal: 1)])
    }

    @Test func retiredVisitedPlaceDoesNotCoverItsCountry() throws {
        let c = try cat([p("old", ["FR"], retired: true), p("a", ["FR"]), p("us1", ["US"])])
        #expect(VisitMilestones.after(marking: "a", visitedBefore: ["us1", "old"], catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "FR", ordinal: 2)])
    }
}
