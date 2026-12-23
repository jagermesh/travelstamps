import Testing
import Foundation
@testable import RoampassCore

// Assumed Core API:
//   struct GeoPosition { latitude, longitude, horizontalAccuracy: Double }        // see SuggestPlaceMailTests
//   enum CheckInBasis { case boundary, areaRadius, typeRadius }
//   struct CheckInMatch: Equatable { let place: Place; let distance: Double; let basis: CheckInBasis }   // metres
//   struct NearbyPlace: Equatable { let place: Place; let distance: Double }                              // metres
//   struct CheckInMatcher {
//       init(catalog: Catalog, boundaries: GeoBoundaries = GeoBoundaries(), areasKm2: [String: Double] = [:])
//       func matches(at: GeoPosition) -> [CheckInMatch]                      // sorted by distance, then popularity (higher first), then id
//       func nearby(to: GeoPosition, within: Double = 30_000, limit: Int) -> [NearbyPlace]
//       static func tolerance(accuracy: Double) -> Double                    // clamp(accuracy, 0...100); negative / NaN -> 0
//       static func radius(subtype: String, areaKm2: Double?) -> (meters: Double, basis: CheckInBasis)
//   }
struct CheckInMatchTests {
    typealias G = GeoFixture
    static let mpd = GeoFixture.metersPerDegree

    /// A place at (lat, lon); `pop` is the catalog popularity, `feat` false hides it from every list.
    static func place(_ id: String, lat: Double = 45, lon: Double = 10, subtype: String = "castle", pop: Int = 0,
                      feat: Bool = true, kind: String = "landmark", retired: Bool = false) -> String {
        "{\"id\":\"\(id)\",\"name\":\"Name \(id)\",\"countryCodes\":[\"US\"],\"kind\":\"\(kind)\",\"subtype\":\"\(subtype)\","
        + "\"biome\":\"forest\",\"latitude\":\(lat),\"longitude\":\(lon),\"pop\":\(pop)"
        + (feat ? "" : ",\"rps_featured\":false") + (retired ? ",\"retired\":true" : "") + "}"
    }

    /// Latitude `meters` north of `lat`.
    static func north(_ lat: Double, _ meters: Double) -> Double { lat + meters / mpd }

    static func pos(_ lat: Double, _ lon: Double = 10, acc: Double = 0) -> GeoPosition {
        GeoPosition(latitude: lat, longitude: lon, horizontalAccuracy: acc)
    }

    static func matcher(_ places: [String], boundaries: [String: String] = [:], areas: [String: Double] = [:]) throws -> CheckInMatcher {
        let features = boundaries.sorted { $0.key < $1.key }.map { G.feature($0.key, $0.value) }
        return CheckInMatcher(catalog: try TestFixtures.catalog(places: places), boundaries: GeoBoundaries.parse(G.collection(features)),
                              areasKm2: areas)
    }

    private func ids(_ m: [CheckInMatch]) -> [String] { m.map(\.place.id) }

    // MARK: Tolerance and radius tables

    @Test(arguments: [(0.0, 0.0), (25.0, 25.0), (100.0, 100.0), (250.0, 100.0), (-5.0, 0.0), (Double.nan, 0.0), (Double.infinity, 100.0)])
    func toleranceIsAccuracyClampedToZeroAndOneHundred(_ c: (Double, Double)) {
        #expect(CheckInMatcher.tolerance(accuracy: c.0) == c.1)
    }

    static let typeRadii: [(String, Double)] = [
        ("castle", 1000), ("monument", 1000), ("tower", 1000), ("skyscraper", 1000), ("gate", 1000), ("bridge", 1000),
        ("temple", 1000), ("mosque", 1000), ("lighthouse", 1000), ("cave", 1000), ("waterfall", 1000),
        ("archaeological_site", 1000), ("landmark", 1000),
        // Cathedrals and basilicas were "temple" (1,000 m) before they got their own subtypes: same radius.
        ("cathedral", 1000), ("basilica", 1000),
        ("mountain", 4000), ("city", 25000), ("capital", 25000), ("world_heritage", 2000),
        ("state_park", 5000), ("regional_park", 5000), ("nature_park", 5000), ("provincial_park", 5000),
        ("national_park", 10000), ("national_forest", 10000), ("wilderness", 10000), ("wildlife_refuge", 10000),
        ("nature_reserve", 10000), ("marine_protected_area", 10000), ("national_monument", 10000),
        ("national_recreation_area", 10000), ("national_preserve", 10000),
        ("something_new", 2000), ("", 2000),
    ]

