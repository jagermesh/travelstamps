import Testing
import Foundation
@testable import RoampassCore

// The Explore map shows places by the VISIBLE RECTANGLE (owner decision 2026-12-23, support/BACKLOG.md), not by latitude tiers.
//
// API ASSUMED (new; names chosen by the test writer):
//   struct MapRect (see MapRectTests)
//   extension Catalog {
//       func mapPlaces(in rect: MapRect, scope: Scope, homeCountry: String, enabled: Set<Category>, selected: Category? = nil,
//                      limit: Int = 300, visitedIDs: Set<String> = []) -> [Place]
//   }
//
// RULE (every expected list below is hand-computed from it):
//   ELIGIBLE: non-retired; not a series umbrella unless one of visitedIDs resolves to it (aliases allowed); in the scope
//     (Home: lists the home country; Global: not country-only, so no Russia, same rule as every list); `isShown(in: enabled)`;
//     and, with a selected chip, the place belongs to that category (`categories.contains`).
//   BEST SCORE: the highest score over ALL the place's rating rows (global, every country, every category, every country+category);
//     a stored 0 is a score; no rows at all = unrated.
//   RESULT: the N eligible RATED places inside the rect with the highest best score (ties: folded name, then id), PLUS every
//     eligible visited place inside the rect (rated or not) even when it is outside the top N. No duplicates. The whole list is in
//     one order: best score descending, unrated (visited only) last, ties by folded name, then id. limit 0 = visited only.
// OWNER DECISIONS (coordinator, 2026-12-23): a VISITED place ignores scope (a visited Russian or country-only place in Global, a
//   visited foreign place at Home are shown when inside the rect, eligible by category / chip and not retired). A chip whose
//   category is not in `enabled` gives [] (unvisited and visited). A visited alias of a normal place resolves to it, shown once.
struct MapPlacesTests {
    // MARK: Fixture
    // Rect R = lat 0...10, lon 0...10. Default enabled hides national parks, so the national places are category-ineligible.
    // Eligible and rated inside R, Global: gb1 9.9, b 9.5, a 9, c 7, d 7 (Charlie before Delta), h 6, ind-1 5.5, ind-2 5.5, e 0.

    static let R = MapRect(minLat: 0, maxLat: 10, minLon: 0, maxLon: 10)
    static let enabled = Enabled.of(hidden: [.nationalParks])

    private static func mp(_ id: String, _ name: String, _ lat: Double, _ lon: Double, codes: [String] = ["US"],
                           kind: PlaceKind = .landmark, subtype: String = "tower", interests: [Category] = [], retired: Bool = false,
                           umbrella: Bool = false, countryOnly: Bool = false, rps: PlaceRatings? = nil) -> Place {
        Place(id: id, name: name, countryCodes: codes, kind: kind, subtype: subtype, biome: .forest, latitude: lat, longitude: lon,
              retired: retired, interests: interests, countryOnly: countryOnly, umbrella: umbrella, rps: rps)
    }

    private static let profiles = ["US", "GB", "RU", "FR"].map {
        CountryProfile(countryCode: $0, name: $0, regionalLabel: "Parks", hasNationalParks: true)
    }

    static func fixturePlaces() -> [Place] {
        [
            mp("a", "Alpha", 5, 5, rps: PlaceRatings(global: 9)),
            mp("b", "Bravo", 5, 6, rps: PlaceRatings(global: 3, country: ["US": 9.5])),          // best = the country row
            mp("c", "Charlie", 1, 1, rps: PlaceRatings(interest: [.landmarks: 7])),               // best = the category row
            mp("d", "Delta", 2, 2, rps: PlaceRatings(countryInterest: ["US": [.landmarks: 7]])),  // tie with c, later name
            mp("e", "Echo", 3, 3, rps: PlaceRatings(global: 0)),                                  // a stored 0 is a score
            mp("f", "Foxtrot", 4, 4, rps: nil),                                                   // unrated
            mp("g", "Golf", 6, 6, rps: PlaceRatings()),                                           // no row at all: unrated
            mp("h", "Hotel", 0, 0, rps: PlaceRatings(global: 6)),                                 // corner of R
            mp("ind-1", "India", 10, 10, rps: PlaceRatings(global: 5.5)),                         // opposite corner of R
            mp("ind-2", "India", 10, 5, rps: PlaceRatings(global: 5.5)),                          // same name and score: id decides
            mp("j", "Juliet", 5, 20, rps: PlaceRatings(global: 10)),                              // east of R
            mp("k", "Kilo", -1, 5, rps: PlaceRatings(global: 10)),                                // south of R
            mp("l", "Lima", 5, 5.5, kind: .national, subtype: "national_park", rps: PlaceRatings(global: 8.5)),   // category off
            mp("mike", "Mike", 7, 3, kind: .national, subtype: "national_park", rps: nil),                       // category off
            mp("n", "November", 5, 5, retired: true, rps: PlaceRatings(global: 10)),
            mp("ru", "Oscar", 5, 5.2, codes: ["RU"], rps: PlaceRatings(global: 8)),
            mp("gb1", "Gamma", 4, 5, codes: ["GB"], rps: PlaceRatings(global: 9.9)),
            mp("only", "Papa Only", 5, 4, countryOnly: true, rps: PlaceRatings(global: 9.7)),     // country-only: Home US only
            mp("p", "Papa", 7, 7, rps: nil),                                                      // visited-unrated target
            mp("q", "Quebec", 50, 50, rps: nil),                                                  // visited, outside R
            mp("r", "Romeo", 8, 8, subtype: "city", interests: [.cities], rps: PlaceRatings(global: 6.6)),
            mp("s", "Sierra", 6, 2, umbrella: true, rps: PlaceRatings(global: 9.99)),
            mp("t", "Tango", 3, 7, kind: .national, subtype: "national_park", rps: PlaceRatings(global: 4)),
        ]
    }

