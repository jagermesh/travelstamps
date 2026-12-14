import Testing
import Foundation
@testable import RoampassCore

struct PassportPagesTests {
    typealias F = TestFixtures

    func visit(_ place: String, day: Double? = nil) -> Visit {
        Visit(id: UUID(), placeID: place, visitedAt: day.map { Date(timeIntervalSince1970: $0 * 86_400) },
              note: "", inscription: "", stampSeed: 0,
              createdAt: Date(timeIntervalSince1970: 1), updatedAt: Date(timeIntervalSince1970: 1))
    }

    /// Generic place named after its id so ordering by name equals ordering by id unless overridden.
    func p(_ id: String, _ codes: [String], name: String? = nil, retired: Bool? = nil) -> String {
        F.place(id, name ?? id, codes, "national", retired: retired)
    }

    func catalog(_ extra: [String] = []) throws -> Catalog {
        var places = (1...14).map { p("u\($0)", ["US"]) }
        places += (1...3).map { p("c\($0)", ["CH"]) }
        places += (1...3).map { p("f\($0)", ["FR"]) }
        places.append(p("a1", ["AQ"]))
        return try F.catalog(places: places + extra)
    }

    /// Five distinct US places, enough to unlock.
    func fiveUS(startDay: Double = 1) -> [Visit] {
        (1...5).map { visit("u\($0)", day: startDay + Double($0)) }
    }

    @Test func emptyVisitsAreLockedWithOneRemaining() throws {
        let b = PassportPages.build(visits: [], catalog: try catalog(), homeCountry: "ZZ")
        #expect(!b.isUnlocked)
        #expect(b.visitedCount == 0)
        #expect(b.remainingToUnlock == 1)
        #expect(b.pages == [])
    }

    @Test func singleVisitUnlocksTheBookletWithOnePage() throws {
        let b = PassportPages.build(visits: [visit("c1", day: 3)], catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.isUnlocked)
        #expect(b.visitedCount == 1)
        #expect(b.remainingToUnlock == 0)
        #expect(b.pages.count == 1)
        #expect(b.pages.first?.countryCode == "CH")
        #expect(b.pages.first?.indexInCountry == 1)
        #expect(b.pages.first?.countInCountry == 1)
        #expect(b.pages.first?.placeIDs == ["c1"])
    }

    @Test func unlockStateFollowsTheThresholdForEveryVisitCount() throws {
        let cat = try catalog()
        let t = PassportPages.unlockThreshold
        for n in 0...(t + 4) {
            let b = PassportPages.build(visits: (0..<n).map { visit("u\($0 + 1)", day: Double($0 + 1)) }, catalog: cat, homeCountry: "ZZ")
            #expect(b.visitedCount == n, "n=\(n)")
            #expect(b.isUnlocked == (n >= t), "n=\(n)")
            #expect(b.remainingToUnlock == max(0, t - n), "n=\(n)")
            #expect(b.pages.flatMap(\.placeIDs) == (0..<(n >= t ? n : 0)).map { "u\($0 + 1)" }, "n=\(n)")
        }
    }

    @Test func fiveVisitedPlacesShowOnOnePage() throws {
        let b = PassportPages.build(visits: fiveUS(), catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.isUnlocked)
        #expect(b.visitedCount == 5)
        #expect(b.remainingToUnlock == 0)
        #expect(b.pages.count == 1)
        #expect(b.pages[0].placeIDs == ["u1", "u2", "u3", "u4", "u5"])
    }

    @Test func remainingNeverGoesNegative() throws {
        let b = PassportPages.build(visits: (1...8).map { visit("u\($0)", day: Double($0)) }, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.visitedCount == 8)
        #expect(b.remainingToUnlock == 0)
    }

    @Test func pagesAreOrderedByFirstVisitToTheCountry() throws {
        // US first visited on day 3, CH day 1, FR day 2, AQ day 9.
        let visits = [visit("u1", day: 3), visit("u2", day: 30), visit("f1", day: 2),
                      visit("c1", day: 1), visit("a1", day: 9)]
        let b = PassportPages.build(visits: visits, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.pages.map(\.countryCode) == ["CH", "FR", "US", "AQ"])
    }

