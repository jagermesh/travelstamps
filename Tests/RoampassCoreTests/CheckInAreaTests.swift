import Testing
import Foundation
@testable import RoampassCore

// Bug: Store/CheckInService.loadAreas decoded details.json looking for the key `areaKm2`, but the data key is `areaSquareKm`, so the
// area table handed to CheckInMatcher(areasKm2:) was always empty and every place got its subtype radius (national_park 10 km) instead of
// the area-equivalent circle (up to 50 km). The fix builds the table from the details store in Core, which is testable.
// Assumed Core API:
//   enum CheckInAreas { static func table(from catalog: DetailsCatalog, placeIDs: [String]) -> [String: Double] }
//     placeID -> areaSquareKm for the given ids whose details have a positive finite area; unknown ids, missing areas, zero,
//     negative, NaN and infinite areas are left out. Duplicated ids are harmless. The result feeds CheckInMatcher(areasKm2:).
// Measured (details.sqlite and the old details.json agree: 10,329 records have areaSquareKm, all positive and finite; geo.json has only 2 boundaries):
//   empty table: Yellowstone wd:Q351 (8,983.5 km2, national_park) gets radius 10,000 m, basis .typeRadius;
//   real table : radius 50,000 m (clamped), basis .areaRadius; Grand Canyon wd:Q220289 (4,862.9 km2) gets 39,343 m;
//   Lake District wd:Q11811449 (2,172 km2) 26,294 m; Great Smoky Mountains wd:Q464004 (2,114.2 km2) 25,942 m.
struct CheckInAreaTests {
    private func details(_ area: Double?) -> PlaceDetails {
        var d = try! DetailsFixtures.record("\"inceptionYear\":1900")
        d.areaSquareKm = area
        return d
    }

    // MARK: The pure table

    @Test func theTableHoldsPositiveFiniteAreasOfTheRequestedPlacesOnly() {
        let c = DetailsCatalog(records: ["a": details(100), "b": details(0.5), "none": details(nil), "zero": details(0), "neg": details(-3),
                                         "nan": details(.nan), "inf": details(.infinity), "unrequested": details(5)])
        let t = CheckInAreas.table(from: c, placeIDs: ["a", "b", "none", "zero", "neg", "nan", "inf", "missing", "a"])
        #expect(t == ["a": 100, "b": 0.5])
    }

    @Test func anEmptyRequestOrAnEmptyCatalogGivesAnEmptyTable() {
        #expect(CheckInAreas.table(from: DetailsCatalog(records: ["a": details(1)]), placeIDs: []).isEmpty)
        #expect(CheckInAreas.table(from: DetailsCatalog(records: [:]), placeIDs: ["a"]).isEmpty)
    }

    @Test func theTableUsesTheAreaSquareKmKeyOfTheDataNotAreaKm2() throws {
        // The data key is `areaSquareKm`; a record with the old wrong key `areaKm2` carries no area.
        let right = try DetailsCatalog.decode(from: DetailsFixtures.data("\"areaSquareKm\":1234.5"))
        let wrong = try DetailsCatalog.decode(from: DetailsFixtures.data("\"inceptionYear\":1900,\"areaKm2\":1234.5"))
        #expect(CheckInAreas.table(from: right, placeIDs: ["wd:Q1"]) == ["wd:Q1": 1234.5])
        #expect(CheckInAreas.table(from: wrong, placeIDs: ["wd:Q1"]).isEmpty)
    }

    @Test func theTableFeedsTheMatcherRadius() throws {
        let c = DetailsCatalog(records: ["big": details(8_983.5)])
        let table = CheckInAreas.table(from: c, placeIDs: ["big"])
        let r = CheckInMatcher.radius(subtype: "national_park", areaKm2: table["big"])
        #expect(r.basis == .areaRadius && r.meters == 50_000)
        #expect(CheckInMatcher.radius(subtype: "national_park", areaKm2: nil) == (10_000, .typeRadius))
    }

    // MARK: Real data

    /// details.sqlite is the single source of the details (details.json is no longer read).
    private static func realDetails() throws -> (catalog: DetailsCatalog, source: String) {
        (try DetailsCatalog(sqliteURL: DetailsDataTests.sqliteURL), "details.sqlite")
    }

