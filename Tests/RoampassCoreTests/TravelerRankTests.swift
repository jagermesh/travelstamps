import Testing
import Foundation
@testable import RoampassCore

/// Traveler RANK (owner approved, "let's try ranks"): a pure, derived value computed from the user's visits. Nothing is stored (no model,
/// no schema, no CloudKit). It reuses the Journey / badge definitions: distinct visited places after alias (canonical id) resolution,
/// non-retired known places only, whatever the scope or featured flag (Russia counts); countries are the distinct `primaryCountry(home:)`
/// codes of those places; continents are the distinct `Continent.of(country)` among them, Antarctica excluded (`Awards.medalContinents`,
/// the "6 Continents" of the Journey).
///
/// Points = places + verified places (a place with at least one check-in, counted once more however many check-ins) + 5 per country
/// + 15 per continent. Levels (index, id, name, minimum points): 1 beginner "Beginner" 0, 2 wanderer "Wanderer" 10, 3 explorer "Explorer" 40,
/// 4 traveler "Traveler" 120, 5 pathfinder "Pathfinder" 300, 6 globetrotter "Globetrotter" 700, 7 legend "Legend" 1500.
///
/// Core API assumed (Roampass/Core, plain Swift, Sendable; no UI, CoreLocation or SwiftData):
///  - `enum TravelerLevel: Int, CaseIterable, Sendable` with cases beginner = 1, wanderer, explorer, traveler, pathfinder, globetrotter, legend:
///      `var index: Int` (1...7, = rawValue), `var id: String` (stable lowercase case name: "beginner" ... "legend"), `var name: String`
///      (display, English: "Beginner" ...), `var minimumPoints: Int`, `var next: TravelerLevel?` (nil for legend),
///      `static func level(forPoints points: Int) -> TravelerLevel` (the highest level whose minimum is <= points; negative points = beginner).
///  - `struct TravelerRank: Equatable, Sendable`:
///      stored/derived: `places`, `verifiedPlaces`, `countries`, `continents`, `points: Int`; `level: TravelerLevel`;
///      `nextLevel: TravelerLevel?` (nil at legend); `pointsToNext: Int?` (nextLevel.minimumPoints - points; nil at legend);
///      `progress: Double` = (points - level.minimumPoints) / (next.minimumPoints - level.minimumPoints) clamped 0...1, and 1.0 at legend.
///      `static func points(places: Int, verifiedPlaces: Int, countries: Int, continents: Int) -> Int` (the formula; negative inputs count as 0).
///      `init(points: Int)` (level / next / progress / pointsToNext from the points alone; the four counts are 0).
///      `static func compute(visits: [Visit], catalog: Catalog, homeCountry: String) -> TravelerRank`.
///      `static func levelUp(fromPoints before: Int, toPoints after: Int) -> TravelerLevel?`: the new (highest) level when `after`'s level is
///      above `before`'s level, else nil (same level, or a decrease).
struct TravelerRankTests {
    // MARK: Fixtures

    private static let t0 = Date(timeIntervalSince1970: 1_700_000_000)

    private static func visit(_ place: String, day: Int = 0, checkedIn: Bool = false) -> Visit {
        Visit(id: UUID(), placeID: place, visitedAt: nil, note: "", inscription: "", stampSeed: 0,
              createdAt: t0.addingTimeInterval(Double(day) * 86_400), updatedAt: t0, checkedInAt: checkedIn ? t0.addingTimeInterval(Double(day) * 86_400) : nil)
    }

    /// 20 countries on 6 continents (no Antarctica): the Journey sample "58 Places / 20 Countries / 6 Continents".
    private static let sampleCountries = ["FR", "DE", "IT", "ES", "GB", "US", "CA", "MX", "BR", "AR", "CL", "JP", "CN", "IN", "TH", "ZA", "EG", "KE", "AU", "NZ"]

