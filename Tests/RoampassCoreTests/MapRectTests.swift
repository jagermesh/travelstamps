import Testing
import Foundation
@testable import RoampassCore

// `MapRect` (proposed pure value type, Core): the visible map rectangle in degrees. Bounds are inclusive on every edge.
// Antimeridian: a rectangle with minLon > maxLon wraps through +-180 (it covers minLon...180 and -180...maxLon).
// Latitude is never wrapped: minLat > maxLat is an empty rectangle that contains nothing.
//
// API ASSUMED (new):
//   struct MapRect: Equatable, Sendable { var minLat, maxLat, minLon, maxLon: Double
//       init(minLat:maxLat:minLon:maxLon:)   func contains(lat: Double, lon: Double) -> Bool }
struct MapRectTests {
    private let box = MapRect(minLat: 0, maxLat: 10, minLon: 20, maxLon: 40)

    @Test func aPointInsideIsContained() {
        #expect(box.contains(lat: 5, lon: 30))
    }

    @Test func pointsOutsideOnEachSideAreNotContained() {
        #expect(!box.contains(lat: -0.001, lon: 30))
        #expect(!box.contains(lat: 10.001, lon: 30))
        #expect(!box.contains(lat: 5, lon: 19.999))
        #expect(!box.contains(lat: 5, lon: 40.001))
    }

    @Test func everyEdgeAndCornerIsInclusive() {
        #expect(box.contains(lat: 0, lon: 30) && box.contains(lat: 10, lon: 30))
        #expect(box.contains(lat: 5, lon: 20) && box.contains(lat: 5, lon: 40))
        #expect(box.contains(lat: 0, lon: 20) && box.contains(lat: 10, lon: 40))
    }

    @Test func aRectangleCrossingTheAntimeridianCoversBothSides() {
        let r = MapRect(minLat: -10, maxLat: 10, minLon: 170, maxLon: -170)
        #expect(r.contains(lat: 0, lon: 175) && r.contains(lat: 0, lon: -175))
        #expect(r.contains(lat: 0, lon: 180) && r.contains(lat: 0, lon: -180))
        #expect(r.contains(lat: 0, lon: 170) && r.contains(lat: 0, lon: -170), "wrapped edges are inclusive")
        #expect(!r.contains(lat: 0, lon: 0) && !r.contains(lat: 0, lon: 169.9) && !r.contains(lat: 0, lon: -169.9))
        #expect(!r.contains(lat: 11, lon: 175), "latitude still bounds a wrapped rectangle")
    }

    @Test func aRectangleNotCrossingTheAntimeridianDoesNotWrap() {
        let r = MapRect(minLat: -10, maxLat: 10, minLon: -170, maxLon: 170)
        #expect(r.contains(lat: 0, lon: 0))
        #expect(!r.contains(lat: 0, lon: 175) && !r.contains(lat: 0, lon: -175))
    }

    @Test func theWholeWorldContainsEveryPointIncludingThePoles() {
        let w = MapRect(minLat: -90, maxLat: 90, minLon: -180, maxLon: 180)
        for (lat, lon) in [(0.0, 0.0), (90, 180), (-90, -180), (-90, 180), (45, -179.99)] {
            #expect(w.contains(lat: lat, lon: lon), "\(lat),\(lon)")
        }
    }

    @Test func aPointRectangleContainsExactlyThatPoint() {
        let r = MapRect(minLat: 5, maxLat: 5, minLon: 7, maxLon: 7)
        #expect(r.contains(lat: 5, lon: 7))
        #expect(!r.contains(lat: 5.0001, lon: 7) && !r.contains(lat: 5, lon: 7.0001))
    }

    @Test func aLineRectangleKeepsOnlyItsLine() {
        let r = MapRect(minLat: 5, maxLat: 5, minLon: 0, maxLon: 10)
        #expect(r.contains(lat: 5, lon: 3) && !r.contains(lat: 5.5, lon: 3))
    }

    @Test func anInvertedLatitudeRangeContainsNothing() {
        let r = MapRect(minLat: 10, maxLat: 0, minLon: 20, maxLon: 40)
        #expect(!r.contains(lat: 5, lon: 30) && !r.contains(lat: 0, lon: 30) && !r.contains(lat: 10, lon: 30))
    }

    @Test func equalRectanglesCompareEqual() {
        #expect(box == MapRect(minLat: 0, maxLat: 10, minLon: 20, maxLon: 40))
        #expect(box != MapRect(minLat: 0, maxLat: 10, minLon: 20, maxLon: 41))
    }

    @Test func unnormalizedLongitudesAreNotWrapped() {
        let wide = MapRect(minLat: -10, maxLat: 10, minLon: -190, maxLon: 190)
        #expect(wide.contains(lat: 0, lon: 0) && wide.contains(lat: 0, lon: 180) && wide.contains(lat: 0, lon: -180))
        let past = MapRect(minLat: -10, maxLat: 10, minLon: 170, maxLon: 190)
        #expect(past.contains(lat: 0, lon: 175) && past.contains(lat: 0, lon: 180) && !past.contains(lat: 0, lon: 0))
        let line = MapRect(minLat: -10, maxLat: 10, minLon: 30, maxLon: 30)
        #expect(line.contains(lat: 0, lon: 30) && !line.contains(lat: 0, lon: 30.001))
        let tall = MapRect(minLat: -100, maxLat: 100, minLon: -180, maxLon: 180)
        #expect(tall.contains(lat: 90, lon: 0) && tall.contains(lat: -90, lon: 0))
    }

    @Test func aRectangleWithANonFiniteBoundContainsNothing() {
        // EXPECTED RED for the infinite cases until MapRect treats any non-finite bound as an empty rectangle.
        let bad = [
            MapRect(minLat: .nan, maxLat: 10, minLon: 20, maxLon: 40), MapRect(minLat: 0, maxLat: .nan, minLon: 20, maxLon: 40),
            MapRect(minLat: 0, maxLat: 10, minLon: .nan, maxLon: 40), MapRect(minLat: 0, maxLat: 10, minLon: 20, maxLon: .nan),
            MapRect(minLat: -.infinity, maxLat: .infinity, minLon: 20, maxLon: 40),
            MapRect(minLat: 0, maxLat: 10, minLon: -.infinity, maxLon: .infinity),
            MapRect(minLat: 0, maxLat: 10, minLon: .infinity, maxLon: 40),
        ]
        for r in bad { #expect(!r.contains(lat: 5, lon: 30), "\(r)") }
        #expect(!box.contains(lat: .nan, lon: 30) && !box.contains(lat: 5, lon: .nan))
    }
}