    @Test(arguments: ["cathedral", "basilica", "tower", "skyscraper"])
    func cathedralBasilicaTowerAndSkyscraperShareTheTempleRadius(_ subtype: String) {
        let temple = CheckInMatcher.radius(subtype: "temple", areaKm2: nil)
        let r = CheckInMatcher.radius(subtype: subtype, areaKm2: nil)
        #expect(temple.meters == 1000 && r.meters == temple.meters && r.basis == .typeRadius, "\(subtype)")
    }

    @Test(arguments: typeRadii)
    func typeRadiusTable(_ c: (String, Double)) {
        let r = CheckInMatcher.radius(subtype: c.0, areaKm2: nil)
        #expect(r.meters == c.1 && r.basis == .typeRadius, "\(c.0)")
    }

    @Test(arguments: [(100.0, 5641.9), (1.0, 1000.0), (0.0, 1000.0), (10.0, 1784.1), (1_000_000.0, 50000.0), (7_854.0, 50000.0)])
    func areaRadiusIsTheEquivalentCircleClamped(_ c: (Double, Double)) {
        let r = CheckInMatcher.radius(subtype: "national_park", areaKm2: c.0)
        #expect(r.basis == .areaRadius)
        #expect(abs(r.meters - c.1) < 1, "\(c.0) km2 -> \(r.meters)")
    }

    @Test(arguments: [Double.nan, -4])
    func unusableAreasFallBackToTheTypeRadius(_ area: Double) {
        let r = CheckInMatcher.radius(subtype: "mountain", areaKm2: area)
        #expect(r.meters == 4000 && r.basis == .typeRadius)
    }

    // MARK: Radius matching

    @Test(arguments: typeRadii)
    func positionJustInsideTheTypeRadiusMatchesAndJustOutsideDoesNot(_ c: (String, Double)) throws {
        let m = try Self.matcher([Self.place("p", subtype: c.0)])
        let inside = m.matches(at: Self.pos(Self.north(45, c.1 - 50)))
        #expect(ids(inside) == ["p"], "\(c.0) inside")
        #expect(abs((inside.first?.distance ?? 0) - (c.1 - 50)) < 10)
        #expect(inside.first?.basis == .typeRadius)
        #expect(m.matches(at: Self.pos(Self.north(45, c.1 + 200))).isEmpty, "\(c.0) outside")
    }

    @Test(arguments: ["city", "capital"])
    func cityAndCapitalCoverTheMetroAreaUpTo25Km(_ subtype: String) throws {
        let m = try Self.matcher([Self.place("p", subtype: subtype, kind: "landmark")])
        let suburb = m.matches(at: Self.pos(Self.north(45, 21_000)))
        #expect(ids(suburb) == ["p"] && suburb.first?.basis == .typeRadius, "21 km out in the suburbs")
        #expect(abs((suburb.first?.distance ?? 0) - 21_000) < 50)
        #expect(m.matches(at: Self.pos(Self.north(45, 30_000))).isEmpty, "30 km is not here")
        #expect(CheckInMatcher.radius(subtype: subtype, areaKm2: nil).meters == 25_000)
        // An area still wins over the type radius, with the usual clamp.
        let small = try Self.matcher([Self.place("p", subtype: subtype)], areas: ["p": 100])
        #expect(small.matches(at: Self.pos(Self.north(45, 21_000))).isEmpty, "area radius (5.6 km) applies, not the metro radius")
    }