    /// The places are fed in REVERSE order (and rotated by `k`), so a tie-break that only works with the input order fails.
    static func fixture(rotatedBy k: Int = 0) -> Catalog {
        let ps = Array(fixturePlaces().reversed())
        let r = k % ps.count
        return Catalog(places: Array(ps[r...] + ps[..<r]), countries: profiles)
    }

    private func ids(_ c: Catalog, _ rect: MapRect = MapPlacesTests.R, scope: Scope = .global, home: String = "US",
                     enabled: Set<Category> = MapPlacesTests.enabled, selected: Category? = nil, limit: Int = 300,
                     visited: Set<String> = []) -> [String] {
        let list = c.mapPlaces(in: rect, scope: scope, homeCountry: home, enabled: enabled, selected: selected, limit: limit,
                               visitedIDs: visited).map(\.id)
        #expect(Set(list).count == list.count, "no duplicates: \(list)")
        return list
    }

    // MARK: Ranking

    @Test func globalListHoldsTheEligibleRatedPlacesInsideTheRectBestScoreFirst() {
        #expect(ids(Self.fixture()) == ["gb1", "b", "a", "c", "d", "h", "ind-1", "ind-2", "e"])
    }

    @Test func theBestScoreIsTheMaximumOverEveryRatingRow() {
        // b: global 3 but US 9.5 -> 9.5 (above a at 9); c: category row only; d: country+category row only.
        let list = ids(Self.fixture())
        #expect(list.firstIndex(of: "b")! < list.firstIndex(of: "a")!)
        #expect(list.contains("c") && list.contains("d"))
    }

