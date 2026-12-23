import Foundation

/// A position fix, plain data (no CoreLocation in Core). `horizontalAccuracy` is in metres.
struct GeoPosition: Equatable, Sendable {
    var latitude: Double
    var longitude: Double
    var horizontalAccuracy: Double

    init(latitude: Double, longitude: Double, horizontalAccuracy: Double) {
        self.latitude = latitude
        self.longitude = longitude
        self.horizontalAccuracy = horizontalAccuracy
    }

    /// Finite, strictly between the poles, longitude within +-180.
    var isValid: Bool {
        latitude.isFinite && longitude.isFinite && abs(latitude) < 90 && abs(longitude) <= 180
    }
}

enum Geo {
    /// Mean Earth radius in metres.
    static let radius = 6_371_000.0
    static let metersPerDegree = radius * Double.pi / 180

    /// Great-circle distance in metres.
    static func distance(_ lat1: Double, _ lon1: Double, _ lat2: Double, _ lon2: Double) -> Double {
        let r = Double.pi / 180
        let dLat = (lat2 - lat1) * r, dLon = (lon2 - lon1) * r
        let a = sin(dLat / 2) * sin(dLat / 2) + cos(lat1 * r) * cos(lat2 * r) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * radius * asin(min(1, a.squareRoot()))
    }
}

/// The boundary of a place: every polygon of a Polygon / MultiPolygon, each with holes. Edges and vertices count as inside.
struct PlaceBoundary: Sendable {
    struct Ring: Sendable {
        /// (lon, lat) pairs.
        let points: [(x: Double, y: Double)]
        let minX: Double, maxX: Double, minY: Double, maxY: Double

        init?(_ points: [(x: Double, y: Double)]) {
            guard points.count >= 3 else { return nil }
            self.points = points
            minX = points.map(\.x).min()!; maxX = points.map(\.x).max()!
            minY = points.map(\.y).min()!; maxY = points.map(\.y).max()!
        }
    }
    struct Polygon: Sendable { let outer: Ring; let holes: [Ring] }

    let polygons: [Polygon]
    let minLat: Double, maxLat: Double, minLon: Double, maxLon: Double

    init?(polygons: [Polygon]) {
        guard !polygons.isEmpty else { return nil }
        self.polygons = polygons
        minLat = polygons.map(\.outer.minY).min()!; maxLat = polygons.map(\.outer.maxY).max()!
        minLon = polygons.map(\.outer.minX).min()!; maxLon = polygons.map(\.outer.maxX).max()!
    }

    // MARK: Point in polygon

    private enum Location { case outside, edge, inside }

    private static func locate(_ x: Double, _ y: Double, in ring: Ring) -> Location {
        guard x >= ring.minX - 1e-12, x <= ring.maxX + 1e-12, y >= ring.minY - 1e-12, y <= ring.maxY + 1e-12 else { return .outside }
        let pts = ring.points
        var inside = false
        var j = pts.count - 1
        for i in 0..<pts.count {
            let a = pts[j], b = pts[i]
            // On the segment?
            let cross = (x - a.x) * (b.y - a.y) - (y - a.y) * (b.x - a.x)
            if abs(cross) <= 1e-12,
               x >= min(a.x, b.x) - 1e-12, x <= max(a.x, b.x) + 1e-12, y >= min(a.y, b.y) - 1e-12, y <= max(a.y, b.y) + 1e-12 {
                return .edge
            }
            if (a.y > y) != (b.y > y), x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x { inside.toggle() }
            j = i
        }
        return inside ? .inside : .outside
    }

    private func contains(x: Double, y: Double) -> Bool {
        for polygon in polygons {
            switch Self.locate(x, y, in: polygon.outer) {
            case .outside: continue
            case .edge: return true
            case .inside:
                // Inside the outer ring: excluded only strictly inside a hole (a hole's edge belongs to the boundary).
                if !polygon.holes.contains(where: { Self.locate(x, y, in: $0) == .inside }) { return true }
            }
        }
        return false
    }

    /// Rings may use longitudes beyond +-180 (a shape across the antimeridian): the position is also tried 360 degrees away.
    private func shifts() -> [Double] {
        var s = [0.0]
        if maxLon > 180 { s.append(360) }
        if minLon < -180 { s.append(-360) }
        return s
    }

    func contains(latitude: Double, longitude: Double) -> Bool {
        shifts().contains { contains(x: longitude + $0, y: latitude) }
    }

    // MARK: Distance

    /// Quick lower-bound test: false when the bounding box is farther than `meters` from the point.
    func mayBeWithin(latitude: Double, longitude: Double, meters: Double) -> Bool {
        let dLat = meters / Geo.metersPerDegree
        if latitude < minLat - dLat || latitude > maxLat + dLat { return false }
        let cosLat = max(0.01, cos(latitude * Double.pi / 180))
        let dLon = meters / (Geo.metersPerDegree * cosLat)
        return shifts().contains { longitude + $0 >= minLon - dLon && longitude + $0 <= maxLon + dLon }
    }