    private static func catalog(_ places: [(id: String, codes: [String], retired: Bool)], aliases: [String: String] = [:]) throws -> Catalog {
        let rows = places.map { TestFixtures.place($0.id, "Place \($0.id)", $0.codes, "landmark", retired: $0.retired ? true : nil) }
        let codes = Set(places.flatMap(\.codes)).union(["US", "FR", "AQ"])
        let profiles = codes.sorted().map { "{\"countryCode\":\"\($0)\",\"name\":\"\($0)\",\"regionalLabel\":\"Parks\",\"hasNationalParks\":true}" }
        let a = aliases.isEmpty ? "" : ",\"aliases\":{" + aliases.sorted { $0.key < $1.key }.map { "\"\($0.key)\":\"\($0.value)\"" }.joined(separator: ",") + "}"
        return try Catalog.decode(from: Data("{\"places\":[\(rows.joined(separator: ","))],\"countries\":[\(profiles.joined(separator: ","))]\(a)}".utf8))
    }

    /// 58 places: the first 20 one per country, the next 38 spread over the same countries.
    private static func sample() throws -> (Catalog, [String]) {
        let places = (0..<58).map { i in (id: "s\(i)", codes: [sampleCountries[i % 20]], retired: false) }
        return (try catalog(places), places.map(\.id))
    }

    private static func rank(_ c: Catalog, _ visits: [Visit], home: String = "US") -> TravelerRank {
        TravelerRank.compute(visits: visits, catalog: c, homeCountry: home)
    }

    // MARK: The level table

    @Test func theSevenLevelsHaveTheirIndexIdNameAndMinimum() {
        let table: [(Int, String, String, Int)] = [(1, "beginner", "Beginner", 0), (2, "wanderer", "Wanderer", 10), (3, "explorer", "Explorer", 40),
                                                  (4, "traveler", "Traveler", 120), (5, "pathfinder", "Pathfinder", 300),
                                                  (6, "globetrotter", "Globetrotter", 700), (7, "legend", "Legend", 1500)]
        #expect(TravelerLevel.allCases.count == 7)
        for (level, row) in zip(TravelerLevel.allCases, table) {
            #expect(level.index == row.0 && level.rawValue == row.0, "\(row.2) index")
            #expect(level.id == row.1, "\(row.2) id")
            #expect(level.name == row.2, "\(row.2) name")
            #expect(level.minimumPoints == row.3, "\(row.2) minimum")
        }
        #expect(Set(TravelerLevel.allCases.map(\.id)).count == 7, "ids are unique and stable (UI picks art by level)")
        #expect(TravelerLevel.allCases.map(\.minimumPoints) == TravelerLevel.allCases.map(\.minimumPoints).sorted())
        #expect(TravelerLevel.beginner.next == .wanderer && TravelerLevel.globetrotter.next == .legend && TravelerLevel.legend.next == nil)
    }

    @Test(arguments: [(0, 1), (1, 1), (9, 1), (10, 2), (11, 2), (39, 2), (40, 3), (119, 3), (120, 4), (299, 4), (300, 5), (699, 5), (700, 6),
                      (1_499, 6), (1_500, 7), (1_501, 7), (1_000_000, 7)])
    func levelsChangeExactlyAtTheThresholds(_ c: (points: Int, level: Int)) {
        #expect(TravelerLevel.level(forPoints: c.points).index == c.level, "\(c.points) points")
        #expect(TravelerRank(points: c.points).level.index == c.level)
        #expect(TravelerRank(points: c.points).points == c.points)
    }

    @Test func negativePointsAreTheLowestLevel() {
        #expect(TravelerLevel.level(forPoints: -5) == .beginner)
    }

    // MARK: Points

    @Test func pointsAreAPlacePlusAVerifiedPlacePlusFivePerCountryPlusFifteenPerContinent() {
        #expect(TravelerRank.points(places: 0, verifiedPlaces: 0, countries: 0, continents: 0) == 0)
        #expect(TravelerRank.points(places: 1, verifiedPlaces: 0, countries: 0, continents: 0) == 1)
        #expect(TravelerRank.points(places: 0, verifiedPlaces: 1, countries: 0, continents: 0) == 1)
        #expect(TravelerRank.points(places: 0, verifiedPlaces: 0, countries: 1, continents: 0) == 5)
        #expect(TravelerRank.points(places: 0, verifiedPlaces: 0, countries: 0, continents: 1) == 15)
        #expect(TravelerRank.points(places: 58, verifiedPlaces: 0, countries: 20, continents: 6) == 248)
        #expect(TravelerRank.points(places: 58, verifiedPlaces: 10, countries: 20, continents: 6) == 258)
        #expect(TravelerRank.points(places: -3, verifiedPlaces: -1, countries: -2, continents: -1) == 0, "negative inputs count as 0")
    }

