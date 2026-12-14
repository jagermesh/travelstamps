import Testing
import Foundation
@testable import RoampassCore

// Assumed Core API (Roampass/Core/Awards.swift):
//   AwardSeries.allCases == [.places, .checkIns, .countries, .continents, .firsts, .curiosity, .interest, .supporter]
//   (raw values "checkIns" and "curiosity"). Awards.compute returns the series in that order: the series that always exist
//   (places, checkIns, countries, continents, firsts, curiosity, one .interest series per Interest) and, only with a tip, .supporter.
//   Award gets `var isCompletion: Bool = false` (last memberwise parameter, defaulted).
//   DatedVisit gets `checkedInAt: Date?` (earliest check-in of the place over duplicate visits); compute(dated:...) therefore
//   also needs the catalog for the completion totals: compute(dated:catalog:interests:hiddenBase:tips:). Tests only use
//   compute(visits:catalog:homeCountry:...).
//   Ids: "checkins.N", "countries.all", "continents.all", "curiosity.all" (locked: "curiosity.next"), "interest.<raw>.all".
struct AwardsExtendedTests {
    typealias A = AwardFixture
    typealias I = InterestFixture

    // MARK: Fixtures

    /// Two uppercase letters, unique per index (0..<676).
    static func code(_ i: Int) -> String {
        String(UnicodeScalar(UInt8(65 + i / 26 % 26))) + String(UnicodeScalar(UInt8(65 + i % 26)))
    }

    static func visit(_ place: String, day: Double?, checkedIn: Double? = nil, created: Double = 1_000) -> Visit {
        var v = A.visit(place, day: day, created: created)
        v.checkedInAt = checkedIn.map(A.date)
        return v
    }

    static func compute(_ visits: [Visit], _ catalog: Catalog, home: String = "ZZ") -> [AwardSeriesResult] {
        Awards.compute(visits: visits, catalog: catalog, homeCountry: home)
    }

    static func series(_ r: [AwardSeriesResult], _ s: AwardSeries) throws -> AwardSeriesResult { try A.series(r, s) }

    static func interest(_ r: [AwardSeriesResult], _ i: Interest) throws -> AwardSeriesResult {
        try #require(r.first { $0.series == .interest && $0.interest == i }, "no series for \(i)")
    }

    /// n places "pNNN" (US national), all distinct.
    static func places(_ n: Int) throws -> Catalog {
        try I.catalog((1...n).map { I.place(String(format: "p%03d", $0)) })
    }

    static func pid(_ i: Int) -> String { String(format: "p%03d", i) }

    /// n places "cNNN", each in its own country.
    static func countryCatalog(_ n: Int, extra: [String] = []) throws -> Catalog {
        try I.catalog((0..<n).map { I.place(String(format: "c%03d", $0), [code($0)]) } + extra)
    }

    static func countryVisits(_ n: Int, startDay: Double = 1) -> [Visit] {
        (0..<n).map { visit(String(format: "c%03d", $0), day: startDay + Double($0)) }
    }

    // MARK: Series list and order

    @Test func seriesOrderAndRawValuesArePinned() {
        #expect(AwardSeries.allCases == [.places, .checkIns, .countries, .continents, .firsts, .curiosity, .interest, .supporter])
        #expect(AwardSeries.checkIns.rawValue == "checkIns" && AwardSeries.curiosity.rawValue == "curiosity")
        #expect(AwardSeries.allCases.last == .supporter)
    }