    @Test(arguments: ["castle", "landmark", "mountain", "world_heritage", "national_park", "something_new"])
    func otherSubtypesAreUnaffectedByTheMetroRadius(_ subtype: String) throws {
        let m = try Self.matcher([Self.place("p", subtype: subtype)])
        #expect(m.matches(at: Self.pos(Self.north(45, 21_000))).isEmpty, "\(subtype) at 21 km")
        #expect(CheckInMatcher.radius(subtype: subtype, areaKm2: nil).meters <= 10_000)
    }

    @Test func accuracyWidensTheRadiusUpToOneHundredMetres() throws {
        let m = try Self.matcher([Self.place("p", subtype: "castle")])
        #expect(m.matches(at: Self.pos(Self.north(45, 1_050), acc: 0)).isEmpty)
        #expect(ids(m.matches(at: Self.pos(Self.north(45, 1_050), acc: 60))) == ["p"])
        #expect(m.matches(at: Self.pos(Self.north(45, 1_150), acc: 60)).isEmpty)
        #expect(ids(m.matches(at: Self.pos(Self.north(45, 1_090), acc: 5_000))) == ["p"], "capped at 100 m")
        #expect(m.matches(at: Self.pos(Self.north(45, 1_130), acc: 5_000)).isEmpty, "capped at 100 m")
        #expect(m.matches(at: Self.pos(Self.north(45, 1_050), acc: -50)).isEmpty, "negative = 0")
        #expect(m.matches(at: Self.pos(Self.north(45, 1_050), acc: .nan)).isEmpty, "NaN = 0")
    }

    @Test func areaFromTheCatalogDetailsWinsOverTheType() throws {
        let m = try Self.matcher([Self.place("p", subtype: "castle")], areas: ["p": 100])      // 5.64 km radius
        let r = m.matches(at: Self.pos(Self.north(45, 5_500)))
        #expect(ids(r) == ["p"] && r.first?.basis == .areaRadius)
        #expect(m.matches(at: Self.pos(Self.north(45, 5_800))).isEmpty)
        // Tiny area: clamped up to 1 km.
        let tiny = try Self.matcher([Self.place("p", subtype: "national_park")], areas: ["p": 0.5])
        #expect(ids(tiny.matches(at: Self.pos(Self.north(45, 950)))) == ["p"])
        #expect(tiny.matches(at: Self.pos(Self.north(45, 1_200))).isEmpty)
    }

    // MARK: Boundary matching

    @Test func insideABoundaryMatchesWithZeroDistanceAndBoundaryBasis() throws {
        // The coordinate is far from the position; only the boundary matters.
        let m = try Self.matcher([Self.place("p", lat: 51, lon: 11, subtype: "national_park")],
                                 boundaries: ["p": G.polygon(G.box(10, 50, 10.1, 50.1))])
        let r = m.matches(at: Self.pos(50.05, 10.05))
        #expect(ids(r) == ["p"] && r.first?.distance == 0 && r.first?.basis == .boundary)
        #expect(m.matches(at: Self.pos(51, 11)).isEmpty, "near the coordinate but outside the boundary")
    }

    @Test func outsideWithinToleranceMatchesWithTheDistance() throws {
        let m = try Self.matcher([Self.place("p", lat: 50.05, lon: 10.05)], boundaries: ["p": G.polygon(G.box(10, 50, 10.1, 50.1))])
        let lat = Self.north(50.1, 50)
        let near = m.matches(at: Self.pos(lat, 10.05, acc: 60))
        #expect(ids(near) == ["p"] && near.first?.basis == .boundary)
        #expect(abs((near.first?.distance ?? 0) - 50) < 5)
        #expect(m.matches(at: Self.pos(lat, 10.05, acc: 40)).isEmpty)
        #expect(m.matches(at: Self.pos(lat, 10.05, acc: 0)).isEmpty)
        #expect(m.matches(at: Self.pos(Self.north(50.1, 130), 10.05, acc: 1_000)).isEmpty, "tolerance is capped at 100 m")
        #expect(ids(m.matches(at: Self.pos(Self.north(50.1, 90), 10.05, acc: 1_000))) == ["p"])
    }

