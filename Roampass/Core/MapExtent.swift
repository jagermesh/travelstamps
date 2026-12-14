import Foundation

/// Lat/lon box (the plain bounding box of some places; no antimeridian handling).
struct MapBounds: Equatable, Sendable {
    var minLatitude: Double
    var maxLatitude: Double
    var minLongitude: Double
    var maxLongitude: Double
}

extension Catalog {
    /// Plain min/max box of the given non-retired places; nil when none resolve. No antimeridian handling.
    func mapExtent(of ids: [String]) -> MapBounds? {
        var box: MapBounds?
        for id in ids {
            guard let p = place(id: id), !p.retired else { continue }
            if var b = box {
                b.minLatitude = min(b.minLatitude, p.latitude); b.maxLatitude = max(b.maxLatitude, p.latitude)
                b.minLongitude = min(b.minLongitude, p.longitude); b.maxLongitude = max(b.maxLongitude, p.longitude)
                box = b
            } else {
                box = MapBounds(minLatitude: p.latitude, maxLatitude: p.latitude,
                                minLongitude: p.longitude, maxLongitude: p.longitude)
            }
        }
        return box
    }
}