    @Test func aStoredZeroIsScoredAndAUnratedPlaceIsNeverShown() {
        let list = ids(Self.fixture())
        #expect(list.last == "e", "stored 0 is listed, after every better score")
        for unrated in ["f", "g", "p"] { #expect(!list.contains(unrated), "\(unrated) is shown") }
    }

    @Test func tiesAreBrokenByFoldedNameThenId() {
        let list = ids(Self.fixture())
        #expect(Array(list[3...4]) == ["c", "d"], "7 and 7: Charlie before Delta")
        #expect(Array(list[6...7]) == ["ind-1", "ind-2"], "5.5 and 5.5, same name: id")
    }

    @Test func tiesAreBrokenWithAccentsFolded() {
        let c = Catalog(places: [Self.mp("1", "Zeta", 1, 1, rps: PlaceRatings(global: 5)),
                                 Self.mp("2", "\u{00C9}clair", 2, 2, rps: PlaceRatings(global: 5)),
                                 Self.mp("3", "Dune", 3, 3, rps: PlaceRatings(global: 5))], countries: Self.profiles)
        #expect(ids(c) == ["3", "2", "1"], "folded: dune, eclair, zeta")
    }

    @Test func repeatedCallsReturnTheSameList() {
        let c = Self.fixture()
        let first = ids(c, limit: 5, visited: ["p"])
        for _ in 0..<5 { #expect(ids(c, limit: 5, visited: ["p"]) == first) }
    }

    // MARK: The limit

    @Test func aLimitSmallerThanTheEligibleCountKeepsTheBest() {
        let c = Self.fixture()
        #expect(ids(c, limit: 3) == ["gb1", "b", "a"])
        #expect(ids(c, limit: 1) == ["gb1"])
    }

    @Test func theLimitCutsThroughATieByNameThenId() {
        let c = Self.fixture()
        #expect(ids(c, limit: 4) == ["gb1", "b", "a", "c"], "7 and 7 tied: Charlie wins the last slot")
        #expect(ids(c, limit: 7) == ["gb1", "b", "a", "c", "d", "h", "ind-1"], "5.5 and 5.5, same name: the lower id")
    }

    @Test func aLimitLargerThanTheEligibleCountReturnsThemAll() {
        let c = Self.fixture()
        #expect(ids(c, limit: 1000).count == 9)
        #expect(ids(c, limit: 9).count == 9 && ids(c, limit: 8).count == 8)
    }

    @Test func limitZeroReturnsNothingWithoutVisitsAndOnlyVisitedWithThem() {
        let c = Self.fixture()
        #expect(ids(c, limit: 0).isEmpty)
        #expect(ids(c, limit: 0, visited: ["p", "e"]) == ["e", "p"])
    }

    @Test func theDefaultLimitIsAboutThreeHundred() {
        let many = (0..<400).map { Self.mp("m\(String(format: "%03d", 399 - $0))", "Name \(String(format: "%03d", $0))", 5, 5, rps: PlaceRatings(global: 5)) }
        let c = Catalog(places: many, countries: Self.profiles)
        let list = c.mapPlaces(in: Self.R, scope: .global, homeCountry: "US", enabled: Self.enabled, selected: nil, visitedIDs: [])
        #expect(list.count == 300)
        #expect(list.first?.id == "m399" && list.last?.id == "m100", "equal scores: the folded name decides (ids run opposite), 300 kept")
    }

    // MARK: Visited places

    @Test func visitedUnratedPlaceInsideTheRectIsAddedAtTheEnd() {
        let c = Self.fixture()
        #expect(ids(c, limit: 3, visited: ["p"]) == ["gb1", "b", "a", "p"])
    }

    @Test func visitedUnratedPlaceOutsideTheRectIsNotAdded() {
        #expect(ids(Self.fixture(), limit: 3, visited: ["q"]) == ["gb1", "b", "a"])
    }

    @Test func aVisitedRatedPlaceBelowTheCutIsAddedInItsRankPosition() {
        // limit 2 keeps gb1, b; the visited a (9) and e (0) come in on top, in score order.
        #expect(ids(Self.fixture(), limit: 2, visited: ["e", "a"]) == ["gb1", "b", "a", "e"])
    }

    @Test func visitedPlacesNeverUseUpTheLimitEvenWhenTheyAreAmongTheBest() {
        // Owner decision: N best UNVISITED eligible places + every visited one. Unvisited best 3: a (9), c (7), d (7).
        // EXPECTED RED until the code excludes visited places from the N (today gb1 and b take two of the three slots).
        #expect(ids(Self.fixture(), limit: 3, visited: ["gb1", "b"]) == ["gb1", "b", "a", "c", "d"])
    }

    @Test func visitedPlacesDoNotUseUpTheLimit() {
        // Three visited places are extra: the full N rated places are still returned.
        #expect(ids(Self.fixture(), limit: 3, visited: ["e", "h", "p"]) == ["gb1", "b", "a", "h", "e", "p"])
    }

    @Test func aVisitedPlaceInACategoryThatIsNotEnabledIsNotShown() {
        let c = Self.fixture()
        #expect(ids(c, limit: 2, visited: ["mike", "l"]) == ["gb1", "b"], "national parks are switched off")
        #expect(ids(c, enabled: Enabled.of(), limit: 2, visited: ["mike"]).contains("mike"), "unrated visited national, parks on")
    }

    @Test func aRetiredPlaceIsNeverShownEvenWhenVisited() {
        #expect(!ids(Self.fixture(), visited: ["n"]).contains("n"))
        #expect(!ids(Self.fixture(), limit: 0, visited: ["n"]).contains("n"))
    }

    @Test func anUnvisitedUmbrellaIsHiddenAndAVisitedOneIsShown() {
        let c = Self.fixture()
        #expect(!ids(c).contains("s"))
        #expect(ids(c, limit: 2, visited: ["s"]) == ["s", "gb1", "b"], "9.99 is the best score")
    }

    @Test func aVisitAnAliasOfAnUmbrellaRevealsIt() {
        let umb = Self.mp("u1", "Umbrella", 5, 5, umbrella: true, rps: nil)
        let other = Self.mp("o1", "Other", 6, 6, rps: PlaceRatings(global: 1))
        let c = Catalog(places: [umb, other], countries: Self.profiles, aliases: ["wd:old": "u1"])
        #expect(ids(c) == ["o1"])
        #expect(ids(c, visited: ["wd:old"]) == ["o1", "u1"], "unrated visited umbrella last")
        #expect(ids(c, visited: ["u1"]) == ["o1", "u1"])
    }

    // MARK: Rectangle

    @Test func placesOnTheRectangleEdgeAreIncluded() {
        let list = ids(Self.fixture())
        #expect(list.contains("h") && list.contains("ind-1") && list.contains("ind-2"), "(0,0), (10,10), (10,5)")
    }

    @Test func placesOutsideTheRectangleAreExcludedEvenWithTheBestScore() {
        let list = ids(Self.fixture())
        #expect(!list.contains("j") && !list.contains("k"))
    }

    @Test func shrinkingTheRectangleDropsThePlacesOutsideIt() {
        let c = Self.fixture()
        let small = MapRect(minLat: 0, maxLat: 2, minLon: 0, maxLon: 2)
        #expect(ids(c, small) == ["c", "d", "h"])
    }

    @Test func zoomingInRevealsLowerRatedPlacesWhenTheLimitStaysTheSame() {
        let c = Self.fixture()
        #expect(ids(c, limit: 2) == ["gb1", "b"])
        let corner = MapRect(minLat: 0, maxLat: 3, minLon: 0, maxLon: 3)
        #expect(ids(c, corner, limit: 2) == ["c", "d"], "same N, smaller rectangle: the 7s appear")
        let tiny = MapRect(minLat: 3, maxLat: 3, minLon: 3, maxLon: 3)
        #expect(ids(c, tiny, limit: 2) == ["e"], "even a stored 0 shows when nothing better is in view")
    }

    @Test func aRectangleWithNoPlacesIsEmptyAndAnInvertedOneToo() {
        let c = Self.fixture()
        #expect(ids(c, MapRect(minLat: 60, maxLat: 70, minLon: 100, maxLon: 110)).isEmpty)
        #expect(ids(c, MapRect(minLat: 10, maxLat: 0, minLon: 0, maxLon: 10)).isEmpty)
        #expect(ids(c, MapRect(minLat: 10, maxLat: 0, minLon: 0, maxLon: 10), visited: ["p"]).isEmpty, "inverted: no visited either")
    }

    @Test func aPointRectangleOnAPlaceReturnsThatPlace() {
        #expect(ids(Self.fixture(), MapRect(minLat: 1, maxLat: 1, minLon: 1, maxLon: 1)) == ["c"])
    }

    @Test func aRectangleCrossingTheAntimeridianIncludesBothSides() {
        let places = [
            Self.mp("w1", "West", 0, 179, rps: PlaceRatings(global: 5)),
            Self.mp("e1", "East", 0, -179, rps: PlaceRatings(global: 6)),
            Self.mp("edge", "Edge", 0, 175, rps: PlaceRatings(global: 4)),
            Self.mp("edge2", "Edge Two", 0, -175, rps: PlaceRatings(global: 3)),
            Self.mp("far-w", "Far West", 0, 170, rps: PlaceRatings(global: 9)),
            Self.mp("far-e", "Far East", 0, -170, rps: PlaceRatings(global: 9)),
            Self.mp("zero", "Zero", 0, 0, rps: PlaceRatings(global: 9)),
            Self.mp("pole", "North", 40, 179, rps: PlaceRatings(global: 9)),
            Self.mp("vis", "Visited", 0, -176, rps: nil),
        ]
        let c = Catalog(places: places, countries: Self.profiles)
        let rect = MapRect(minLat: -10, maxLat: 10, minLon: 175, maxLon: -175)
        #expect(ids(c, rect) == ["e1", "w1", "edge", "edge2"])
        #expect(ids(c, rect, limit: 1, visited: ["vis", "zero"]) == ["e1", "vis"], "unrated visited inside the wrapped rect, zero outside")
    }

    // MARK: Scope

    @Test func globalScopeLeavesOutRussiaAndCountryOnlyPlaces() {
        let list = ids(Self.fixture())
        #expect(!list.contains("ru") && !list.contains("only"))
        #expect(list.contains("gb1"), "other countries are listed in Global")
    }

    @Test func homeScopeListsOnlyThePlacesOfTheHomeCountryAndCountryOnlyOnesAtHome() {
        let c = Self.fixture()
        #expect(ids(c, scope: .home, home: "US") == ["only", "b", "a", "c", "d", "h", "ind-1", "ind-2", "e"])
        #expect(ids(c, scope: .home, home: "GB") == ["gb1"])
        #expect(ids(c, scope: .home, home: "FR").isEmpty)
    }

    @Test func russiaIsShownWhenHomeIsRussia() {
        #expect(ids(Self.fixture(), scope: .home, home: "RU") == ["ru"])
    }

    @Test func homeScopeUsesTheBestScoreOverAllRowsNotTheHomeRow() {
        // The multi-country place has a poor FR row and a strong GB row: at Home FR it still ranks by 9 (its best), above 5.
        let c = Catalog(places: [
            Self.mp("multi", "Multi", 1, 1, codes: ["FR", "GB"], rps: PlaceRatings(country: ["FR": 1, "GB": 9])),
            Self.mp("fr", "French", 2, 2, codes: ["FR"], rps: PlaceRatings(country: ["FR": 5])),
        ], countries: Self.profiles)
        #expect(ids(c, scope: .home, home: "FR") == ["multi", "fr"])
    }

    // MARK: Categories and the chip

    @Test func aPlaceWhoseOnlyCategoryIsDisabledIsHiddenAndShownWhenItIsEnabled() {
        let c = Self.fixture()
        #expect(!ids(c).contains("r"))
        #expect(ids(c, enabled: Enabled.of([.cities], hidden: [.nationalParks])) ==
                ["gb1", "b", "a", "c", "d", "r", "h", "ind-1", "ind-2", "e"])
    }

    @Test func nationalParksAppearWhenTheirCategoryIsEnabled() {
        #expect(ids(Self.fixture(), enabled: Enabled.of()) ==
                ["gb1", "b", "a", "l", "c", "d", "h", "ind-1", "ind-2", "t", "e"], "l 8.5 and t 4 join")
    }