    @Test func countryOrderUsesEarliestVisitNotListOrderOrLatest() throws {
        // CH has a late and an early visit; early one decides. FR visited between.
        let visits = [visit("c1", day: 50), visit("f1", day: 10), visit("c2", day: 5),
                      visit("u1", day: 60), visit("u2", day: 61)]
        let b = PassportPages.build(visits: visits, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.pages.map(\.countryCode) == ["CH", "FR", "US"])
        #expect(b.pages[0].placeIDs == ["c2", "c1"])
    }

    @Test func countriesWithSameFirstVisitDateTieByCountryCode() throws {
        let visits = [visit("u1", day: 4), visit("a1", day: 4), visit("c1", day: 4),
                      visit("f1", day: 4), visit("u2", day: 8)]
        let b = PassportPages.build(visits: visits, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.pages.map(\.countryCode) == ["AQ", "CH", "FR", "US"])
    }

    @Test func stampsWithinPageAreOrderedByVisitDate() throws {
        let visits = [visit("u3", day: 30), visit("u1", day: 20), visit("u2", day: 10),
                      visit("u5", day: 40), visit("u4", day: 25)]
        let b = PassportPages.build(visits: visits, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.pages[0].placeIDs == ["u2", "u1", "u4", "u3", "u5"])
    }

    @Test func sameDateTiesBreakByNameThenId() throws {
        // Names deliberately disagree with ids: z-id has the alphabetically first name.
        let cat = try F.catalog(places: [
            p("z1", ["US"], name: "Alpha"), p("a1", ["US"], name: "Beta"),
            p("b2", ["US"], name: "Gamma"), p("b1", ["US"], name: "Gamma"),
            p("m1", ["US"], name: "Delta"),
        ])
        let visits = ["z1", "a1", "b2", "b1", "m1"].map { visit($0, day: 7) }
        let b = PassportPages.build(visits: visits, catalog: cat, homeCountry: "ZZ")
        #expect(b.pages[0].placeIDs == ["z1", "a1", "m1", "b1", "b2"])
    }

    @Test func sevenStampsOfOneCountrySplitIntoSixAndOne() throws {
        let b = PassportPages.build(visits: (1...7).map { visit("u\($0)", day: Double($0)) }, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.pages.count == 2)
        #expect(b.pages.map(\.indexInCountry) == [1, 2])
        #expect(b.pages.map(\.countInCountry) == [2, 2])
        #expect(b.pages.map(\.countryCode) == ["US", "US"])
        #expect(b.pages[0].placeIDs == (1...6).map { "u\($0)" })
        #expect(b.pages[1].placeIDs == ["u7"])
    }

    @Test func exactlySixStampsFitOnOnePage() throws {
        let b = PassportPages.build(visits: (1...6).map { visit("u\($0)", day: Double($0)) }, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.pages.count == 1)
        #expect(b.pages[0].indexInCountry == 1)
        #expect(b.pages[0].countInCountry == 1)
        #expect(b.pages[0].placeIDs.count == 6)
    }

    @Test func fourteenStampsMakeThreePagesAndNeverExceedSix() throws {
        let b = PassportPages.build(visits: (1...14).map { visit("u\($0)", day: Double($0)) }, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.pages.map(\.placeIDs.count) == [6, 6, 2])
        #expect(b.pages.map(\.indexInCountry) == [1, 2, 3])
        #expect(b.pages.allSatisfy { $0.countInCountry == 3 })
        #expect(b.pages.flatMap(\.placeIDs) == (1...14).map { "u\($0)" })
    }

    @Test func continuationPagesStayTogetherBeforeNextCountry() throws {
        // US first visited day 1 (7 stamps), CH day 2 (1 stamp): US pages then CH.
        let visits = (1...7).map { visit("u\($0)", day: Double($0)) } + [visit("c1", day: 2)]
        let b = PassportPages.build(visits: visits, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.pages.map(\.countryCode) == ["US", "US", "CH"])
        #expect(b.pages[2].indexInCountry == 1)
        #expect(b.pages[2].countInCountry == 1)
    }