    @Test func aBoundaryReplacesTheRadiusAndAreaRules() throws {
        // Position 500 m from the coordinate (inside the castle radius) but outside the tiny boundary.
        let m = try Self.matcher([Self.place("p", lat: 45, lon: 10)], boundaries: ["p": G.polygon(G.box(10.5, 45.5, 10.6, 45.6))],
                                 areas: ["p": 100])
        #expect(m.matches(at: Self.pos(Self.north(45, 500))).isEmpty)
    }

    @Test func holesOfABoundaryAreNotInside() throws {
        let m = try Self.matcher([Self.place("p", lat: 50.5, lon: 10.5)], boundaries: ["p": G.holed])
        #expect(ids(m.matches(at: Self.pos(50.1, 10.1))) == ["p"])
        #expect(m.matches(at: Self.pos(50.5, 10.5)).isEmpty, "inside the hole and far from its edge")
    }

    // MARK: All places, ordering

    @Test func everyCatalogPlaceMatchesRegardlessOfFeaturedOrInterests() throws {
        let m = try Self.matcher([Self.place("a", feat: false), Self.place("b", kind: "national"), Self.place("c", subtype: "cave", feat: false)])
        #expect(Set(ids(m.matches(at: Self.pos(45)))) == ["a", "b", "c"])
    }

    @Test func sortedByDistanceThenPopularityThenId() throws {
        let m = try Self.matcher([
            Self.place("far", lat: Self.north(45, 600), pop: 99),
            Self.place("near", lat: Self.north(45, 100), pop: 1),
            Self.place("tieLow", lat: 45, pop: 5), Self.place("tieHigh", lat: 45, pop: 50), Self.place("tieHigh2", lat: 45, pop: 50),
        ])
        let r = m.matches(at: Self.pos(45))
        #expect(ids(r) == ["tieHigh", "tieHigh2", "tieLow", "near", "far"])
        #expect(r.map(\.distance) == r.map(\.distance).sorted())
    }

    @Test func boundaryAndRadiusMatchesAreOrderedTogetherByDistance() throws {
        let m = try Self.matcher([Self.place("rad", lat: Self.north(45, 300)), Self.place("poly", lat: 60, lon: 60)],
                                 boundaries: ["poly": G.polygon(G.box(9.9, 44.9, 10.1, 45.1))])
        #expect(ids(m.matches(at: Self.pos(45))) == ["poly", "rad"])
    }

    @Test func alreadyVisitedPlacesStillMatchBecauseTheMatcherKnowsNoVisits() throws {
        let m = try Self.matcher([Self.place("a")])
        #expect(ids(m.matches(at: Self.pos(45))) == ["a"])
        #expect(ids(m.matches(at: Self.pos(45))) == ["a"], "repeatable")
    }

    // MARK: Invalid coordinates

    @Test(arguments: [(90.0, 10.0), (-90.0, 10.0), (91.0, 10.0), (45.0, 181.0), (45.0, -181.0), (Double.nan, 10.0), (45.0, Double.nan),
                      (Double.infinity, 10.0), (45.0, -Double.infinity)])
    func invalidOrPolarCoordinatesGiveNoMatchesAndNoCrash(_ c: (Double, Double)) throws {
        let m = try Self.matcher([Self.place("a", lat: 89.99, lon: 10), Self.place("b", lat: -89.99, lon: 10), Self.place("c")])
        #expect(m.matches(at: Self.pos(c.0, c.1)).isEmpty)
        #expect(m.nearby(to: Self.pos(c.0, c.1), within: 30_000, limit: 5).isEmpty)
    }

    @Test func emptyCatalogAndNoBoundariesAreFine() throws {
        let m = CheckInMatcher(catalog: try TestFixtures.catalog(places: []))
        #expect(m.matches(at: Self.pos(45)).isEmpty)
        #expect(m.nearby(to: Self.pos(45), within: 30_000, limit: 5).isEmpty)
    }

