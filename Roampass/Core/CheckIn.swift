import Foundation

enum CheckInBasis: Sendable { case boundary, areaRadius, typeRadius }

struct CheckInMatch: Equatable, Sendable {
    let place: Place
    /// Metres: 0 inside a boundary, else the distance to the boundary or to the place's coordinate.
    let distance: Double
    let basis: CheckInBasis
}

struct NearbyPlace: Equatable, Sendable {
    let place: Place
    let distance: Double
}

/// Finds the catalog places a position fix is "at": inside the place's boundary, or within a radius of its coordinate
/// (from the area when known, else from the subtype). Every non-retired place counts, whatever its featured flag.
struct CheckInMatcher: Sendable {
    private struct Entry: Sendable { let place: Place; let lat: Double; let lon: Double; let radius: (meters: Double, basis: CheckInBasis) }

    private let byLatitude: [Entry]          // places without a boundary, sorted by latitude
    private let bounded: [(place: Place, boundary: PlaceBoundary)]
    private let boundaryByID: [String: PlaceBoundary]
    private static let maxRadius = 50_000.0
    private static let maxTolerance = 100.0

    init(catalog: Catalog, boundaries: GeoBoundaries = GeoBoundaries(), areasKm2: [String: Double] = [:]) {
        var plain: [Entry] = []
        var withBoundary: [(Place, PlaceBoundary)] = []
        // A series umbrella is one arbitrary point for a whole series: its parts are the places to check in at.
        for p in catalog.places where !p.retired && !p.umbrella {
            if let b = boundaries.boundary(for: p.id) { withBoundary.append((p, b)); continue }
            plain.append(Entry(place: p, lat: p.latitude, lon: p.longitude, radius: Self.radius(subtype: p.subtype, areaKm2: areasKm2[p.id])))
        }
        plain.sort { $0.lat < $1.lat }
        byLatitude = plain
        bounded = withBoundary.map { (place: $0.0, boundary: $0.1) }
        boundaryByID = Dictionary(withBoundary.map { ($0.0.id, $0.1) }, uniquingKeysWith: { a, _ in a })
    }

    /// The position's accuracy in metres, clamped to 0...100; negative or NaN counts as 0.
    static func tolerance(accuracy: Double) -> Double {
        guard accuracy.isFinite || accuracy == .infinity else { return 0 }
        return min(max(accuracy, 0), maxTolerance)
    }

    /// Check-in radius: the equivalent circle of the area (clamped to 1...50 km), else by subtype.
    static func radius(subtype: String, areaKm2: Double?) -> (meters: Double, basis: CheckInBasis) {
        if let a = areaKm2, a.isFinite, a >= 0 {
            return (min(max((a / Double.pi).squareRoot() * 1000, 1000), maxRadius), .areaRadius)
        }
        let meters: Double
        switch subtype {
        case "castle", "monument", "tower", "skyscraper", "gate", "bridge", "temple", "mosque", "cathedral", "basilica", "lighthouse", "cave",
             "waterfall", "archaeological_site", "landmark": meters = 1000
        case "mountain": meters = 4000
        case "city", "capital": meters = 25_000
        case "world_heritage": meters = 2000
        case "state_park", "regional_park", "nature_park", "provincial_park": meters = 5000
        case "national_park", "national_forest", "wilderness", "wildlife_refuge", "nature_reserve", "marine_protected_area",
             "national_monument", "national_recreation_area", "national_preserve": meters = 10_000
        default: meters = 2000
        }
        return (meters, .typeRadius)
    }

    private func entries(near position: GeoPosition, meters: Double) -> ArraySlice<Entry> {
        let d = meters / Geo.metersPerDegree
        let lo = position.latitude - d, hi = position.latitude + d
        var a = 0, b = byLatitude.count
        while a < b { let m = (a + b) / 2; if byLatitude[m].lat < lo { a = m + 1 } else { b = m } }
        var end = a
        while end < byLatitude.count, byLatitude[end].lat <= hi { end += 1 }
        return byLatitude[a..<end]
    }

    private static func ordered(_ a: (Place, Double), _ b: (Place, Double)) -> Bool {
        if a.1 != b.1 { return a.1 < b.1 }
        if a.0.popularity != b.0.popularity { return a.0.popularity > b.0.popularity }
        return a.0.id < b.0.id
    }

    /// Metres from the position to the place: to its boundary when it has one (0 inside), else to its coordinate.
    /// Nil for an invalid position.
    func distance(from position: GeoPosition, to place: Place) -> Double? {
        guard position.isValid else { return nil }
        if let b = boundaryByID[place.id] { return b.distanceMeters(latitude: position.latitude, longitude: position.longitude) }
        return Geo.distance(position.latitude, position.longitude, place.latitude, place.longitude)
    }

    /// Places the position is at, nearest first, then by popularity (higher first), then id.
    func matches(at position: GeoPosition) -> [CheckInMatch] {
        guard position.isValid else { return [] }
        let tol = Self.tolerance(accuracy: position.horizontalAccuracy)
        var found: [CheckInMatch] = []
        for e in entries(near: position, meters: Self.maxRadius + tol) {
            let d = Geo.distance(position.latitude, position.longitude, e.lat, e.lon)
            if d <= e.radius.meters + tol { found.append(CheckInMatch(place: e.place, distance: d, basis: e.radius.basis)) }
        }
        for (place, boundary) in bounded {
            guard boundary.mayBeWithin(latitude: position.latitude, longitude: position.longitude, meters: tol) else { continue }
            let d = boundary.distanceMeters(latitude: position.latitude, longitude: position.longitude)
            if d <= tol { found.append(CheckInMatch(place: place, distance: d, basis: .boundary)) }
        }
        return found.sorted { Self.ordered(($0.place, $0.distance), ($1.place, $1.distance)) }
    }

    /// The closest places within `within` metres that the position is not at, nearest first.
    func nearby(to position: GeoPosition, within: Double = 30_000, limit: Int) -> [NearbyPlace] {
        guard position.isValid, limit > 0, within > 0 else { return [] }
        let here = Set(matches(at: position).map(\.place.id))
        var found: [(Place, Double)] = []
        for e in entries(near: position, meters: within) where !here.contains(e.place.id) {
            let d = Geo.distance(position.latitude, position.longitude, e.lat, e.lon)
            if d <= within { found.append((e.place, d)) }
        }
        for (place, boundary) in bounded where !here.contains(place.id) {
            guard boundary.mayBeWithin(latitude: position.latitude, longitude: position.longitude, meters: within) else { continue }
            let d = boundary.distanceMeters(latitude: position.latitude, longitude: position.longitude)
            if d <= within { found.append((place, d)) }
        }
        return found.sorted(by: Self.ordered).prefix(limit).map { NearbyPlace(place: $0.0, distance: $0.1) }
    }
}