    private static func realTable() throws -> (table: [String: Double], catalog: Catalog, source: String) {
        let (details, source) = try realDetails()
        let catalog = try CatalogDataTests.load()
        let live = catalog.places.filter { !$0.retired }.map(\.id)
        return (CheckInAreas.table(from: details, placeIDs: live), catalog, source)
    }

    @Test func theRealTableIsNotEmptyAndHoldsTheLargeParks() throws {
        let (table, catalog, source) = try Self.realTable()
        // Measured 10,329 records with an area (all live catalog places); keep a margin.
        #expect(table.count >= 9_000, "areas in the table: \(table.count) (\(source))")
        #expect(table.values.allSatisfy { $0 > 0 && $0.isFinite })
        #expect(table.keys.allSatisfy { catalog.place(id: $0) != nil })
        // (id, name, measured km2, lower, upper)
        for (id, name, lo, hi) in [("wd:Q351", "Yellowstone National Park", 8_000.0, 10_000.0), ("wd:Q220289", "Grand Canyon National Park", 4_000.0, 5_500.0),
                                   ("wd:Q242111", "Death Valley National Park", 12_000.0, 15_000.0), ("wd:Q464004", "Great Smoky Mountains National Park", 1_800.0, 2_400.0),
                                   ("wd:Q11811449", "Lake District National Park", 1_800.0, 2_500.0)] {
            let a = try #require(table[id], "\(name) (\(id)) has no area in the table (\(source))")
            #expect((lo...hi).contains(a), "\(name): \(a) km2 (\(source))")
        }
    }

    @Test func withTheRealTableTheMatcherSizesLargeParksByAreaNotByTheTypeRadius() throws {
        let (table, catalog, source) = try Self.realTable()
        let empty = CheckInMatcher(catalog: catalog), real = CheckInMatcher(catalog: catalog, areasKm2: table)
        // Yellowstone centre 44.6, -110.5; one degree of longitude there is about 79.2 km.
        let metersPerDegreeLon = Geo.metersPerDegree * cos(44.6 * .pi / 180)
        func at(_ metersEast: Double) -> GeoPosition { GeoPosition(latitude: 44.6, longitude: -110.5 + metersEast / metersPerDegreeLon, horizontalAccuracy: 0) }
        func yellowstone(_ m: CheckInMatcher, _ p: GeoPosition) -> CheckInMatch? { m.matches(at: p).first { $0.place.id == "wd:Q351" } }
        // Inside the old 10 km radius both agree on the place; the basis differs.
        #expect(yellowstone(empty, at(5_000))?.basis == .typeRadius, "empty table: type radius")
        #expect(yellowstone(real, at(5_000))?.basis == .areaRadius, "real table (\(source)): area radius")
        // 30 km from the centre: outside the type radius, inside the area radius (50 km).
        #expect(yellowstone(empty, at(30_000)) == nil, "empty table must not match at 30 km")
        let near = try #require(yellowstone(real, at(30_000)), "real table (\(source)) must match Yellowstone at 30 km")
        #expect(near.basis == .areaRadius && abs(near.distance - 30_000) < 300)
        // 60 km: outside the clamped 50 km area radius for both.
        #expect(yellowstone(empty, at(60_000)) == nil && yellowstone(real, at(60_000)) == nil)
        // Grand Canyon (4,862.9 km2 -> about 39.3 km): matched at 35 km with the table, not at 45 km, never with an empty table.
        let gcLat = 36.0553, gcLon = -112.122, perDegLon = Geo.metersPerDegree * cos(gcLat * .pi / 180)
        func gc(_ m: CheckInMatcher, _ east: Double) -> Bool {
            m.matches(at: GeoPosition(latitude: gcLat, longitude: gcLon + east / perDegLon, horizontalAccuracy: 0)).contains { $0.place.id == "wd:Q220289" }
        }
        #expect(gc(real, 35_000) && !gc(real, 45_000) && !gc(empty, 35_000))
    }

    @Test func theRadiusGrowsWithTheAreaForTheSameSubtypeUntilTheClamp() throws {
        let (table, catalog, _) = try Self.realTable()
        let small = try #require(table["wd:Q464004"]), large = try #require(table["wd:Q220289"]), huge = try #require(table["wd:Q351"])
        _ = catalog
        let rs = [small, large, huge].map { CheckInMatcher.radius(subtype: "national_park", areaKm2: $0).meters }
        #expect(rs[0] < rs[1] && rs[1] < rs[2] && rs[2] == 50_000, "\(rs)")
    }
}