    @Test func aSelectedChipNarrowsToItsCategory() {
        let c = Self.fixture()
        let on = Enabled.of([.cities], hidden: [.nationalParks])
        #expect(ids(c, enabled: on, selected: .cities) == ["r"])
        #expect(ids(c, enabled: on, selected: .landmarks) == ["gb1", "b", "a", "c", "d", "h", "ind-1", "ind-2", "e"], "r is not a landmark")
        #expect(ids(c, enabled: Enabled.of(), selected: .nationalParks) == ["l", "t"])
    }

    @Test func aChipWithNoPlacesInViewIsEmptyAndTheLimitAppliesInsideTheChip() {
        let c = Self.fixture()
        #expect(ids(c, enabled: Enabled.of([.lighthouses], hidden: [.nationalParks]), selected: .lighthouses).isEmpty)
        #expect(ids(c, enabled: Enabled.of(), selected: .nationalParks, limit: 1) == ["l"])
    }

    @Test func aVisitedPlaceOutsideTheChipIsNotAddedButOneInsideIs() {
        let c = Self.fixture()
        let on = Enabled.of([.cities], hidden: [.nationalParks])
        #expect(ids(c, enabled: on, selected: .cities, limit: 1, visited: ["p", "a"]) == ["r"], "p and a are landmarks, not cities")
        #expect(ids(c, enabled: on, selected: .landmarks, limit: 1, visited: ["p"]) == ["gb1", "p"])
    }

