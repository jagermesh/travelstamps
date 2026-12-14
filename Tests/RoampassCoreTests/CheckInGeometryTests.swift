import Testing
import Foundation
@testable import RoampassCore

// Assumed Core API (to be implemented in Roampass/Core):
//   struct PlaceBoundary { func contains(latitude: Double, longitude: Double) -> Bool
//                          func distanceMeters(latitude: Double, longitude: Double) -> Double }   // 0 when inside or on the edge
//   struct GeoBoundaries { static func parse(_ data: Data) -> GeoBoundaries      // never throws, skips bad features
//                          var count: Int; func boundary(for placeID: String) -> PlaceBoundary?
//                          init(_ boundaries: [String: PlaceBoundary] = [:]) }
//   Boundary of a feature: all polygons of Polygon / MultiPolygon, each with holes. Coordinates are [lon, lat].
enum GeoFixture {
    /// Metres per degree of latitude on the mean-radius sphere.
    static let metersPerDegree = 6_371_000.0 * Double.pi / 180

    static func ring(_ pts: [(Double, Double)]) -> String {   // pts are (lon, lat)
        "[" + pts.map { "[\($0.0),\($0.1)]" }.joined(separator: ",") + "]"
    }

    static func box(_ lon0: Double, _ lat0: Double, _ lon1: Double, _ lat1: Double) -> String {
        ring([(lon0, lat0), (lon1, lat0), (lon1, lat1), (lon0, lat1), (lon0, lat0)])
    }

    static func polygon(_ rings: String...) -> String { "{\"type\":\"Polygon\",\"coordinates\":[\(rings.joined(separator: ","))]}" }

    static func feature(_ id: String?, _ geometry: String) -> String {
        let idPart = id.map { "\"id\":\"\($0)\"," } ?? ""
        return "{\"type\":\"Feature\",\(idPart)\"properties\":{},\"geometry\":\(geometry)}"
    }

    static func collection(_ features: [String]) -> Data {
        Data("{\"type\":\"FeatureCollection\",\"features\":[\(features.joined(separator: ","))]}".utf8)
    }

    /// Square 10..11 E, 50..51 N with the hole 10.4..10.6, 50.4..50.6.
    static let holed = polygon(box(10, 50, 11, 51), box(10.4, 50.4, 10.6, 50.6))
}

struct CheckInGeometryTests {
    typealias G = GeoFixture

    private func boundary(_ geometry: String, id: String = "a") throws -> PlaceBoundary {
        try #require(GeoBoundaries.parse(G.collection([G.feature(id, geometry)])).boundary(for: id))
    }

    // MARK: Parsing

    @Test func parsesPolygonAndMultiPolygonByFeatureId() throws {
        let multi = "{\"type\":\"MultiPolygon\",\"coordinates\":[[\(G.box(0, 0, 1, 1))],[\(G.box(5, 5, 6, 6))]]}"
        let b = GeoBoundaries.parse(G.collection([G.feature("wd:1", G.polygon(G.box(10, 50, 11, 51))), G.feature("wd:2", multi)]))
        #expect(b.count == 2)
        #expect(b.boundary(for: "wd:1") != nil && b.boundary(for: "wd:2") != nil)
        #expect(b.boundary(for: "wd:3") == nil)
        let m = try #require(b.boundary(for: "wd:2"))
        #expect(m.contains(latitude: 0.5, longitude: 0.5))
        #expect(m.contains(latitude: 5.5, longitude: 5.5))
        #expect(!m.contains(latitude: 3, longitude: 3))
    }