    // MARK: No visits

    @Test func noVisitsIsBeginnerWithZeroPoints() throws {
        let c = try Self.catalog([(id: "a", codes: ["US"], retired: false)])
        let r = Self.rank(c, [])
        #expect(r.points == 0 && r.level == .beginner && r.level.index == 1)
        #expect(r.places == 0 && r.verifiedPlaces == 0 && r.countries == 0 && r.continents == 0)
        #expect(r.nextLevel == .wanderer && r.pointsToNext == 10 && r.progress == 0)
    }

    // MARK: Counting rules

    @Test func theSamePlaceVisitedTwiceCountsOnce() throws {
        let c = try Self.catalog([(id: "a", codes: ["US"], retired: false)])
        let one = Self.rank(c, [Self.visit("a")]), two = Self.rank(c, [Self.visit("a", day: 1), Self.visit("a", day: 5)])
        #expect(one.places == 1 && one.countries == 1 && one.continents == 1 && one.points == 1 + 5 + 15)
        #expect(two == one)
    }

    @Test func anAliasedPairCountsOnce() throws {
        let c = try Self.catalog([(id: "kept", codes: ["FR"], retired: false), (id: "other", codes: ["FR"], retired: false)], aliases: ["old": "kept"])
        #expect(Self.rank(c, [Self.visit("old"), Self.visit("kept")]).places == 1)
        #expect(Self.rank(c, [Self.visit("old")]) == Self.rank(c, [Self.visit("kept")]))
        #expect(Self.rank(c, [Self.visit("old"), Self.visit("other")]).places == 2)
    }

    @Test func aCheckInCountsTheVerifiedPlaceOnceMore() throws {
        let c = try Self.catalog([(id: "a", codes: ["US"], retired: false), (id: "b", codes: ["US"], retired: false)])
        let plain = Self.rank(c, [Self.visit("a"), Self.visit("b")])
        let oneChecked = Self.rank(c, [Self.visit("a", checkedIn: true), Self.visit("b")])
        #expect(plain.verifiedPlaces == 0 && oneChecked.verifiedPlaces == 1 && oneChecked.points == plain.points + 1)
        // Several check-ins at one place (several visits, or the same place under an alias) are still +1.
        let many = Self.rank(c, [Self.visit("a", day: 1, checkedIn: true), Self.visit("a", day: 2, checkedIn: true), Self.visit("a", day: 3), Self.visit("b")])
        #expect(many == oneChecked)
        let both = Self.rank(c, [Self.visit("a", checkedIn: true), Self.visit("b", checkedIn: true)])
        #expect(both.verifiedPlaces == 2 && both.points == plain.points + 2)
    }

    @Test func aCheckInOnAnAliasedDuplicateVerifiesTheKeptPlace() throws {
        let c = try Self.catalog([(id: "kept", codes: ["FR"], retired: false)], aliases: ["old": "kept"])
        let r = Self.rank(c, [Self.visit("old", checkedIn: true), Self.visit("kept")])
        #expect(r.places == 1 && r.verifiedPlaces == 1)
    }