    @Test func aChipNarrowsTheLimitedPoolToo() {
        // The 2 best landmarks, not the 2 best places of which some are other categories.
        let c = Self.fixture()
        let on = Enabled.of([.cities], hidden: [.nationalParks])
        #expect(ids(c, enabled: on, selected: .landmarks, limit: 2) == ["gb1", "b"])
    }

    // MARK: Decisions: visited places ignore scope, chip outside enabled, aliases

    @Test func aVisitedRussianPlaceIsShownInGlobal() {
        // ru is 8.0, below a (9): the top 3 stay, ru is added after them; unvisited it is absent.
        #expect(ids(Self.fixture(), limit: 3, visited: ["ru"]) == ["gb1", "b", "a", "ru"])
        #expect(!ids(Self.fixture(), limit: 3).contains("ru"))
    }

    @Test func aVisitedCountryOnlyPlaceIsShownInGlobal() {
        #expect(ids(Self.fixture(), limit: 1, visited: ["only"]) == ["gb1", "only"], "only 9.7 below gb1 9.9")
    }

    @Test func aVisitedForeignPlaceIsShownAtHome() {
        #expect(ids(Self.fixture(), scope: .home, home: "GB", visited: ["a"]) == ["gb1", "a"])
        #expect(ids(Self.fixture(), scope: .home, home: "FR", limit: 0, visited: ["p"]) == ["p"], "unrated visited foreign place")
    }

    @Test func aVisitedPlaceIgnoringScopeStillNeedsAnEnabledCategoryAndMustNotBeRetired() {
        let c = Self.fixture()
        #expect(ids(c, scope: .home, home: "GB", visited: ["l", "mike"]) == ["gb1"], "national parks are off")
        #expect(ids(c, visited: ["n"]) == ids(c), "retired")
        #expect(ids(c, scope: .home, home: "GB", visited: ["q"]) == ["gb1"], "outside the rect")
    }

    @Test func aChipOutsideTheEnabledCategoriesGivesNothingEvenForVisitedPlaces() {
        let c = Self.fixture()
        #expect(ids(c, selected: .cities).isEmpty, "cities are not enabled")
        #expect(ids(c, selected: .cities, visited: ["r"]).isEmpty, "r is a visited city, category off")
        #expect(ids(c, selected: .nationalParks, visited: ["l", "mike", "t"]).isEmpty)
        #expect(ids(c, selected: .lighthouses, visited: ["a", "p"]).isEmpty)
    }

    @Test func aVisitedAliasOfANormalPlaceShowsTheCanonicalPlaceOnce() {
        let x = Self.mp("x1", "Xray", 5, 5, rps: nil)
        let y = Self.mp("y1", "Yankee", 6, 6, rps: PlaceRatings(global: 2))
        let c = Catalog(places: [x, y], countries: Self.profiles, aliases: ["wd:old": "x1", "wd:older": "wd:old"])
        #expect(ids(c) == ["y1"])
        #expect(ids(c, visited: ["wd:old"]) == ["y1", "x1"])
        #expect(ids(c, visited: ["wd:older"]) == ["y1", "x1"], "alias chain")
        #expect(ids(c, visited: ["wd:old", "x1", "wd:older"]) == ["y1", "x1"], "once")
        #expect(ids(c, limit: 0, visited: ["wd:old"]) == ["x1"])
    }

    // MARK: Review round 1: ties, input order, extras order

