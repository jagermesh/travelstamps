import Testing
import Foundation
@testable import RoampassCore

struct MapExtentTests {
    static func pl(_ id: String, _ lat: Double, _ lon: Double, retired: Bool = false) -> String {
        let extra = retired ? ",\"retired\":true" : ""
        return "{\"id\":\"\(id)\",\"name\":\"Name \(id)\",\"countryCodes\":[\"US\"],\"kind\":\"national\","
            + "\"subtype\":\"x\",\"biome\":\"forest\",\"latitude\":\(lat),\"longitude\":\(lon)\(extra)}"
    }

    static func cat(_ places: [String]) throws -> Catalog { try TestFixtures.catalog(places: places) }

    // MARK: mapExtent

    @Test func extentOfNoIdsIsNil() throws {
        let c = try Self.cat([Self.pl("a", 1, 1)])
        #expect(c.mapExtent(of: []) == nil)
    }

    @Test func extentOfUnknownIdsIsNil() throws {
        let c = try Self.cat([Self.pl("a", 1, 1)])
        #expect(c.mapExtent(of: ["nope", "wd:nothing"]) == nil)
    }

    @Test func extentOfRetiredOnlyIsNil() throws {
        let c = try Self.cat([Self.pl("gone", 1, 1, retired: true)])
        #expect(c.mapExtent(of: ["gone"]) == nil)
    }

    @Test func extentOfOnePlaceIsItsPoint() throws {
        let c = try Self.cat([Self.pl("a", 12.5, -33.25)])
        let e = try #require(c.mapExtent(of: ["a"]))
        #expect(e.minLatitude == 12.5 && e.maxLatitude == 12.5)
        #expect(e.minLongitude == -33.25 && e.maxLongitude == -33.25)
    }

    @Test func extentIsTheBoundingBoxOfTheGivenPlacesOnly() throws {
        let c = try Self.cat([Self.pl("a", 10, 20), Self.pl("b", -5, 40), Self.pl("c", 30, -15), Self.pl("other", 80, 170)])
        let e = try #require(c.mapExtent(of: ["a", "b", "c"]))
        #expect(e.minLatitude == -5 && e.maxLatitude == 30)
        #expect(e.minLongitude == -15 && e.maxLongitude == 40)
    }

    @Test func extentIgnoresRetiredAndUnknownIds() throws {
        let c = try Self.cat([Self.pl("a", 10, 20), Self.pl("b", 12, 25), Self.pl("gone", 70, 100, retired: true)])
        let e = try #require(c.mapExtent(of: ["a", "b", "gone", "wd:nope"]))
        #expect(e.minLatitude == 10 && e.maxLatitude == 12)
        #expect(e.minLongitude == 20 && e.maxLongitude == 25)
    }
}