    @Test func multiCountryPlaceGoesOnFirstCountryPage() throws {
        let cat = try catalog([p("mb", ["CH", "FR"]), p("rv", ["FR", "CH"])])
        let visits = [visit("mb", day: 1), visit("rv", day: 2), visit("c1", day: 3),
                      visit("f1", day: 4), visit("u1", day: 5)]
        let b = PassportPages.build(visits: visits, catalog: cat, homeCountry: "ZZ")
        let ch = b.pages.first { $0.countryCode == "CH" }
        let fr = b.pages.first { $0.countryCode == "FR" }
        #expect(ch?.placeIDs == ["mb", "c1"])
        #expect(fr?.placeIDs == ["rv", "f1"])
        #expect(b.pages.count == 3)
        let all: [String] = b.pages.flatMap { $0.placeIDs }
        #expect(all.count == 5)
        #expect(Set(all).count == 5)
    }

    @Test func retiredAndUnknownPlacesAreIgnored() throws {
        let cat = try catalog([p("gone", ["US"], retired: true)])
        let visits = fiveUS() + [visit("gone", day: 0), visit("wd:nope", day: 0)]
        let b = PassportPages.build(visits: visits, catalog: cat, homeCountry: "ZZ")
        #expect(b.visitedCount == 5)
        #expect(b.pages.flatMap(\.placeIDs) == ["u1", "u2", "u3", "u4", "u5"])
    }

    @Test func retiredAndUnknownVisitsAloneKeepItLockedWithOneRemaining() throws {
        let cat = try catalog([p("gone", ["US"], retired: true)])
        let b = PassportPages.build(visits: [visit("gone", day: 1), visit("wd:nope", day: 1)], catalog: cat, homeCountry: "ZZ")
        #expect(!b.isUnlocked)
        #expect(b.visitedCount == 0)
        #expect(b.remainingToUnlock == 1)
        #expect(b.pages == [])
    }

    @Test func retiredVisitAloneKeepsItLocked() throws {
        let cat = try catalog([p("gone", ["US"], retired: true)])
        let b = PassportPages.build(visits: [visit("gone", day: 1)], catalog: cat, homeCountry: "ZZ")
        #expect(!b.isUnlocked)
        #expect(b.remainingToUnlock == 1)
        #expect(b.pages == [])
    }

    @Test func unknownVisitAloneKeepsItLocked() throws {
        let b = PassportPages.build(visits: [visit("wd:nope", day: 1)], catalog: try catalog(), homeCountry: "ZZ")
        #expect(!b.isUnlocked)
        #expect(b.visitedCount == 0)
        #expect(b.remainingToUnlock == 1)
        #expect(b.pages == [])
    }

    @Test func retiredOnlyVisitDoesNotCreateCountryPage() throws {
        let cat = try catalog([p("gone", ["CH"], retired: true)])
        let visits = fiveUS(startDay: 10) + [visit("gone", day: 1)]
        let b = PassportPages.build(visits: visits, catalog: cat, homeCountry: "ZZ")
        #expect(b.pages.map(\.countryCode) == ["US"])
    }

    @Test func undatedVisitsSortAfterDatedOnSamePage() throws {
        let visits = [visit("u1"), visit("u2", day: 50), visit("u3"), visit("u4", day: 40), visit("u5", day: 60)]
        let b = PassportPages.build(visits: visits, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.pages[0].placeIDs == ["u4", "u2", "u5", "u1", "u3"])
    }

    @Test func undatedVisitsDoNotMakeCountryPageEarlierThanDatedCountry() throws {
        // CH has a dated visit on day 5; US has dated visit day 9 plus undated ones.
        let visits = [visit("c1", day: 5), visit("u1", day: 9), visit("u2"), visit("u3"), visit("u4")]
        let b = PassportPages.build(visits: visits, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.pages.map(\.countryCode) == ["CH", "US"])
        #expect(b.pages[1].placeIDs == ["u1", "u2", "u3", "u4"])
    }