    @Test func aDifferentInputOrderGivesTheSameList() {
        let full = ids(Self.fixture())
        for k in [1, 5, 9, 13] { #expect(ids(Self.fixture(rotatedBy: k)) == full, "rotated by \(k)") }
        #expect(ids(Self.fixture(rotatedBy: 7), limit: 4) == ["gb1", "b", "a", "c"])
    }

    @Test func sameNameAndScoreIsBrokenByTheIdEvenWhenTheLargerIdComesFirst() {
        let c = Catalog(places: [Self.mp("z", "Same", 1, 1, rps: PlaceRatings(global: 5)),
                                 Self.mp("m", "Same", 2, 2, rps: PlaceRatings(global: 5)),
                                 Self.mp("a", "Same", 3, 3, rps: PlaceRatings(global: 5))], countries: Self.profiles)
        #expect(ids(c) == ["a", "m", "z"])
        #expect(ids(c, limit: 2) == ["a", "m"])
    }

    @Test func severalVisitedExtrasAreOrderedByScoreThenFoldedNameThenIdWithUnratedLast() {
        let c = Catalog(places: [
            Self.mp("z1", "Alpha", 1, 1, rps: nil),
            Self.mp("a1", "Zulu", 2, 2, rps: nil),
            Self.mp("b1", "Zulu", 3, 3, rps: PlaceRatings()),
            Self.mp("k2", "Same", 4, 4, rps: PlaceRatings(global: 5)),
            Self.mp("k1", "Same", 5, 5, rps: PlaceRatings(global: 5)),
            Self.mp("zed", "Zed", 6, 6, rps: PlaceRatings(country: ["US": 7])),
            Self.mp("zero", "Aardvark", 7, 7, rps: PlaceRatings(global: 0)),
        ], countries: Self.profiles)
        #expect(ids(c, limit: 0, visited: ["b1", "a1", "z1", "k2", "k1", "zed", "zero"]) == ["zed", "k1", "k2", "zero", "z1", "a1", "b1"])
        #expect(ids(Self.fixture(), limit: 0, visited: ["p", "f", "g"]) == ["f", "g", "p"], "Foxtrot, Golf, Papa")
    }

    @Test func placesAtTheSameCoordinatesRankByTheirOwnScores() {
        let c = Catalog(places: [Self.mp("lo", "Aaa", 5, 5, rps: PlaceRatings(global: 3)), Self.mp("hi", "Zzz", 5, 5, rps: PlaceRatings(global: 8))],
                        countries: Self.profiles)
        #expect(ids(c) == ["hi", "lo"])
        #expect(ids(c, limit: 1) == ["hi"])
    }

    // MARK: Review round 1: cell edges, poles, +-180

    private func line(_ coords: [(String, Double, Double, Double)]) -> Catalog {
        var places: [Place] = []
        for (id, lat, lon, score) in coords { places.append(Self.mp(id, id, lat, lon, rps: PlaceRatings(global: score))) }
        return Catalog(places: places, countries: Self.profiles)
    }

    @Test func aPlaceJustBeforeOnAndJustAfterARectangleEdgeOnACellBoundaryLongitude() {
        let c = line([("w", 1, 1.999, 5), ("m", 1, 2.0, 6), ("e", 1, 2.001, 7)])
        #expect(ids(c, MapRect(minLat: 0, maxLat: 3, minLon: 0, maxLon: 2.0)) == ["m", "w"])
        #expect(ids(c, MapRect(minLat: 0, maxLat: 3, minLon: 2.0, maxLon: 4)) == ["e", "m"])
    }

    @Test func aPlaceJustBeforeOnAndJustAfterARectangleEdgeOnACellBoundaryLatitude() {
        let c = line([("s", 1.999, 1, 5), ("m", 2.0, 1, 6), ("n", 2.001, 1, 7)])
        #expect(ids(c, MapRect(minLat: 0, maxLat: 2.0, minLon: 0, maxLon: 3)) == ["m", "s"])
        #expect(ids(c, MapRect(minLat: 2.0, maxLat: 4, minLon: 0, maxLon: 3)) == ["n", "m"])
    }

    @Test func thePolesAreInsideARectangleThatReachesThem() {
        let c = line([("np", 90, 0, 5), ("sp", -90, 0, 6), ("near", 89.9, 10, 4), ("eq", 0, 0, 9)])
        #expect(ids(c, MapRect(minLat: 85, maxLat: 90, minLon: -180, maxLon: 180)) == ["np", "near"])
        #expect(ids(c, MapRect(minLat: -90, maxLat: -85, minLon: -180, maxLon: 180)) == ["sp"])
        #expect(ids(c, MapRect(minLat: 90, maxLat: 90, minLon: -180, maxLon: 180)) == ["np"], "a rectangle that is the pole line")
        #expect(ids(c, MapRect(minLat: -90, maxLat: 90, minLon: -180, maxLon: 180)) == ["eq", "sp", "np", "near"])
    }

    @Test func placesOnPlusAndMinus180AreHandledWithAndWithoutAWrappedRectangle() {
        let c = line([("e180", 0, 180, 5), ("w180", 0, -180, 6), ("a", 0, 179.9, 4), ("b", 0, -179.9, 3)])
        #expect(ids(c, MapRect(minLat: -1, maxLat: 1, minLon: 170, maxLon: -170)) == ["w180", "e180", "a", "b"])
        #expect(ids(c, MapRect(minLat: -1, maxLat: 1, minLon: -180, maxLon: 180)) == ["w180", "e180", "a", "b"])
        #expect(ids(c, MapRect(minLat: -1, maxLat: 1, minLon: 10, maxLon: 20)).isEmpty)
        #expect(ids(c, MapRect(minLat: -1, maxLat: 1, minLon: -179, maxLon: 179)).isEmpty)
        #expect(ids(c, MapRect(minLat: -1, maxLat: 1, minLon: 179.9, maxLon: 180)) == ["e180", "a"])
        #expect(ids(c, MapRect(minLat: -1, maxLat: 1, minLon: -180, maxLon: -179.9)) == ["w180", "b"])
    }

    @Test func aWrappedRectangleWhoseTwoLongitudeRangesShareACellDoesNotRepeatPlaces() {
        // Cell lon 10...12 holds 10.1 .. 10.6; the band is lon >= 10.5 or <= 10.2, so 10.3 and 10.4 are outside.
        // EXPECTED RED until the grid path stops scanning that cell twice (duplicates / fewer than N distinct).
        let c = line([("in1", 0.5, 10.3, 5), ("in2", 0.5, 10.4, 4), ("out20", 0.5, 20, 9), ("w170", 0.5, -170, 8),
                      ("a101", 0.5, 10.1, 7), ("b106", 0.5, 10.6, 6)])
        let rect = MapRect(minLat: 0, maxLat: 1, minLon: 10.5, maxLon: 10.2)
        #expect(ids(c, rect) == ["out20", "w170", "a101", "b106"])
        #expect(ids(c, rect, limit: 3) == ["out20", "w170", "a101"])
        #expect(ids(c, rect, limit: 4) == ["out20", "w170", "a101", "b106"], "N distinct places, not N with a repeat")
    }

    // MARK: Review round 1: grid path against scan path

    @Test func theGridPathAndTheScanPathAgreeWithABruteForceOnBothSidesOfTheCellThreshold() {
        var places: [Place] = []
        for i in 0..<3000 {
            let lat = Double((i * 7919) % 12000) / 100 - 60
            let lon = Double((i * 104729) % 34000) / 100 - 170
            let rps: PlaceRatings? = i % 13 == 0 ? nil : PlaceRatings(global: Double((i * 37) % 11) / 2)
            places.append(Self.mp("p\(i)", "P\(i % 97)", lat, lon, rps: rps))
        }
        let c = Catalog(places: places, countries: Self.profiles)
        func brute(_ r: MapRect, _ n: Int) -> [String] {
            let hits = places.filter { $0.rps != nil && $0.latitude >= r.minLat && $0.latitude <= r.maxLat && $0.longitude >= r.minLon && $0.longitude <= r.maxLon }
            let sorted = hits.sorted { a, b in
                if a.rps!.global! != b.rps!.global! { return a.rps!.global! > b.rps!.global! }
                if a.name != b.name { return a.name < b.name }
                return a.id < b.id
            }
            return sorted.prefix(n).map(\.id)
        }
        // 20 x 20 = 400 cells (grid path) versus 21 x 20 = 420 cells (scan path).
        let under = MapRect(minLat: 0, maxLat: 38, minLon: 0, maxLon: 38)
        let over = MapRect(minLat: 0, maxLat: 40, minLon: 0, maxLon: 38)
        let overLon = MapRect(minLat: 0, maxLat: 38, minLon: 0, maxLon: 40)
        for r in [under, over, overLon] {
            for n in [1, 10, 50, 100_000] { #expect(ids(c, r, limit: n) == brute(r, n), "\(r) N=\(n)") }
        }
        #expect(!brute(under, 100_000).isEmpty)
    }

    @Test func topPlacesInCellsWhoseOrderDiffersFromTheRankOrderComeOutInRankOrder() {
        let c = line([("A", 2, 2, 9), ("B", -2, -2, 8), ("C", 0, 8, 7), ("D", -3, 9, 6)])
        let rect = MapRect(minLat: -4, maxLat: 4, minLon: -4, maxLon: 10)
        #expect(ids(c, rect, limit: 2) == ["A", "B"])
        #expect(ids(c, rect, limit: 3) == ["A", "B", "C"])
        #expect(ids(c, rect) == ["A", "B", "C", "D"])
    }

    // MARK: Review round 1: rectangles MapKit can produce

    @Test func unnormalizedAndOddRectanglesBehaveAsDocumented() {
        let c = line([("m1", 0, 10, 5), ("m2", 0, 10.1, 4), ("m3", 0, 175, 3), ("m4", 0, -175, 2), ("m5", 0, 180, 1)])
        #expect(ids(c, MapRect(minLat: -90, maxLat: 90, minLon: -180, maxLon: 180)) == ["m1", "m2", "m3", "m4", "m5"])
        #expect(ids(c, MapRect(minLat: -90, maxLat: 90, minLon: -190, maxLon: 190)) == ["m1", "m2", "m3", "m4", "m5"], "wider than the world")
        #expect(ids(c, MapRect(minLat: -100, maxLat: 100, minLon: -180, maxLon: 180)) == ["m1", "m2", "m3", "m4", "m5"], "latitude beyond the poles")
        #expect(ids(c, MapRect(minLat: -1, maxLat: 1, minLon: 10, maxLon: 10)) == ["m1"], "minLon == maxLon is a meridian line")
        // 170...190 is NOT normalized by Core: it covers lon 170...190 only, so the places at 175 and 180 are in and 10 is out.
        // (A place at -175 is not shown here although MapKit would draw it inside; normalizing is the UI's job.)
        let unnormalized = ids(c, MapRect(minLat: -1, maxLat: 1, minLon: 170, maxLon: 190))
        #expect(unnormalized.contains("m3") && unnormalized.contains("m5") && !unnormalized.contains("m1"))
    }

    @Test func aRectangleWithANonFiniteBoundShowsNothingAndDoesNotCrash() {
        let c = Self.fixture()
        let bad = [
            MapRect(minLat: .nan, maxLat: 10, minLon: 0, maxLon: 10), MapRect(minLat: 0, maxLat: .nan, minLon: 0, maxLon: 10),
            MapRect(minLat: 0, maxLat: 10, minLon: .nan, maxLon: 10), MapRect(minLat: 0, maxLat: 10, minLon: 0, maxLon: .nan),
            MapRect(minLat: -.infinity, maxLat: .infinity, minLon: -180, maxLon: 180),
            MapRect(minLat: 0, maxLat: 10, minLon: -.infinity, maxLon: .infinity),
            MapRect(minLat: 0, maxLat: 10, minLon: .infinity, maxLon: 10),
        ]
        for r in bad {
            #expect(ids(c, r).isEmpty, "\(r)")
            #expect(ids(c, r, visited: ["p", "a"]).isEmpty, "\(r) with visited places")
        }
    }

    // MARK: Review round 1: limit and visited edge cases

    @Test func aNegativeLimitBehavesLikeZeroAndKeepsOnlyTheVisitedPlaces() {
        let c = Self.fixture()
        #expect(ids(c, limit: -5).isEmpty)
        #expect(ids(c, limit: -1, visited: ["p", "e"]) == ["e", "p"])
    }

    @Test func aVisitedPlaceThatIsAnAliasOfAChipMemberIsShownUnderTheChipOnly() {
        let city = Self.mp("x1", "Xray", 5, 5, subtype: "city", interests: [.cities], rps: nil)
        let c = Catalog(places: [city], countries: Self.profiles, aliases: ["wd:old": "x1"])
        let on = Enabled.of([.cities])
        #expect(ids(c, enabled: on, selected: .cities, visited: ["wd:old"]) == ["x1"])
        #expect(ids(c, enabled: on, selected: .landmarks, visited: ["wd:old"]).isEmpty)
        #expect(ids(c, enabled: Enabled.of(), visited: ["wd:old"]).isEmpty, "cities not enabled")
    }

    @Test func aVisitedUmbrellaOfADisabledCategoryAndAVisitedRetiredAliasAreNotShown() {
        let umb = Self.mp("u1", "Umbrella", 5, 5, kind: .national, subtype: "national_park", umbrella: true, rps: nil)
        let gone = Self.mp("r1", "Gone", 6, 6, retired: true, rps: PlaceRatings(global: 9))
        let c = Catalog(places: [umb, gone], countries: Self.profiles, aliases: ["wd:gone": "r1"])
        #expect(ids(c, visited: ["u1"]).isEmpty, "national parks are off")
        #expect(ids(c, enabled: Enabled.of(), visited: ["u1"]) == ["u1"])
        #expect(ids(c, visited: ["wd:gone", "r1"]).isEmpty)
    }

    @Test func anUnknownVisitedIdIsIgnored() {
        let c = Self.fixture()
        #expect(ids(c, limit: 3, visited: ["nope", "wd:nothing", "p"]) == ids(c, limit: 3, visited: ["p"]))
    }

    @Test func anAliasAndItsCanonicalIdVisitedTogetherShowTheBestPlaceOnceAndTheAliasDoesNotUseTheLimit() {
        let x = Self.mp("x1", "Xray", 5, 5, rps: PlaceRatings(global: 9))
        let y = Self.mp("y1", "Yankee", 6, 6, rps: PlaceRatings(global: 8))
        let z = Self.mp("z1", "Zulu", 7, 7, rps: PlaceRatings(global: 7))
        let c = Catalog(places: [x, y, z], countries: Self.profiles, aliases: ["wd:old": "x1"])
        #expect(ids(c, limit: 1, visited: ["wd:old", "x1"]) == ["x1", "y1"], "the 1 best unvisited (y1) plus x1 once")
        #expect(ids(c, limit: 1, visited: ["wd:old"]) == ["x1", "y1"])
    }

    // MARK: Review round 1: one catalog, many configurations

    @Test func oneCatalogAnsweringManyConfigurationsGivesWhatAFreshCatalogGives() {
        struct Cfg { let scope: Scope; let home: String; let enabled: Set<Category>; let selected: Category?; let limit: Int; let visited: Set<String> }
        let a = Enabled.of(hidden: [.nationalParks])
        let b = Enabled.of([.cities])
        let cfgs = [
            Cfg(scope: .home, home: "US", enabled: a, selected: nil, limit: 300, visited: []),
            Cfg(scope: .global, home: "US", enabled: a, selected: nil, limit: 300, visited: []),
            Cfg(scope: .global, home: "US", enabled: b, selected: nil, limit: 4, visited: []),
            Cfg(scope: .global, home: "US", enabled: b, selected: .cities, limit: 300, visited: []),
            Cfg(scope: .home, home: "GB", enabled: a, selected: nil, limit: 300, visited: ["p", "ru"]),
            Cfg(scope: .global, home: "US", enabled: a, selected: nil, limit: 2, visited: ["p", "mike", "e"]),
            Cfg(scope: .home, home: "RU", enabled: a, selected: .landmarks, limit: 1, visited: []),
        ]
        func run(_ c: Catalog, _ k: Cfg) -> [String] {
            c.mapPlaces(in: Self.R, scope: k.scope, homeCountry: k.home, enabled: k.enabled, selected: k.selected, limit: k.limit,
                        visitedIDs: k.visited).map(\.id)
        }
        let shared = Self.fixture()
        for round in 0..<2 {
            for (i, k) in cfgs.enumerated() { #expect(run(shared, k) == run(Self.fixture(), k), "round \(round) config \(i)") }
            for (i, k) in cfgs.enumerated().reversed() { #expect(run(shared, k) == run(Self.fixture(), k), "reversed round \(round) config \(i)") }
        }
    }

    // MARK: Empty catalog

    @Test func anEmptyCatalogGivesAnEmptyList() {
        let c = Catalog(places: [], countries: Self.profiles)
        #expect(ids(c, visited: ["x"]).isEmpty)
    }
}