    // MARK: Nothing here: nearby

    @Test func nearbyListsTheClosestPlacesAndExcludesTheMatches() throws {
        let m = try Self.matcher([
            Self.place("here"), Self.place("n5", lat: Self.north(45, 5_000)), Self.place("n12", lat: Self.north(45, 12_000)),
            Self.place("n29", lat: Self.north(45, 29_000)), Self.place("n31", lat: Self.north(45, 31_000)),
        ])
        let p = Self.pos(45)
        #expect(m.matches(at: p).map(\.place.id) == ["here"])
        let near = m.nearby(to: p, within: 30_000, limit: 10)
        #expect(near.map(\.place.id) == ["n5", "n12", "n29"])
        #expect(abs(near[0].distance - 5_000) < 50 && abs(near[2].distance - 29_000) < 100)
        #expect(m.nearby(to: p, within: 30_000, limit: 2).map(\.place.id) == ["n5", "n12"])
        #expect(m.nearby(to: p, within: 30_000, limit: 0).isEmpty)
        #expect(m.nearby(to: p, within: 6_000, limit: 10).map(\.place.id) == ["n5"])
    }

    @Test func nearbyUsesTheDistanceToTheBoundaryWhenThereIsOne() throws {
        // The coordinate is 200 km away but the boundary starts 10 km north of the position.
        let m = try Self.matcher([Self.place("big", lat: 47, lon: 10), Self.place("pt", lat: Self.north(45, 20_000))],
                                 boundaries: ["big": G.polygon(G.box(9, Self.north(45, 10_000), 11, 46))])
        let near = m.nearby(to: Self.pos(45), within: 30_000, limit: 5)
        #expect(near.map(\.place.id) == ["big", "pt"])
        #expect(abs(near[0].distance - 10_000) < 100)
    }

    @Test func nearbySortsByDistanceAndIgnoresFeaturedFlags() throws {
        let m = try Self.matcher([Self.place("b", lat: Self.north(45, 9_000), feat: false), Self.place("a", lat: Self.north(45, 8_000)),
                                  Self.place("c", lat: Self.north(45, 9_500), subtype: "national_park", kind: "national")])
        let near = m.nearby(to: Self.pos(Self.north(45, -4_000)), within: 30_000, limit: 5)
        #expect(near.map(\.place.id) == ["a", "b", "c"])
        #expect(near.map(\.distance) == near.map(\.distance).sorted())
    }

    // MARK: Performance (real catalog, no geo file)

    @Test func matchingTheRealCatalogIsFast() throws {
        let catalog = try CatalogDataTests.load()
        let matcher = CheckInMatcher(catalog: catalog)
        let spots = [(48.8584, 2.2945), (40.6892, -74.0445), (-33.8568, 151.2153), (36.1069, -112.1129), (0.0, 0.0), (64.1, -21.9)]
        for s in spots { _ = matcher.matches(at: Self.pos(s.0, s.1, acc: 20)); _ = matcher.nearby(to: Self.pos(s.0, s.1), within: 30_000, limit: 10) }
        let clock = ContinuousClock()
        var worst = Duration.zero
        for round in 0..<10 {
            for s in spots {
                let start = clock.now
                let r = matcher.matches(at: Self.pos(s.0 + Double(round) * 0.001, s.1, acc: 20))
                let n = matcher.nearby(to: Self.pos(s.0 + Double(round) * 0.001, s.1), within: 30_000, limit: 10)
                worst = max(worst, clock.now - start)
                #expect(r.count + n.count >= 0)
            }
        }
        #expect(worst < .milliseconds(200), "slowest call: \(worst)")
        // Sanity: the Eiffel Tower area has something to check in at or near it.
        let paris = matcher.matches(at: Self.pos(48.8584, 2.2945, acc: 20)).count + matcher.nearby(to: Self.pos(48.8584, 2.2945), within: 30_000, limit: 5).count
        #expect(paris > 0)
    }
}