    @Test func countriesAndContinentsFollowTheJourneyDefinitions() throws {
        let c = try Self.catalog([
            (id: "us1", codes: ["US"], retired: false), (id: "us2", codes: ["US"], retired: false), (id: "ca", codes: ["CA"], retired: false),
            (id: "fr", codes: ["FR"], retired: false), (id: "de", codes: ["DE"], retired: false), (id: "jp", codes: ["JP"], retired: false),
            (id: "ru", codes: ["RU"], retired: false),
            (id: "aq", codes: ["AQ"], retired: false), (id: "gone", codes: ["BR"], retired: true),
            (id: "shared", codes: ["FR", "US"], retired: false),
        ])
        // Two US places and Canada: 2 countries, 1 continent (North America).
        let na = Self.rank(c, [Self.visit("us1"), Self.visit("us2"), Self.visit("ca")])
        #expect(na.places == 3 && na.countries == 2 && na.continents == 1 && na.points == 3 + 10 + 15)
        // France and Germany share Europe.
        #expect(Self.rank(c, [Self.visit("fr"), Self.visit("de")]).continents == 1)
        #expect(Self.rank(c, [Self.visit("fr"), Self.visit("jp")]).continents == 2)
        // Russia is counted like any visited place (hidden by scope or not): a country and a continent.
        let ru = Self.rank(c, [Self.visit("ru")])
        #expect(ru.places == 1 && ru.countries == 1 && ru.continents == 1 && ru.points == 21)
        // Antarctica: a place and a country, but not one of the six medal continents.
        let aq = Self.rank(c, [Self.visit("aq")])
        #expect(aq.places == 1 && aq.countries == 1 && aq.continents == 0 && aq.points == 6)
        // A retired place and an unknown id count for nothing.
        #expect(Self.rank(c, [Self.visit("gone"), Self.visit("nope")]).points == 0)
        // A multi-country place counts for its primary country: the home country when it is listed, else the first (Journey rule).
        #expect(Self.rank(c, [Self.visit("shared")], home: "US").countries == 1)
        #expect(Self.rank(c, [Self.visit("shared"), Self.visit("us1")], home: "US").countries == 1, "shared is US for a US home")
        #expect(Self.rank(c, [Self.visit("shared"), Self.visit("us1")], home: "FR").countries == 2, "shared is FR for a FR home")
    }

    // MARK: The sample from the Journey

    @Test func theSampleOf58PlacesTwentyCountriesSixContinentsIsATraveler() throws {
        let (c, ids) = try Self.sample()
        let r = Self.rank(c, ids.map { Self.visit($0) })
        #expect(r.places == 58 && r.countries == 20 && r.continents == 6 && r.verifiedPlaces == 0)
        #expect(r.points == 58 + 100 + 90 && r.points == 248)
        #expect(r.level == .traveler && r.level.name == "Traveler" && r.level.index == 4)
        #expect(r.nextLevel == .pathfinder && r.pointsToNext == 52)
        #expect(abs(r.progress - (248.0 - 120.0) / (300.0 - 120.0)) < 1e-12)
    }

    @Test func tenCheckedInPlacesAddTenPoints() throws {
        let (c, ids) = try Self.sample()
        let visits = ids.enumerated().map { Self.visit($1, checkedIn: $0 < 10) }
        let r = Self.rank(c, visits)
        #expect(r.verifiedPlaces == 10 && r.points == 258 && r.level == .traveler && r.pointsToNext == 42)
    }

    // MARK: Progress inside a level

