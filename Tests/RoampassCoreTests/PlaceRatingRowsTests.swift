import Testing
import Foundation
@testable import RoampassCore

// The place page shows the place's four Roampass scores at once (owner request 2026-12-23): worldwide (rps.global), in its
// country (rps.country[CC]), in its interest group (rps.interest[G]) and in country + group (rps.countryInterest[CC][G]),
// each 0...10. This file tests the pure Core model the UI renders. Planned Core API (names are the contract):
//
//   struct PlaceRatingRow: Hashable, Sendable {
//       enum Kind: Hashable, Sendable { case worldwide, country, interest, countryInterest }
//       let kind: Kind
//       let country: String?          // the row's country code (nil for .worldwide and .interest)
//       let group: Category?        // the row's group (nil for .worldwide and .country)
//       let score: Double             // as stored (two decimals)
//       let display: String           // ONE decimal, half away from zero on the stored two-decimal value, "0.0", "10.0", dot always
//       let title: String             // "Worldwide" | countryName(cc) | groupName(g) | "\(countryName(cc)) · \(groupName(g))"
//       let accessibilityLabel: String // "\(title) rating \(display) of 10"
//   }
//   enum PlaceRatingRows {
//       static func make(for place: Place, homeCountry: String?, groupName: (Category) -> String,
//                        countryName: (String) -> String) -> [PlaceRatingRow]
//   }
//
// Rules: order is worldwide, country, interest, countryInterest. An unknown axis (nil) hides its row (never 0, never another
// axis); a stored 0 is shown as "0.0". Country: homeCountry when it is one of place.countryCodes, else the FIRST of
// countryCodes (none: no country rows). Group: place.group when place.hasKindCategory, else the group of the FIRST interest
// (canonical order, `Place.interests`); none: no group rows. No ratings (rps nil) -> []. Retired place -> [].
// Axis values come exactly from PlaceRatings.score(for: RatingContext(country:group:)).
struct PlaceRatingRowsTests {
    private static let full = PlaceRatings(global: 8.6, country: ["US": 9.1, "CA": 7.2],
                                           interest: [.landmarks: 6.4, .waterfalls: 9.9],
                                           countryInterest: ["US": [.landmarks: 5.5, .waterfalls: 9.8], "CA": [.landmarks: 4.4]])

    private static func names() -> ((Category) -> String, (String) -> String) {
        ({ "G-\($0.rawValue)" }, { "C-\($0)" })
    }

    private static func rows(_ p: Place, home: String? = nil) -> [PlaceRatingRow] {
        let (gn, cn) = names()
        return PlaceRatingRows.make(for: p, homeCountry: home, groupName: gn, countryName: cn)
    }

    private static func make(_ countries: [String] = ["US"], kind: PlaceKind = .landmark, subtype: String = "tower",
                             interests: [Category] = [], retired: Bool = false, rps: PlaceRatings?) -> Place {
        Place(id: "tsp:t", name: "T", countryCodes: countries, kind: kind, subtype: subtype, biome: .forest,
              latitude: 1, longitude: 2, retired: retired, interests: interests, rps: rps)
    }

    // MARK: Order, titles, labels