    @Test func duplicateVisitsOfOnePlaceCountOnceAndAppearOnce() throws {
        let one = PassportPages.build(visits: [visit("u1", day: 1), visit("u1", day: 1)], catalog: try catalog(), homeCountry: "ZZ")
        #expect(one.visitedCount == 1)
        #expect(one.pages.flatMap { $0.placeIDs } == ["u1"])

        let visits = (1...4).map { visit("u\($0)", day: Double($0)) } + [visit("u1", day: 1), visit("u4", day: 4)]
        let b = PassportPages.build(visits: visits + [visit("u5", day: 5), visit("u5", day: 5)], catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.visitedCount == 5)
        #expect(b.pages.first?.placeIDs == ["u1", "u2", "u3", "u4", "u5"])
    }

    @Test func passportShowsAllCountriesWithoutScope() throws {
        let visits = [visit("c1", day: 1), visit("f1", day: 2), visit("a1", day: 3),
                      visit("u1", day: 4), visit("c2", day: 5)]
        let b = PassportPages.build(visits: visits, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.pages.map(\.countryCode) == ["CH", "FR", "AQ", "US"])
        #expect(b.visitedCount == 5)
    }

    // MARK: Duplicates, undated, ordering details

    @Test func duplicateVisitsUseTheEarliestDatedOneForCountryAndStampOrder() throws {
        // u1 visited on day 9 and day 2; CH on day 5. Using the day 2 visit puts US first and u1 before u2.
        for dupOrder in [[9.0, 2.0], [2.0, 9.0]] {
            let visits = dupOrder.map { visit("u1", day: $0) } + [visit("u2", day: 6), visit("u3", day: 3), visit("c1", day: 5)]
            let b = PassportPages.build(visits: visits, catalog: try catalog(), homeCountry: "ZZ")
            #expect(b.pages.map(\.countryCode) == ["US", "CH"], "\(dupOrder)")
            #expect(b.pages[0].placeIDs == ["u1", "u3", "u2"], "\(dupOrder)")
            #expect(b.visitedCount == 4)
        }
    }

    @Test func undatedDuplicateDoesNotHideTheDatedVisit() throws {
        for undatedFirst in [true, false] {
            let dup = undatedFirst ? [visit("u1"), visit("u1", day: 5)] : [visit("u1", day: 5), visit("u1")]
            let b = PassportPages.build(visits: dup + [visit("u2", day: 3), visit("u3", day: 7)], catalog: try catalog(), homeCountry: "ZZ")
            #expect(b.pages[0].placeIDs == ["u2", "u1", "u3"], "undatedFirst \(undatedFirst)")
            #expect(b.visitedCount == 3)
        }
    }

    @Test func countriesWithOnlyUndatedVisitsComeLastThenByCode() throws {
        let visits = [visit("f1"), visit("c1"), visit("u1", day: 40), visit("a1"), visit("c2")]
        let b = PassportPages.build(visits: visits, catalog: try catalog(), homeCountry: "ZZ")
        #expect(b.pages.map(\.countryCode) == ["US", "AQ", "CH", "FR"])
        #expect(b.pages[2].placeIDs == ["c1", "c2"])
    }

    @Test func foldedNameTieBreakIgnoresCaseAndDiacritics() throws {
        // Raw comparison would put "zebra" and "Banana" before "Äpfel"; folded "apfel" sorts first.
        let cat = try F.catalog(places: [
            p("a1", ["US"], name: "zebra"), p("z1", ["US"], name: "Äpfel"), p("m1", ["US"], name: "Banana"),
        ])
        let b = PassportPages.build(visits: ["a1", "z1", "m1"].map { visit($0, day: 7) }, catalog: cat, homeCountry: "ZZ")
        #expect(b.pages[0].placeIDs == ["z1", "m1", "a1"])
    }

    @Test func placeWithoutCountryCodesCountsAsVisitedButHasNoPage() throws {
        // Documented behaviour: it counts toward visitedCount and unlocking, but no page can hold it.
        let cat = try catalog([p("none", [])])
        let only = PassportPages.build(visits: [visit("none", day: 1)], catalog: cat, homeCountry: "ZZ")
        #expect(only.isUnlocked)
        #expect(only.visitedCount == 1)
        #expect(only.pages == [])
        let mixed = PassportPages.build(visits: [visit("none", day: 1), visit("u1", day: 2)], catalog: cat, homeCountry: "ZZ")
        #expect(mixed.visitedCount == 2)
        #expect(mixed.pages.flatMap(\.placeIDs) == ["u1"])
    }
}