    @Test func unknownGeometriesAndMalformedFeaturesAreSkipped() {
        let good = G.feature("ok", G.polygon(G.box(0, 0, 1, 1)))
        let features = [
            G.feature("pt", "{\"type\":\"Point\",\"coordinates\":[1,2]}"),
            G.feature("line", "{\"type\":\"LineString\",\"coordinates\":[[0,0],[1,1]]}"),
            G.feature("gc", "{\"type\":\"GeometryCollection\",\"geometries\":[]}"),
            G.feature(nil, G.polygon(G.box(0, 0, 1, 1))),                                  // no id
            G.feature("short", G.polygon("[[0,0],[1,1]]")),                                 // ring with fewer than 3 points
            G.feature("text", "{\"type\":\"Polygon\",\"coordinates\":[[[\"a\",\"b\"],[1,1],[2,2]]]}"),
            G.feature("nogeom", "null"),
            "{\"type\":\"Feature\",\"id\":\"nogeomkey\"}",
            "42", "null", "\"x\"", "[]",
            good,
        ]
        let b = GeoBoundaries.parse(G.collection(features))
        #expect(b.count == 1)
        #expect(b.boundary(for: "ok") != nil)
        for id in ["pt", "line", "gc", "short", "text", "nogeom", "nogeomkey"] { #expect(b.boundary(for: id) == nil, "\(id)") }
    }

    @Test(arguments: ["", "not json", "[]", "{}", "{\"type\":\"FeatureCollection\"}", "{\"features\":42}", "{\"features\":[]}"])
    func garbageInputGivesAnEmptySet(_ text: String) {
        let b = GeoBoundaries.parse(Data(text.utf8))
        #expect(b.count == 0)
        #expect(b.boundary(for: "x") == nil)
    }

    // MARK: Point in boundary

    @Test func insideOutsideAndBoundaryPointsOfASquare() throws {
        let b = try boundary(G.polygon(G.box(10, 50, 11, 51)))
        #expect(b.contains(latitude: 50.5, longitude: 10.5))
        #expect(!b.contains(latitude: 51.5, longitude: 10.5))
        #expect(!b.contains(latitude: 50.5, longitude: 9.5))
        #expect(!b.contains(latitude: 49.9999, longitude: 10.5))
        // Edges and vertices count as inside.
        for p in [(50.0, 10.5), (51.0, 10.5), (50.5, 10.0), (50.5, 11.0), (50.0, 10.0), (51.0, 11.0)] {
            #expect(b.contains(latitude: p.0, longitude: p.1), "\(p)")
        }
    }

    @Test func holesAreRespected() throws {
        let b = try boundary(G.holed)
        #expect(b.contains(latitude: 50.1, longitude: 10.1))
        #expect(!b.contains(latitude: 50.5, longitude: 10.5), "centre of the hole")
        #expect(b.contains(latitude: 50.4, longitude: 10.5), "the hole's edge belongs to the boundary")
        #expect(b.contains(latitude: 50.4, longitude: 10.4))
    }

    @Test func concaveShapesWork() throws {
        // U shape: the notch (10.4..10.6, 50.4..51) is outside.
        let u = G.ring([(10, 50), (11, 50), (11, 51), (10.6, 51), (10.6, 50.4), (10.4, 50.4), (10.4, 51), (10, 51), (10, 50)])
        let b = try boundary(G.polygon(u))
        #expect(b.contains(latitude: 50.2, longitude: 10.5))
        #expect(b.contains(latitude: 50.8, longitude: 10.2))
        #expect(!b.contains(latitude: 50.8, longitude: 10.5))
    }

    @Test func ringsMayBeUnclosedOrClockwise() throws {
        let cw = G.ring([(10, 50), (10, 51), (11, 51), (11, 50)])
        let b = try boundary(G.polygon(cw))
        #expect(b.contains(latitude: 50.5, longitude: 10.5))
        #expect(!b.contains(latitude: 52, longitude: 10.5))
    }

    @Test func aBoundaryAroundTheAntimeridianBasicCase() throws {
        // Ring given with longitudes beyond 180 (179..181): a point at 179.5 and at -179.5 (= 180.5) are inside.
        let b = try boundary(G.polygon(G.box(179, 10, 181, 11)))
        #expect(b.contains(latitude: 10.5, longitude: 179.5))
        #expect(!b.contains(latitude: 10.5, longitude: 178))
    }

    // MARK: Distance

    @Test func distanceIsZeroInsideAndMetresOutside() throws {
        let b = try boundary(G.polygon(G.box(10, 50, 11, 51)))
        #expect(b.distanceMeters(latitude: 50.5, longitude: 10.5) == 0)
        #expect(b.distanceMeters(latitude: 50, longitude: 10.5) == 0)
        let north = 1000 / G.metersPerDegree
        #expect(abs(b.distanceMeters(latitude: 51 + north, longitude: 10.5) - 1000) < 15)
        #expect(abs(b.distanceMeters(latitude: 49 + 1 - north, longitude: 10.5) - 1000) < 15)
        // Diagonal from a corner is farther than along an edge.
        let corner = b.distanceMeters(latitude: 51 + north, longitude: 11 + north)
        #expect(corner > 1000 && corner < 1700)
    }

    @Test func distanceInsideAHoleIsToTheHoleEdge() throws {
        let b = try boundary(G.holed)
        let toEdge = b.distanceMeters(latitude: 50.5, longitude: 10.5)
        // From the hole's centre (50.5, 10.5) the nearest edges are the longitude ones: 0.1 degree of longitude
        // is shorter than 0.1 degree of latitude by cos(latitude).
        let expected = 0.1 * G.metersPerDegree * cos(50.5 * Double.pi / 180)
        #expect(toEdge > 0, "inside a hole is not inside the boundary")
        #expect(abs(toEdge - expected) < 0.02 * expected)
    }
}