    @Test func fourRowsInFixedOrderWithTitlesAndLabels() {
        let r = Self.rows(Self.make(rps: Self.full))
        #expect(r.map(\.kind) == [.worldwide, .country, .interest, .countryInterest])
        #expect(r.map(\.score) == [8.6, 9.1, 6.4, 5.5])
        #expect(r.map(\.display) == ["8.6", "9.1", "6.4", "5.5"])
        #expect(r.map(\.title) == ["Worldwide", "C-US", "G-landmarks", "C-US · G-landmarks"])
        #expect(r.map(\.accessibilityLabel) == ["Worldwide rating 8.6 of 10", "C-US rating 9.1 of 10",
                                                "G-landmarks rating 6.4 of 10", "C-US · G-landmarks rating 5.5 of 10"])
        #expect(r.map(\.country) == [nil, "US", nil, "US"])
        #expect(r.map(\.group) == [nil, nil, .landmarks, .landmarks])
    }

    // MARK: Unknown hides, zero shows

    @Test func anUnknownAxisHidesItsRowWithoutFallback() {
        let onlyGlobal = Self.rows(Self.make(rps: PlaceRatings(global: 7)))
        #expect(onlyGlobal.map(\.kind) == [.worldwide])
        let noGlobal = Self.rows(Self.make(rps: PlaceRatings(global: nil, country: ["US": 3], interest: [.landmarks: 4])))
        #expect(noGlobal.map(\.kind) == [.country, .interest], "no worldwide row, no cross row, nothing borrowed")
        #expect(noGlobal.map(\.display) == ["3.0", "4.0"])
        let crossOnly = Self.rows(Self.make(rps: PlaceRatings(global: 5, countryInterest: ["US": [.landmarks: 2]])))
        #expect(crossOnly.map(\.kind) == [.worldwide, .countryInterest])
    }

    @Test func aStoredZeroIsShownAsZeroPointZero() throws {
        let r = Self.rows(Self.make(rps: PlaceRatings(global: 0, country: ["US": 0], interest: [.landmarks: 0],
                                                      countryInterest: ["US": [.landmarks: 0]])))
        #expect(r.count == 4)
        #expect(r.map(\.display) == ["0.0", "0.0", "0.0", "0.0"])
        #expect(r.map(\.score) == [0, 0, 0, 0])
        #expect(r[0].accessibilityLabel == "Worldwide rating 0.0 of 10")
    }

    @Test func noRatingsGivesNoRows() {
        #expect(Self.rows(Self.make(rps: nil)).isEmpty)
        #expect(Self.rows(Self.make(rps: PlaceRatings())).isEmpty)
        #expect(Self.rows(Self.make(rps: PlaceRatings(country: ["US": 5], interest: [.landmarks: 5]))).count == 2,
                "a place without a global score but with other axes still shows those")
    }

    @Test func aRetiredPlaceShowsNothing() {
        #expect(Self.rows(Self.make(retired: true, rps: Self.full)).isEmpty)
    }

    // MARK: Which country

    @Test func severalCountriesUseTheHomeCountryWhenItIsOneOfThem() {
        let p = Self.make(["US", "CA"], rps: Self.full)
        let r = Self.rows(p, home: "CA")
        #expect(r.map(\.title) == ["Worldwide", "C-CA", "G-landmarks", "C-CA · G-landmarks"])
        #expect(r.map(\.display) == ["8.6", "7.2", "6.4", "4.4"])
        #expect(r.map(\.country) == [nil, "CA", nil, "CA"])
    }

    @Test func severalCountriesFallBackToTheFirstWhenHomeIsNotOneOfThem() {
        let p = Self.make(["US", "CA"], rps: Self.full)
        for home in [nil, "FR", ""] as [String?] {
            let r = Self.rows(p, home: home)
            #expect(r.map(\.country) == [nil, "US", nil, "US"], "home \(home ?? "nil")")
            #expect(r.map(\.display) == ["8.6", "9.1", "6.4", "5.5"])
        }
        let reversed = Self.make(["CA", "US"], rps: Self.full)
        #expect(Self.rows(reversed, home: nil).map(\.country) == [nil, "CA", nil, "CA"], "FIRST of countryCodes, not the smallest")
    }

    @Test func aPlaceWithoutCountryHasNoCountryRows() {
        let r = Self.rows(Self.make([], rps: Self.full))
        #expect(r.map(\.kind) == [.worldwide, .interest])
        #expect(Self.rows(Self.make([], rps: Self.full), home: "US").map(\.kind) == [.worldwide, .interest])
    }

    @Test func aChosenCountryWithoutScoresHidesItsRowsOnly() {
        let p = Self.make(["FR"], rps: Self.full)
        #expect(Self.rows(p).map(\.kind) == [.worldwide, .interest], "no FR scores: no fall back to US or CA")
    }

    // MARK: Which group

    @Test func aPlaceWithABaseGroupUsesItEvenWhenItHasInterests() {
        let p = Self.make(interests: [.waterfalls], rps: Self.full)
        #expect(p.hasKindCategory && p.kindCategory == .landmarks)
        let r = Self.rows(p)
        #expect(r.map(\.group) == [nil, nil, .landmarks, .landmarks])
        #expect(r.map(\.display) == ["8.6", "9.1", "6.4", "5.5"], "the waterfalls scores are not used")
    }

    @Test func aNationalParkUsesItsKindGroup() {
        let r = Self.rows(Self.make(kind: .national, subtype: "", rps: PlaceRatings(interest: [.nationalParks: 8.8, .landmarks: 1])))
        #expect(r.map(\.kind) == [.interest])
        #expect(r.map(\.group) == [.nationalParks])
        #expect(r.map(\.display) == ["8.8"])
    }

    @Test func theRatingGroupIsTheFirstCategoryOfThePlace() {
        // Pins "kind category, else the first interest" as `Place.categories.first`, case by case with literals.
        let castle = Self.make(kind: .landmark, subtype: "castle", interests: [.castles],
                               rps: PlaceRatings(interest: [.historicSites: 7, .castles: 3]))
        #expect(castle.categories == [.historicSites, .castles] && Self.rows(castle).compactMap(\.group).first == .historicSites)
        let capital = Self.make(kind: .landmark, subtype: "city", interests: [.capitals, .cities],
                               rps: PlaceRatings(interest: [.capitals: 6, .cities: 2]))
        #expect(capital.categories == [.capitals, .cities] && Self.rows(capital).compactMap(\.group).first == .capitals)
        let bare = Self.make(kind: .landmark, subtype: "city", rps: PlaceRatings(global: 5))
        #expect(bare.categories.isEmpty && Self.rows(bare).compactMap(\.group).isEmpty)
    }

    @Test func aPlaceWithoutABaseGroupUsesItsFirstInterestInCanonicalOrder() {
        // city: kind landmark, subtype city -> no base group. Canonical order puts castles before waterfalls whatever the input order.
        let p = Self.make(kind: .landmark, subtype: "city", interests: [.waterfalls, .castles], rps: PlaceRatings(
            global: 5, interest: [.castles: 6.6, .waterfalls: 7.7], countryInterest: ["US": [.castles: 4.4, .waterfalls: 3.3]]))
        #expect(!p.hasKindCategory && p.interests == [.castles, .waterfalls])
        let r = Self.rows(p)
        #expect(r.map(\.kind) == [.worldwide, .interest, .countryInterest])
        #expect(r.map(\.group) == [nil, .castles, .castles])
        #expect(r.map(\.title) == ["Worldwide", "G-castles", "C-US · G-castles"])
        #expect(r.map(\.display) == ["5.0", "6.6", "4.4"])
    }

    @Test(arguments: ["city", "capital", "airport"])
    func aPlaceWithoutBaseGroupAndWithoutInterestsHasNoGroupRows(subtype: String) {
        let p = Self.make(subtype: subtype, rps: Self.full)
        #expect(!p.hasKindCategory && p.interests.isEmpty)
        #expect(Self.rows(p).map(\.kind) == [.worldwide, .country])
    }

    // MARK: Axis semantics

    @Test func rowScoresAreExactlyTheRatingContextScores() throws {
        let p = Self.make(["US", "CA"], rps: Self.full)
        let rps = try #require(p.rps)
        for r in Self.rows(p, home: "CA") {
            #expect(r.score == rps.score(for: RatingContext(country: r.country, group: r.group)), "\(r.kind)")
        }
    }

    // MARK: Rounding

    @Test func roundingTable() {
        let table: [(Double, String)] = [(8.65, "8.7"), (8.64, "8.6"), (9.95, "10.0"), (0.05, "0.1"), (0, "0.0"), (10, "10.0"),
                                         (0.04, "0.0"), (6.28, "6.3"), (7.3, "7.3"), (9.99, "10.0"), (0.95, "1.0"), (2.35, "2.4")]
        for (v, expected) in table {
            let r = Self.rows(Self.make(rps: PlaceRatings(global: v)))
            #expect(r.first?.display == expected, "\(v)")
            #expect(r.first?.score == v)
            #expect(r.first?.accessibilityLabel == "Worldwide rating \(expected) of 10")
        }
    }

    @Test func roundingIsHalfAwayFromZeroForEveryTwoDecimalValue() {
        // Values are built from integer hundredths; the oracle is integer arithmetic, so Double representation cannot hide a half case.
        for n in 0...1000 {
            let v = Double(n) / 100
            let tenths = (n + 5) / 10
            let expected = "\(tenths / 10).\(tenths % 10)"
            let got = Self.rows(Self.make(rps: PlaceRatings(global: v))).first?.display
            #expect(got == expected, "\(n)/100 -> \(got ?? "nil"), expected \(expected)")
        }
    }

    // MARK: Real data

    private static let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Roampass/Resources/roampass.sqlite")
    private static let catalogResult = Result { try Catalog(databaseAt: url) }

    @Test func maletsunyaneFallsShowsAllFourStoredScores() throws {
        let catalog = try Self.catalogResult.get()
        let p = try #require(catalog.places.first { $0.name == "Maletsunyane Falls" })
        #expect(p.id == "wd:Q37683")
        // Stored: worldwide 6.28, LS 8.53, landmarks 5.98, LS landmarks 7.8 (its base group is landmarks; waterfalls is an interest).
        let r = Self.rows(p, home: "US")
        #expect(r.map(\.kind) == [.worldwide, .country, .interest, .countryInterest])
        #expect(r.map(\.score) == [6.28, 8.53, 5.98, 7.8])
        #expect(r.map(\.display) == ["6.3", "8.5", "6.0", "7.8"])
        #expect(r.map(\.title) == ["Worldwide", "C-LS", "G-landmarks", "C-LS · G-landmarks"])
        #expect(r.map(\.accessibilityLabel) == ["Worldwide rating 6.3 of 10", "C-LS rating 8.5 of 10",
                                                "G-landmarks rating 6.0 of 10", "C-LS · G-landmarks rating 7.8 of 10"])
    }

    @Test func sampledRealPlacesProduceRowsMatchingTheirStoredAxes() throws {
        let catalog = try Self.catalogResult.get()
        let all = catalog.places.sorted { $0.id < $1.id }
        let stride = max(1, all.count / 500)
        let sample = Swift.stride(from: 0, to: all.count, by: stride).map { all[$0] }.prefix(500)
        #expect(sample.count >= 400)
        var withRows = 0
        for p in sample {
            // Independent choice of country and group.
            let country = p.countryCodes.first
            let group: Category? = p.categories.first   // the kind category, else the first interest
            var expected: [(PlaceRatingRow.Kind, Double)] = []
            if !p.retired, let rps = p.rps {
                if let s = rps.score(for: RatingContext()) { expected.append((.worldwide, s)) }
                if let c = country, let s = rps.score(for: RatingContext(country: c)) { expected.append((.country, s)) }
                if let g = group, let s = rps.score(for: RatingContext(group: g)) { expected.append((.interest, s)) }
                if let c = country, let g = group, let s = rps.score(for: RatingContext(country: c, group: g)) { expected.append((.countryInterest, s)) }
            }
            let r = Self.rows(p)
            #expect(r.map(\.kind) == expected.map(\.0), "\(p.id) kinds")
            #expect(r.map(\.score) == expected.map(\.1), "\(p.id) scores")
            for row in r {
                #expect(row.score == p.rps?.score(for: RatingContext(country: row.country, group: row.group)), "\(p.id) \(row.kind)")
                #expect(row.display.range(of: #"^(10|\d)\.\d$"#, options: .regularExpression) != nil, "\(p.id) display \(row.display)")
            }
            if !r.isEmpty { withRows += 1 }
        }
        #expect(withRows > 0, "the sample contains rated places")
    }
}
