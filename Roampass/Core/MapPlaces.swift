import Foundation

/// The places of the non-umbrella, non-retired catalog that have a rating row, in the map order (best score descending, then folded
/// name, then id), plus a coarse latitude / longitude grid over them. Built once per catalog (the catalog never changes).
final class MapIndex: @unchecked Sendable {
    /// Rated places in map order; a "rank" below is an index into this array.
    let ranked: [Place]
    /// Best score per rank.
    let scores: [Double]
    /// Per grid cell, the ranks of its places, ascending (the cells are filled in rank order).
    private let cells: [Int: [Int32]]
    static let cellDegrees = 2.0
    private static let lonCells = 181

    init(places: [Place]) {
        var rated: [(place: Place, score: Double, name: String)] = []
        for p in places where !p.retired {
            if let s = p.rps?.best { rated.append((p, s, Catalog.fold(p.name))) }
        }
        rated.sort { a, b in
            if a.score != b.score { return a.score > b.score }
            if a.name != b.name { return a.name < b.name }
            return a.place.id < b.place.id
        }
        ranked = rated.map(\.place)
        scores = rated.map(\.score)
        var cells: [Int: [Int32]] = [:]
        for (i, p) in ranked.enumerated() { cells[Self.cell(lat: p.latitude, lon: p.longitude), default: []].append(Int32(i)) }
        self.cells = cells
    }

    /// Grid row / column of a coordinate, clamped to the grid; a non-finite input never reaches `Int(_:)` (it would trap).
    private static func latIndex(_ lat: Double) -> Int {
        let v = ((lat + 90) / cellDegrees).rounded(.down)
        return v.isNaN ? 0 : Int(min(90, max(0, v)))
    }
    private static func lonIndex(_ lon: Double) -> Int {
        let v = ((lon + 180) / cellDegrees).rounded(.down)
        return v.isNaN ? 0 : Int(min(Double(lonCells - 1), max(0, v)))
    }
    private static func cell(lat: Double, lon: Double) -> Int { latIndex(lat) * lonCells + lonIndex(lon) }

    /// The ranks (ascending) of the places in the grid cells that overlap `rect`; nil when the rectangle covers so many cells that a
    /// scan of `ranked` with an early exit is cheaper. A superset of the places inside the rectangle: callers check `contains`.
    func candidates(in rect: MapRect) -> [Int32]? {
        let (fromLon, toLon) = (Self.lonIndex(rect.minLon), Self.lonIndex(rect.maxLon))
        // A wrapped rectangle whose two parts meet in one cell is the whole longitude range (never scan a cell twice).
        let lonRanges: [(Int, Int)] = rect.crossesAntimeridian
            ? (toLon >= fromLon ? [(0, Self.lonCells - 1)] : [(fromLon, Self.lonCells - 1), (0, toLon)])
            : [(fromLon, toLon)]
        let (la, lb) = (Self.latIndex(rect.minLat), Self.latIndex(rect.maxLat))
        let count = (lb - la + 1) * lonRanges.reduce(0) { $0 + $1.1 - $1.0 + 1 }
        guard count <= 400 else { return nil }
        var out: [Int32] = []
        for la in la...lb {
            for (from, to) in lonRanges {
                for lo in from...to { if let ranks = cells[la * Self.lonCells + lo] { out.append(contentsOf: ranks) } }
            }
        }
        out.sort()
        return out
    }
}

/// Lock-protected, lazily built `MapIndex` shared by the copies of a catalog.
final class MapIndexCache: @unchecked Sendable {
    private let lock = NSLock()
    private var built: MapIndex?
    func index(_ places: () -> [Place]) -> MapIndex {
        lock.lock(); defer { lock.unlock() }
        if let built { return built }
        let made = MapIndex(places: places())
        built = made
        return made
    }
}

extension Catalog {
    /// The default number of unvisited places the map shows for a rectangle.
    static let mapDefaultLimit = 300