    @Test func progressIsTheShareOfTheWayToTheNextLevelClampedToZeroAndOne() {
        #expect(TravelerRank(points: 10).progress == 0 && TravelerRank(points: 10).pointsToNext == 30)
        #expect(TravelerRank(points: 25).progress == 0.5 && TravelerRank(points: 25).pointsToNext == 15)
        let r39 = TravelerRank(points: 39)
        #expect(abs(r39.progress - 29.0 / 30.0) < 1e-12)
        #expect(r39.pointsToNext == 1)
        #expect(TravelerRank(points: 40).progress == 0 && TravelerRank(points: 40).level == .explorer)
        #expect(TravelerRank(points: 0).progress == 0 && TravelerRank(points: 0).pointsToNext == 10)
        for p in stride(from: 0, through: 1_600, by: 7) {
            let r = TravelerRank(points: p)
            #expect((0.0...1.0).contains(r.progress), "\(p): \(r.progress)")
            if let next = r.nextLevel { #expect(r.pointsToNext == next.minimumPoints - p && r.pointsToNext! > 0) }
        }
        #expect(TravelerRank(points: -4).level == .beginner && TravelerRank(points: -4).progress == 0, "negative points clamp")
    }

    @Test func theTopLevelHasNoNextLevel() {
        for p in [1_500, 1_501, 5_000, 100_000] {
            let r = TravelerRank(points: p)
            #expect(r.level == .legend && r.nextLevel == nil && r.pointsToNext == nil && r.progress == 1.0, "\(p)")
        }
    }

    // MARK: Derived, monotonic

    @Test func addingAVisitNeverLowersPointsOrLevelAndRemovingOneCan() throws {
        let (c, ids) = try Self.sample()
        var visits: [Visit] = []
        var last = Self.rank(c, visits)
        for (i, id) in ids.enumerated() {
            visits.append(Self.visit(id, day: i, checkedIn: i % 3 == 0))
            let r = Self.rank(c, visits)
            #expect(r.points >= last.points && r.level.index >= last.level.index, "after \(i + 1) places: \(last.points) -> \(r.points)")
            last = r
        }
        #expect(last.points > 248, "with check-ins: \(last.points)")
        // Removing a visit (derived, no memory) can lower it: drop the only visit of a country.
        let without = visits.filter { $0.placeID != "s0" }
        #expect(Self.rank(c, without).points < last.points)
        let dropMost = Array(visits.prefix(5))
        #expect(Self.rank(c, dropMost).level.index < last.level.index, "fewer visits, lower level (no memory)")
        // The same visits in any order give the same rank.
        #expect(Self.rank(c, visits.reversed()) == last)
    }

    // MARK: Level up

    @Test func aLevelUpReturnsTheNewLevelOnlyWhenTheLevelIncreased() {
        #expect(TravelerRank.levelUp(fromPoints: 9, toPoints: 10) == .wanderer)
        #expect(TravelerRank.levelUp(fromPoints: 39, toPoints: 40) == .explorer)
        #expect(TravelerRank.levelUp(fromPoints: 1_499, toPoints: 1_500) == .legend)
        #expect(TravelerRank.levelUp(fromPoints: 10, toPoints: 39) == nil, "same level")
        #expect(TravelerRank.levelUp(fromPoints: 5, toPoints: 5) == nil)
        #expect(TravelerRank.levelUp(fromPoints: 40, toPoints: 39) == nil, "a decrease is not a level up")
        #expect(TravelerRank.levelUp(fromPoints: 1_500, toPoints: 3_000) == nil, "already at the top")
        #expect(TravelerRank.levelUp(fromPoints: 0, toPoints: 0) == nil)
    }

    @Test func severalLevelsAtOnceReturnTheHighest() {
        #expect(TravelerRank.levelUp(fromPoints: 0, toPoints: 300) == .pathfinder)
        #expect(TravelerRank.levelUp(fromPoints: 5, toPoints: 800) == .globetrotter)
        #expect(TravelerRank.levelUp(fromPoints: 0, toPoints: 10_000) == .legend)
        #expect(TravelerRank.levelUp(fromPoints: 119, toPoints: 120) == .traveler)
    }

    // MARK: Filters and scope-independence (review additions)

    /// Raw catalog rows (JSON) for the cases that need flags the fixture helper does not write.
    private static func rawCatalog(_ rows: [String], aliases: [String: String] = [:]) throws -> Catalog {
        let codes = ["US", "FR", "DE", "JP", "RU", "SA", "CA", "BR"]
        let profiles = codes.map { "{\"countryCode\":\"\($0)\",\"name\":\"\($0)\",\"regionalLabel\":\"Parks\",\"hasNationalParks\":true}" }
        let a = aliases.isEmpty ? "" : ",\"aliases\":{" + aliases.sorted { $0.key < $1.key }.map { "\"\($0.key)\":\"\($0.value)\"" }.joined(separator: ",") + "}"
        return try Catalog.decode(from: Data("{\"places\":[\(rows.joined(separator: ","))],\"countries\":[\(profiles.joined(separator: ","))]\(a)}".utf8))
    }

    private static func row(_ id: String, _ codes: [String], featured: Bool? = nil, countryOnly: Bool = false, retired: Bool = false) -> String {
        let f = featured.map { ",\"rps_featured\":\($0)" } ?? ""
        let r = retired ? ",\"retired\":true" : ""
        let o = countryOnly ? ",\"countryOnly\":true" : ""
        return "{\"id\":\"\(id)\",\"name\":\"Place \(id)\",\"countryCodes\":[\(codes.map { "\"\($0)\"" }.joined(separator: ","))],\"kind\":\"landmark\",\"subtype\":\"x\",\"biome\":\"forest\",\"latitude\":10,\"longitude\":20\(f)\(r)\(o)}"
    }

    /// Check-ins are counted after the retired / unknown filter: a check-in at a place that does not count earns nothing.
    @Test func aCheckInAtARetiredOrUnknownPlaceEarnsNothing() throws {
        let c = try Self.rawCatalog([Self.row("live", ["US"]), Self.row("gone", ["BR"], retired: true)],
                                    aliases: ["oldgone": "gone", "ghost": "nowhere"])
        let r = Self.rank(c, [Self.visit("gone", checkedIn: true), Self.visit("nope", checkedIn: true),
                              Self.visit("oldgone", checkedIn: true), Self.visit("ghost", checkedIn: true)])
        #expect(r.places == 0 && r.verifiedPlaces == 0 && r.countries == 0 && r.continents == 0 && r.points == 0, "\(r)")
        // Next to a live place, the dead check-ins still add nothing.
        let mixed = Self.rank(c, [Self.visit("live"), Self.visit("gone", checkedIn: true), Self.visit("ghost", checkedIn: true)])
        #expect(mixed.places == 1 && mixed.verifiedPlaces == 0 && mixed.points == 1 + 5 + 15)
    }

    /// Visited places count whatever the scope or the featured flag: a non-featured place and a globally hidden (country-only, Russian)
    /// place count in places, countries, continents and points like any other.
    @Test func nonFeaturedAndCountryOnlyPlacesCountLikeAnyOther() throws {
        let c = try Self.rawCatalog([
            Self.row("feat", ["US"], featured: true),                       // North America
            Self.row("plain", ["JP"], featured: false),                     // Asia, not featured
            Self.row("only", ["SA"], featured: true, countryOnly: true),    // Asia too, hidden from Global by the flag
            Self.row("ru", ["RU"], featured: false),                        // Europe, hidden by country and not featured
        ])
        let r = Self.rank(c, ["feat", "plain", "only", "ru"].map { Self.visit($0, checkedIn: true) })
        #expect(r.places == 4 && r.verifiedPlaces == 4 && r.countries == 4)
        #expect(r.continents == 3, "North America, Asia, Europe")
        #expect(r.points == 4 + 4 + 20 + 45)
        let hiddenOnly = Self.rank(c, [Self.visit("only"), Self.visit("ru")])
        #expect(hiddenOnly.places == 2 && hiddenOnly.countries == 2 && hiddenOnly.continents == 2 && hiddenOnly.points == 2 + 10 + 30)
        let plainOnly = Self.rank(c, [Self.visit("plain")])
        #expect(plainOnly.points == 1 + 5 + 15, "a non-featured place counts")
    }

    /// A multi-country place whose codes do not include the home country counts for its first code; one with no code at all is a place only.
    @Test func theHomeCountryFallbackAndAPlaceWithoutACountry() throws {
        let c = try Self.rawCatalog([Self.row("multi", ["FR", "DE"]), Self.row("de", ["DE"]), Self.row("nocode", [])])
        #expect(Self.rank(c, [Self.visit("multi")], home: "US").countries == 1, "home not listed: the first code")
        #expect(Self.rank(c, [Self.visit("multi"), Self.visit("de")], home: "US").countries == 2, "FR (first code) and DE")
        #expect(Self.rank(c, [Self.visit("multi"), Self.visit("de")], home: "DE").countries == 1, "home listed: DE for both")
        let none = Self.rank(c, [Self.visit("nocode")], home: "US")
        #expect(none.places == 1 && none.countries == 0 && none.continents == 0 && none.points == 1)
    }
}
