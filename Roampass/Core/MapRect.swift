import Foundation

/// The visible map rectangle in degrees. Every edge is inclusive. A rectangle with `minLon > maxLon` crosses the antimeridian (it covers
/// `minLon...180` and `-180...maxLon`); latitude never wraps, so `minLat > maxLat` is an empty rectangle.
struct MapRect: Equatable, Sendable {
    var minLat: Double
    var maxLat: Double
    var minLon: Double
    var maxLon: Double

    init(minLat: Double, maxLat: Double, minLon: Double, maxLon: Double) {
        self.minLat = minLat
        self.maxLat = maxLat
        self.minLon = minLon
        self.maxLon = maxLon
    }

    /// True when `minLon > maxLon` (the rectangle crosses +-180).
    var crossesAntimeridian: Bool { minLon > maxLon }

    /// False when any bound is NaN or infinite: such a rectangle is empty.
    var isValid: Bool { minLat.isFinite && maxLat.isFinite && minLon.isFinite && maxLon.isFinite }

    func contains(lat: Double, lon: Double) -> Bool {
        guard isValid else { return false }
        guard lat >= minLat, lat <= maxLat else { return false }
        return crossesAntimeridian ? (lon >= minLon || lon <= maxLon) : (lon >= minLon && lon <= maxLon)
    }
}