    /// The places the Explore map shows for the visible rectangle `rect` (owner decision 2026-12-23): the `limit` best-rated eligible
    /// UNVISITED places inside it, plus every eligible VISITED place inside it (visited places never use up the limit).
    ///
    /// Eligible: not retired; a series umbrella only when visited; in scope (Global leaves out country-only places, Home lists the home
    /// country; a visited place ignores the scope); in an enabled category (`Place.isShown(in:)`); with a `selected` chip, a member of
    /// that category (a chip outside `enabled` gives []). Rated = has any rating row; the score is the best over all rows, a stored 0
    /// counts, an unrated place is shown only when visited. Order: best score descending, unrated last, then folded name, then id.
    /// `visitedIDs` are raw visit ids (aliases resolve to the kept place; shown once).
    func mapPlaces(in rect: MapRect, scope: Scope, homeCountry: String, enabled: Set<Category>, selected: Category? = nil,
                   limit: Int = Catalog.mapDefaultLimit, visitedIDs: Set<String> = [],
                   isCancelled: (@Sendable () -> Bool)? = nil) -> [Place] {
        guard rect.isValid, rect.minLat <= rect.maxLat else { return [] }
        if let selected, !enabled.contains(selected) { return [] }
        func belongs(_ p: Place) -> Bool {
            p.isShown(in: enabled) && (selected.map { p.categories.contains($0) } ?? true)
        }
        let map = mapIndexCache.index { nonUmbrellaPlaces }

        // Visited places come first: any scope, any rating, still an enabled category, inside the rectangle, not retired. Aliases
        // resolve to the kept place and it is shown once. They are left out of the ranked scan below, so they never use up `limit`.
        var visitedShown: [Place] = []
        var visitedSeen = Set<String>()
        for raw in visitedIDs {
            guard let p = place(id: raw), visitedSeen.insert(p.id).inserted else { continue }
            guard !p.retired, rect.contains(lat: p.latitude, lon: p.longitude), belongs(p) else { continue }
            visitedShown.append(p)
        }

        // The best-rated eligible unvisited places inside the rectangle, in rank order.
        var top: [Int32] = []
        var stopped = false
        func take(_ rank: Int32) -> Bool {
            let p = map.ranked[Int(rank)]
            guard rect.contains(lat: p.latitude, lon: p.longitude) else { return false }
            guard !visitedSeen.contains(p.id) else { return false }
            guard scope == .home ? p.countryCodes.contains(homeCountry) : !p.isHidden(in: .global) else { return false }
            guard belongs(p) else { return false }
            top.append(rank)
            return true
        }
        func cancelled(_ n: Int) -> Bool {
            guard n & 4095 == 0, let isCancelled, isCancelled() else { return false }
            stopped = true
            return true
        }
        if limit > 0 {
            var n = 0
            if let near = map.candidates(in: rect) {
                for rank in near {
                    n += 1
                    if cancelled(n) { break }
                    if take(rank), top.count == limit { break }
                }
            } else {
                for rank in map.ranked.indices {
                    n += 1
                    if cancelled(n) { break }
                    if take(Int32(rank)), top.count == limit { break }
                }
            }
        }
        if stopped { return [] }

        var shown: [(place: Place, score: Double?, name: String)] = top.map { (map.ranked[Int($0)], map.scores[Int($0)], "") }
        let extra = visitedShown.map { (place: $0, score: $0.rps?.best, name: "") }
        guard !extra.isEmpty else { return shown.map(\.place) }
        shown += extra
        // Merge in the one order (the top part is already in it; the few visited places are placed by their own keys).
        let keyed = shown.map { (place: $0.place, score: $0.score, name: Catalog.fold($0.place.name)) }
        return keyed.sorted { a, b in
            switch (a.score, b.score) {
            case let (x?, y?) where x != y: return x > y
            case (nil, .some): return false
            case (.some, nil): return true
            default: break
            }
            if a.name != b.name { return a.name < b.name }
            return a.place.id < b.place.id
        }.map(\.place)
    }
}