    /// 0 when inside or on the edge, else the distance in metres to the nearest edge (holes included).
    func distanceMeters(latitude: Double, longitude: Double) -> Double {
        if contains(latitude: latitude, longitude: longitude) { return 0 }
        let kx = Geo.metersPerDegree * cos(latitude * Double.pi / 180), ky = Geo.metersPerDegree
        var best = Double.infinity
        for shift in shifts() {
            let px = longitude + shift
            for polygon in polygons {
                for ring in [polygon.outer] + polygon.holes {
                    let pts = ring.points
                    var j = pts.count - 1
                    for i in 0..<pts.count {
                        let a = pts[j], b = pts[i]
                        j = i
                        // Local equirectangular plane centred on the point.
                        let ax = (a.x - px) * kx, ay = (a.y - latitude) * ky
                        let bx = (b.x - px) * kx, by = (b.y - latitude) * ky
                        let dx = bx - ax, dy = by - ay
                        let len2 = dx * dx + dy * dy
                        let t = len2 == 0 ? 0 : max(0, min(1, -(ax * dx + ay * dy) / len2))
                        let cx = ax + t * dx, cy = ay + t * dy
                        best = min(best, (cx * cx + cy * cy).squareRoot())
                    }
                }
            }
        }
        return best
    }
}

/// Optional bundled boundaries (the `geo` table of `roampass.sqlite`; `geo.json` is the same data as a GeoJSON FeatureCollection keyed by the feature `id` = place id).
struct GeoBoundaries: Sendable {
    private let boundaries: [String: PlaceBoundary]

    init(_ boundaries: [String: PlaceBoundary] = [:]) { self.boundaries = boundaries }

    var count: Int { boundaries.count }
    func boundary(for placeID: String) -> PlaceBoundary? { boundaries[placeID] }
    var placeIDs: [String] { Array(boundaries.keys) }

    /// Never throws: unknown geometries and malformed features are skipped; garbage gives an empty set.
    static func parse(_ data: Data) -> GeoBoundaries {
        guard let root = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) as? [String: Any],
              let features = root["features"] as? [Any] else { return GeoBoundaries() }
        var result: [String: PlaceBoundary] = [:]
        for case let feature as [String: Any] in features {
            guard let id = feature["id"] as? String, !id.isEmpty,
                  let geometry = feature["geometry"] as? [String: Any],
                  let type = geometry["type"] as? String else { continue }
            var polygons: [PlaceBoundary.Polygon] = []
            switch type {
            case "Polygon":
                if let p = polygon(geometry["coordinates"]) { polygons.append(p) }
            case "MultiPolygon":
                for p in (geometry["coordinates"] as? [Any]) ?? [] { if let p = polygon(p) { polygons.append(p) } }
            default: continue
            }
            if let b = PlaceBoundary(polygons: polygons) { result[id] = b }
        }
        return GeoBoundaries(result)
    }

    /// Reads the `geo` table of the bundled database (`place_id`, `geometry` = the GeoJSON geometry as JSON text). Same polygon rules
    /// as `parse`, but a row the JSON reader would skip is a damaged database: `invalidValue(placeID:column: "geometry")`.
    init(databaseAt url: URL) throws {
        let reader = try CatalogDatabaseReader.open(url, requiring: ["geo"])
        var result: [String: PlaceBoundary] = [:]
        try reader.forEachRow("SELECT place_id, geometry FROM geo") { s in
            guard let id = CatalogDatabaseReader.text(s, 0), !id.isEmpty else {
                throw CatalogDatabaseError.invalidValue(placeID: CatalogDatabaseReader.text(s, 0) ?? "", column: "place_id")
            }
            guard let text = CatalogDatabaseReader.text(s, 1), let boundary = Self.boundary(fromGeometryText: text) else {
                throw CatalogDatabaseError.invalidValue(placeID: id, column: "geometry")
            }
            result[id] = boundary
        }
        self.init(result)
    }

    /// nil unless the text is a Polygon or MultiPolygon with at least one polygon and every polygon and ring valid.
    private static func boundary(fromGeometryText text: String) -> PlaceBoundary? {
        guard let geometry = (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? [String: Any],
              let type = geometry["type"] as? String else { return nil }
        var polygons: [PlaceBoundary.Polygon] = []
        switch type {
        case "Polygon":
            guard let p = polygon(geometry["coordinates"]) else { return nil }
            polygons.append(p)
        case "MultiPolygon":
            guard let list = geometry["coordinates"] as? [Any] else { return nil }
            for item in list {
                guard let p = polygon(item) else { return nil }
                polygons.append(p)
            }
        default: return nil
        }
        return PlaceBoundary(polygons: polygons)
    }

    private static func polygon(_ value: Any?) -> PlaceBoundary.Polygon? {
        guard let rings = value as? [Any], !rings.isEmpty else { return nil }
        var parsed: [PlaceBoundary.Ring] = []
        for r in rings {
            guard let ring = ring(r) else { return nil }
            parsed.append(ring)
        }
        return PlaceBoundary.Polygon(outer: parsed[0], holes: Array(parsed.dropFirst()))
    }

    private static func ring(_ value: Any) -> PlaceBoundary.Ring? {
        guard let coordinates = value as? [Any] else { return nil }
        var points: [(x: Double, y: Double)] = []
        points.reserveCapacity(coordinates.count)
        for c in coordinates {
            guard let pair = c as? [Any], pair.count >= 2,
                  let x = (pair[0] as? NSNumber)?.doubleValue, let y = (pair[1] as? NSNumber)?.doubleValue,
                  !(pair[0] is String), x.isFinite, y.isFinite else { return nil }
            points.append((x, y))
        }
        return PlaceBoundary.Ring(points)
    }
}