    @Test func resultsFollowAllCasesOrderAndTheSupporterOnlyComesWithATip() throws {
        let c = try Self.places(3)
        let r = Self.compute([], c)
        #expect(r.map(\.series) == [.places, .checkIns, .countries, .continents, .firsts, .curiosity]
                + Array(repeating: AwardSeries.interest, count: Interest.allCases.count))
        #expect(r.compactMap(\.interest) == Interest.allCases)
        let tipped = Awards.compute(visits: [], catalog: c, homeCountry: "ZZ", tips: [TipRecord(id: "t", date: A.date(1), tierID: "x")])
        #expect(tipped.last?.series == .supporter && tipped.count == r.count + 1)
        #expect(A.snapshot(Array(tipped.dropLast())) == A.snapshot(r), "supporter series is unchanged and does not touch the others")
    }

    @Test func emptyVisitsEarnNothingAndPointAtTheFirstMedals() throws {
        let c = try Self.places(3)
        let r = Self.compute([], c)
        #expect(r.allSatisfy { $0.earned.isEmpty })
        let places = try Self.series(r, .places), check = try Self.series(r, .checkIns), curiosity = try Self.series(r, .curiosity)
        #expect(places.next?.id == "places.1" && check.next?.id == "checkins.1")
        #expect(check.next?.progress == Award.Progress(current: 0, target: 1) && check.next?.earnedAt == nil)
        #expect(curiosity.next?.id == "curiosity.next" && curiosity.next?.progress == Award.Progress(current: 0, target: 19))
        let countries = try Self.series(r, .countries)
        #expect(countries.next?.id == "countries.all", "one country: only the completion medal exists")
    }

    // MARK: Check-ins

    @Test func checkInMedalsUseDistinctCheckedInPlacesDatedByTheNthEarliestCheckInTime() throws {
        let c = try Self.places(40)
        // Visited dates run backwards, check-in times forwards: the medals must follow the check-in times.
        let v = (1...30).map { Self.visit(Self.pid($0), day: Double(500 - $0), checkedIn: Double(100 + $0)) }
        let s = try Self.series(Self.compute(v, c), .checkIns)
        #expect(s.earned.map(\.id) == ["checkins.1", "checkins.5", "checkins.10", "checkins.25"])
        #expect(s.earned.map(\.earnedAt) == [101, 105, 110, 125].map { A.date(Double($0)) })
        #expect(s.next?.id == "checkins.50" && s.next?.progress == Award.Progress(current: 30, target: 50))
        #expect(s.earned.allSatisfy { !$0.isCompletion } && s.next?.isCompletion == false)
    }

    @Test func allSixCheckInThresholdsLeaveNoNext() throws {
        let c = try Self.places(110)
        let v = (1...100).map { Self.visit(Self.pid($0), day: 1, checkedIn: Double($0)) }
        let s = try Self.series(Self.compute(v, c), .checkIns)
        #expect(s.earned.map(\.id) == [1, 5, 10, 25, 50, 100].map { "checkins.\($0)" })
        #expect(s.earned.last?.earnedAt == A.date(100) && s.next == nil)
    }

    @Test func placesOnlyMarkedVisitedNeverCount() throws {
        let c = try Self.places(10)
        let v = (1...10).map { Self.visit(Self.pid($0), day: Double($0)) } + [Self.visit(Self.pid(1), day: 20, checkedIn: 30)]
        let s = try Self.series(Self.compute(v, c), .checkIns)
        #expect(s.earned.map(\.id) == ["checkins.1"] && s.earned.first?.earnedAt == A.date(30))
        #expect(s.next?.progress == Award.Progress(current: 1, target: 5))
    }

    @Test func duplicateVisitsOfOnePlaceCountOnceAtTheEarliestCheckIn() throws {
        let c = try Self.places(6)
        var v = (1...4).map { Self.visit(Self.pid($0), day: 1, checkedIn: 10) }
        v.append(Self.visit(Self.pid(1), day: 2, checkedIn: 5))         // earlier check-in of p001
        v.append(Self.visit(Self.pid(2), day: 3, checkedIn: 99))        // later duplicate
        v.append(Self.visit(Self.pid(2), day: 3))                       // duplicate without a check-in
        v.append(Self.visit(Self.pid(5), day: 3))                       // never checked in
        let s = try Self.series(Self.compute(v, c), .checkIns)
        #expect(s.next?.progress == Award.Progress(current: 4, target: 5), "four distinct places")
        let more = Self.compute(v + [Self.visit(Self.pid(6), day: 4, checkedIn: 7)], c)
        let five = try Self.series(more, .checkIns)
        #expect(five.earned.map(\.id) == ["checkins.1", "checkins.5"])
        #expect(five.earned.map(\.earnedAt) == [A.date(5), A.date(10)], "1st = earliest check-in 5, 5th = latest of the five earliest")
    }

    @Test func retiredAndUnknownPlacesNeverCountAsCheckIns() throws {
        let c = try I.catalog([I.place("a"), I.place("gone", retired: true)])
        let v = [Self.visit("gone", day: 1, checkedIn: 1), Self.visit("wd:nope", day: 1, checkedIn: 1)]
        let s = try Self.series(Self.compute(v, c), .checkIns)
        #expect(s.earned.isEmpty && s.next?.progress.current == 0)
        let withReal = try Self.series(Self.compute(v + [Self.visit("a", day: 2, checkedIn: 3)], c), .checkIns)
        #expect(withReal.earned.count == 1)
    }

    @Test func checkInsAndVisitedAwardsDoNotInfluenceEachOther() throws {
        let c = try Self.places(30)
        let plain = (1...30).map { Self.visit(Self.pid($0), day: Double($0)) }
        var checked = plain
        for i in checked.indices where i % 2 == 0 { checked[i].checkedInAt = A.date(Double(200 + i)) }
        let a = Self.compute(plain, c), b = Self.compute(checked, c)
        for s in AwardSeries.allCases where s != .checkIns {
            #expect(A.snapshot(a.filter { $0.series == s }) == A.snapshot(b.filter { $0.series == s }), "\(s)")
        }
        // The check-in series follows the check-in times only: moving visit dates changes nothing there.
        var moved = checked
        for i in moved.indices { moved[i].visitedAt = A.date(Double(900 + i)) }
        #expect(A.snapshot(Self.compute(moved, c).filter { $0.series == .checkIns }) == A.snapshot(b.filter { $0.series == .checkIns }))
        let checkIns = try Self.series(b, .checkIns)
        #expect(checkIns.earned.map(\.id) == ["checkins.1", "checkins.5", "checkins.10"])
    }

    // MARK: Countries

    @Test func countryThresholdsStayStrictlyBelowTheNumberOfCountriesInTheCatalog() throws {
        let c = try Self.countryCatalog(197)
        let s = try Self.series(Self.compute(Self.countryVisits(197), c), .countries)
        #expect(s.earned.map(\.id) == ["countries.3", "countries.5", "countries.10", "countries.25", "countries.50", "countries.100", "countries.all"])
        #expect(!s.earned.contains { $0.id == "countries.200" } && s.next == nil, "with 197 countries 200 is not offered")
        let all = try #require(s.earned.last)
        #expect(all.earnedAt == A.date(197) && all.isCompletion && all.progress == Award.Progress(current: 197, target: 197))
        let none = try Self.series(Self.compute([], c), .countries)
        #expect(none.next?.id == "countries.3")
    }

    @Test func with230CountriesTheTwoHundredMedalExistsAndTheCompletionNeedsAll230() throws {
        let c = try Self.countryCatalog(230)
        let r = try Self.series(Self.compute(Self.countryVisits(200), c), .countries)
        #expect(r.earned.map(\.id).suffix(2) == ["countries.100", "countries.200"])
        #expect(r.earned.last?.earnedAt == A.date(200))
        #expect(r.next?.id == "countries.all" && r.next?.isCompletion == true)
        #expect(r.next?.progress == Award.Progress(current: 200, target: 230))
        let done = try Self.series(Self.compute(Self.countryVisits(230), c), .countries)
        #expect(done.earned.last?.id == "countries.all" && done.earned.last?.earnedAt == A.date(230))
        #expect(done.next == nil)
    }

    @Test func smallCatalogsOnlyHaveTheCompletionMedalWhenNoThresholdIsBelowAll() throws {
        let c = try Self.countryCatalog(3)
        let two = try Self.series(Self.compute(Self.countryVisits(2), c), .countries)
        #expect(two.earned.isEmpty && two.next?.id == "countries.all" && two.next?.progress == Award.Progress(current: 2, target: 3))
        let three = try Self.series(Self.compute(Self.countryVisits(3), c), .countries)
        #expect(three.earned.map(\.id) == ["countries.all"] && three.next == nil)
        // 4 countries: 3 is strictly below 4.
        let four = try Self.series(Self.compute(Self.countryVisits(4), try Self.countryCatalog(4)), .countries)
        #expect(four.earned.map(\.id) == ["countries.3", "countries.all"])
        #expect(four.earned.map(\.earnedAt) == [A.date(3), A.date(4)])
    }

    @Test func theCompletionMedalIsDatedByTheVisitThatCompletedItRegardlessOfInputOrder() throws {
        let c = try Self.countryCatalog(4)
        let v = [Self.visit("c000", day: 9), Self.visit("c001", day: 2), Self.visit("c002", day: 5), Self.visit("c003", day: 7),
                 Self.visit("c003", day: 1_000)]
        for order in [v, v.reversed(), v.shuffled()] {
            let s = try Self.series(Self.compute(Array(order), c), .countries)
            #expect(s.earned.map(\.id) == ["countries.3", "countries.all"])
            #expect(s.earned.map(\.earnedAt) == [A.date(7), A.date(9)])
        }
    }

    @Test func retiredPlacesAndCountrylessPlacesDoNotChangeTheCountryTotal() throws {
        let c = try Self.countryCatalog(3, extra: [I.place("old", ["QQ"], retired: true), I.place("nowhere", [])])
        let s = try Self.series(Self.compute(Self.countryVisits(3), c), .countries)
        #expect(s.earned.map(\.id) == ["countries.all"], "ALL is 3: the retired country and the place without codes do not count")
    }

    @Test func aCatalogWithoutCountriesHasNoCompletionMedalAndDoesNotCrash() throws {
        let c = try I.catalog([I.place("a", []), I.place("b", [])])
        for v in [[], [Self.visit("a", day: 1), Self.visit("b", day: 2)]] {
            let s = try Self.series(Self.compute(v, c), .countries)
            #expect(s.earned.isEmpty && s.next == nil && !s.earned.contains { $0.id == "countries.all" })
        }
        let empty = try I.catalog([])
        #expect(try Self.series(Self.compute([], empty), .countries).earned.isEmpty)
    }

    // MARK: Continents

    private func continentCatalog(_ codes: [String]) throws -> Catalog {
        try I.catalog(codes.enumerated().map { I.place("k\($0.offset)", [$0.element]) })
    }

    @Test func allSixContinentsEarnTheCompletionMedalDatedByTheLastOne() throws {
        let codes = ["EG", "JP", "FR", "US", "AU", "BR", "AQ"]
        let c = try continentCatalog(codes)
        let days: [Double] = [3, 1, 9, 2, 4, 6, 20]          // AQ never counts, FR is the last of the six
        let v = codes.indices.map { Self.visit("k\($0)", day: days[$0]) }
        let s = try Self.series(Self.compute(v, c), .continents)
        let all = try #require(s.earned.first { $0.id == "continents.all" })
        #expect(all.earnedAt == A.date(9) && all.isCompletion && all.progress == Award.Progress(current: 6, target: 6))
        #expect(s.earned.filter { $0.id != "continents.all" }.count == 6 && s.earned.allSatisfy { $0.id == "continents.all" || !$0.isCompletion })
        #expect(s.next == nil, "the locked continent medal disappears once all are earned")
        #expect(!s.earned.contains { $0.id == "continents.antarctica" })
    }

    @Test func fiveContinentsHaveNoCompletionMedalNotEvenLocked() throws {
        let codes = ["EG", "JP", "FR", "US", "AU", "AQ"]
        let c = try continentCatalog(codes)
        let v = codes.indices.map { Self.visit("k\($0)", day: Double($0 + 1)) }
        let s = try Self.series(Self.compute(v, c), .continents)
        #expect(s.earned.count == 5 && !s.earned.contains { $0.id == "continents.all" })
        #expect(s.next?.id == "continents.next" && s.next?.progress == Award.Progress(current: 5, target: 6) && s.next?.isCompletion == false)
    }

    // MARK: Curiosity

    /// One place per base group and one tagged place per interest.
    private func curiosityCatalog() throws -> (Catalog, [String]) {
        var specs = [I.place("g_nat", ["US"], "national", "x"), I.place("g_reg", ["US"], "regional", "x"),
                     I.place("g_pro", ["US"], "protected", "x"), I.place("g_wh", ["US"], "landmark", "world_heritage"),
                     I.place("g_his", ["US"], "landmark", "castle"), I.place("g_lm", ["US"], "landmark", "tower")]
        var ids = ["g_nat", "g_reg", "g_pro", "g_wh", "g_his", "g_lm"]
        for i in Interest.allCases {
            specs.append(I.place("i_\(i.rawValue)", ["US"], "landmark", "x", feat: false, interests: [i.rawValue]))
            ids.append("i_\(i.rawValue)")
        }
        return (try I.catalog(specs), ids)
    }

    @Test func curiosityNeedsAVisitInEachOfTheNineteenGroups() throws {
        #expect(PlaceGroup.allCases.count == 19)
        let (c, ids) = try curiosityCatalog()
        #expect(ids.count == 19)
        let partial = (0..<17).map { Self.visit(ids[$0], day: Double($0 + 1)) }       // 17 places: 18 groups (landmarks twice? see below)
        let s0 = try Self.series(Self.compute(partial, c), .curiosity)
        #expect(s0.earned.isEmpty)
        let next = try #require(s0.next)
        #expect(next.id == "curiosity.next" && next.progress.target == 19 && next.earnedAt == nil)
        // 6 base groups + 11 interest groups: the tagged places also belong to the landmarks group, which is already covered.
        #expect(next.progress.current == 17)
    }

    @Test func curiosityIsEarnedByTheVisitThatCompletesTheLastMissingGroup() throws {
        let (c, ids) = try curiosityCatalog()
        let lastIndex = ids.firstIndex(of: "i_zoosAndGardens")!
        var v = ids.enumerated().map { Self.visit($0.element, day: Double($0.offset + 1)) }
        v[lastIndex] = Self.visit(ids[lastIndex], day: 50)                // the last group is covered on day 50
        for order in [v, v.reversed(), v.shuffled()] {
            let s = try Self.series(Self.compute(Array(order), c), .curiosity)
            let all = try #require(s.earned.first)
            #expect(s.earned.map(\.id) == ["curiosity.all"] && all.earnedAt == A.date(50))
            #expect(all.isCompletion && all.progress == Award.Progress(current: 19, target: 19) && s.next == nil)
        }
        let missingOne = v.filter { $0.placeID != ids[lastIndex] }
        let s = try Self.series(Self.compute(missingOne, c), .curiosity)
        #expect(s.earned.isEmpty && s.next?.progress == Award.Progress(current: 18, target: 19))
        #expect(s.next?.isCompletion == true, "the locked medal is the completion medal")
    }

    @Test func aPlaceCountsForEveryGroupItBelongsTo() throws {
        // One place carrying every interest covers 13 interest groups plus its base group; the other five base groups remain.
        let all = Interest.allCases.map(\.rawValue)
        let c = try I.catalog([I.place("multi", ["US"], "national", "x", interests: all)])
        let s = try Self.series(Self.compute([Self.visit("multi", day: 1)], c), .curiosity)
        #expect(s.next?.progress == Award.Progress(current: 14, target: 19))
    }

    @Test func retiredAndUnknownPlacesDoNotCoverGroupsAndFirstsStayUnchanged() throws {
        let (c, ids) = try curiosityCatalog()
        let gone = try I.catalog([I.place("g", ["US"], "national", "x", retired: true)])
        #expect(try Self.series(Self.compute([Self.visit("g", day: 1)], gone), .curiosity).next?.progress.current == 0)
        let v = ids.prefix(6).enumerated().map { Self.visit($0.element, day: Double($0.offset + 1)) }
        let r = Self.compute(v, c)
        let firsts = try Self.series(r, .firsts)
        #expect(firsts.earned.count == 6 && firsts.next == nil)
        #expect(try Self.series(r, .curiosity).earned.isEmpty)
    }

    // MARK: Interests

    private func interestCatalog(_ i: Interest, tagged n: Int, extra: [String] = []) throws -> Catalog {
        try I.catalog((1...max(n, 1)).prefix(n).map { I.place(String(format: "t%03d", $0), ["US"], "landmark", "x", feat: $0 % 2 == 0,
                                                              interests: [i.rawValue]) } + extra + [I.place("n1")])
    }

    private func tagged(_ n: Int, startDay: Double = 1) -> [Visit] {
        (1...max(n, 1)).prefix(n).map { Self.visit(String(format: "t%03d", $0), day: startDay + Double($0 - 1)) }
    }

    @Test func interestThresholdsStayStrictlyBelowTheTaggedTotalAndEndWithTheCompletionMedal() throws {
        let c = try interestCatalog(.castles, tagged: 12)
        let s = try Self.interest(Self.compute(tagged(10), c), .castles)
        #expect(s.earned.map(\.id) == ["interest.castles.1", "interest.castles.5", "interest.castles.10"])
        let next = try #require(s.next)
        #expect(next.id == "interest.castles.all" && next.isCompletion && next.progress == Award.Progress(current: 10, target: 12))
        let done = try Self.interest(Self.compute(tagged(12), c), .castles)
        #expect(done.earned.map(\.id) == ["interest.castles.1", "interest.castles.5", "interest.castles.10", "interest.castles.all"])
        #expect(done.earned.last?.isCompletion == true && done.earned.dropLast().allSatisfy { !$0.isCompletion })
        #expect(done.earned.last?.earnedAt == A.date(12) && done.next == nil)
    }

    @Test func theCompletionMedalIsDatedByTheVisitThatVisitedTheLastTaggedPlace() throws {
        let c = try interestCatalog(.caves, tagged: 6)
        var v = tagged(6)
        v[2] = Self.visit("t003", day: 77)                           // the last place is visited on day 77
        for order in [v, v.reversed(), v.shuffled()] {
            let s = try Self.interest(Self.compute(Array(order), c), .caves)
            #expect(s.earned.last?.id == "interest.caves.all" && s.earned.last?.earnedAt == A.date(77))
        }
        // Untagged visits and a missing place keep it locked.
        let almost = try Self.interest(Self.compute(Array(v.dropLast(1)) + [Self.visit("n1", day: 3)], c), .caves)
        #expect(almost.earned.contains { $0.id == "interest.caves.all" } == false)
    }

    @Test func aSingleTaggedPlaceOnlyHasTheCompletionMedal() throws {
        let c = try interestCatalog(.lighthouses, tagged: 1)
        let locked = try Self.interest(Self.compute([], c), .lighthouses)
        #expect(locked.earned.isEmpty && locked.next?.id == "interest.lighthouses.all" && locked.next?.progress == Award.Progress(current: 0, target: 1))
        let done = try Self.interest(Self.compute(tagged(1), c), .lighthouses)
        #expect(done.earned.map(\.id) == ["interest.lighthouses.all"] && done.next == nil)
    }

    @Test func aMoreThanTwoHundredTaggedPlacesAddTheTwoHundredMedal() throws {
        let c = try interestCatalog(.castles, tagged: 250)
        let s = try Self.interest(Self.compute(tagged(200), c), .castles)
        #expect(s.earned.map(\.id) == [1, 5, 10, 25, 50, 100, 200].map { "interest.castles.\($0)" })
        #expect(s.next?.id == "interest.castles.all" && s.next?.progress == Award.Progress(current: 200, target: 250))
        let small = try interestCatalog(.castles, tagged: 200)
        let smallSeries = try Self.interest(Self.compute(tagged(200), small), .castles)
        #expect(!smallSeries.earned.contains { $0.id == "interest.castles.200" }, "200 is not strictly below 200")
    }

    @Test func aTagWithoutPlacesGivesNoMedalAndNoCrash() throws {
        let c = try I.catalog([I.place("n1")])
        for v in [[], [Self.visit("n1", day: 1)]] {
            for i in Interest.allCases {
                let s = try Self.interest(Self.compute(v, c), i)
                #expect(s.earned.isEmpty && s.next == nil, "\(i)")
            }
        }
    }

    @Test func retiredTaggedPlacesAreNotCountedAndAnyFeaturedFlagCounts() throws {
        let c = try interestCatalog(.mountains, tagged: 3, extra: [I.place("old", ["US"], "landmark", "x", feat: false,
                                                                          interests: ["mountains"], retired: true)])
        let v = tagged(3) + [Self.visit("old", day: 99)]
        let s = try Self.interest(Self.compute(v, c), .mountains)
        #expect(s.earned.map(\.id) == ["interest.mountains.1", "interest.mountains.all"], "ALL is 3: the retired one is outside")
        #expect(s.earned.last?.earnedAt == A.date(3))
    }

    @Test func aPlaceWithTwoInterestsCountsForBothTotalsAndCompletions() throws {
        let c = try I.catalog([I.place("both", ["US"], "landmark", "x", interests: ["capitals", "cities"]), I.place("n1")])
        let r = Self.compute([Self.visit("both", day: 4)], c)
        #expect(try Self.interest(r, .capitals).earned.map(\.id) == ["interest.capitals.all"])
        #expect(try Self.interest(r, .cities).earned.map(\.id) == ["interest.cities.all"])
        #expect(try Self.interest(r, .castles).earned.isEmpty)
    }

    // MARK: Completion flag

    @Test func onlyCompletionMedalsCarryTheFlag() throws {
        let (c, ids) = try curiosityCatalog()
        var visits = ids.enumerated().map { Self.visit($0.element, day: Double($0.offset + 1), checkedIn: Double($0.offset + 100)) }
        visits.append(Self.visit("g_nat", day: 3))
        let r = Awards.compute(visits: visits, catalog: c, homeCountry: "US",
                               tips: [TipRecord(id: "t", date: A.date(2), tierID: "x")])
        var seen = 0
        for s in r {
            for a in s.earned + (s.next.map { [$0] } ?? []) {
                let isCompletionID = a.id == "countries.all" || a.id == "continents.all" || a.id == "curiosity.all" || a.id == "curiosity.next"
                    || (a.id.hasPrefix("interest.") && a.id.hasSuffix(".all"))
                #expect(a.isCompletion == isCompletionID, "\(a.id)")
                if a.isCompletion { seen += 1 }
            }
        }
        #expect(seen >= 2, "curiosity.all and several interest completions are earned in this scenario")
        #expect(r.first { $0.series == .supporter }?.earned.first?.isCompletion == false)
        #expect(Award(id: "x", series: .places, earnedAt: nil, progress: .init(current: 0, target: 1)).isCompletion == false)
    }

    // MARK: Journal

    @Test func theJournalHasAwardEventsForCheckInsAndCompletionsDatedByTheirEarnedDate() throws {
        let c = try Self.countryCatalog(3)
        let v = [Self.visit("c000", day: 1, checkedIn: 40), Self.visit("c001", day: 2), Self.visit("c002", day: 5)]
        let events = ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ")
        let checkin = try #require(events.first { $0.id == "award:checkins.1" })
        #expect(checkin.date == A.date(40))
        let completion = try #require(events.first { $0.id == "award:countries.all" })
        #expect(completion.date == A.date(5))
        #expect(events.map(\.date) == events.map(\.date).sorted(by: >))
        // Same day: awards come before the visited event.
        let order = events.map(\.id)
        #expect(try #require(order.firstIndex(of: "award:countries.all")) < (try #require(order.firstIndex(of: "visited:c002"))))
    }

    // MARK: Edge cases

    @Test func resultsAreDeterministicAndIndependentOfVisitOrder() throws {
        let c = try Self.countryCatalog(30)
        let v = Self.countryVisits(30).enumerated().map { Self.visit($0.element.placeID, day: Double($0.offset % 7), checkedIn: $0.offset % 3 == 0 ? Double($0.offset) : nil) }
        let first = Self.compute(v, c)
        for _ in 0..<5 { #expect(A.snapshot(first) == A.snapshot(Self.compute(v.shuffled(), c))) }
        var ids: [String] = []
        for s in first { ids += s.earned.map(\.id) + (s.next.map { [$0.id] } ?? []) }
        #expect(ids.count == Set(ids).count, "award ids stay unique")
    }

    @Test func independentOfScopeHomeEnabledGroupsAndHiddenGroups() throws {
        let c = try Self.countryCatalog(12)
        let v = Self.countryVisits(12)
        let reference = A.snapshot(Self.compute(v, c))
        for interests in [Set<Interest>(), [.castles], Set(Interest.allCases)] {
            for hidden in [Set<PlaceGroup>(), Set(PlaceGroup.baseGroups)] {
                #expect(A.snapshot(Awards.compute(visits: v, catalog: c, homeCountry: "ZZ", interests: interests, hiddenBase: hidden)) == reference)
            }
        }
    }

    @Test func distantDatesDoNotCrash() throws {
        let c = try Self.countryCatalog(4)
        var v = Self.countryVisits(4)
        v[0].visitedAt = .distantPast; v[1].visitedAt = .distantFuture
        v[2].checkedInAt = .distantPast; v[3].checkedInAt = .distantFuture
        let r = Self.compute(v, c)
        #expect(try Self.series(r, .countries).earned.last?.id == "countries.all")
        #expect(try Self.series(r, .checkIns).earned.first?.earnedAt == .distantPast)
        _ = ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ")
    }

    @Test func aLargeVisitListIsFast() throws {
        let n = 5_000
        let specs = (0..<n).map { i in
            I.place(String(format: "L%05d", i), [Self.code(i % 200)], "landmark", "x", feat: i % 2 == 0,
                    interests: i % 3 == 0 ? [Interest.allCases[i % Interest.allCases.count].rawValue] : nil)
        }
        let c = try I.catalog(specs)
        let v = (0..<n).map { Self.visit(String(format: "L%05d", $0), day: Double($0 % 900), checkedIn: $0 % 4 == 0 ? Double($0) : nil) }
        let clock = ContinuousClock()
        var result: [AwardSeriesResult] = []
        let elapsed = clock.measure { result = Self.compute(v, c) }
        #expect(elapsed < .seconds(5), "5,000 visits took \(elapsed)")
        #expect(try Self.series(result, .places).earned.last?.id == "places.1000")
        #expect(try Self.series(result, .checkIns).earned.last?.id == "checkins.100")
        let journalTime = clock.measure { _ = ActivityJournal.build(visits: v, catalog: c, homeCountry: "ZZ") }
        #expect(journalTime < .seconds(6), "journal took \(journalTime)")
    }
}
