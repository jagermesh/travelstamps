import Foundation

/// Lat/lon box. `minLongitude > maxLongitude` means the box crosses the antimeridian.
struct MapBounds: Equatable, Sendable {
    var minLatitude: Double
    var maxLatitude: Double
    var minLongitude: Double
    var maxLongitude: Double
}

/// A pin or a cluster on the map. A cluster (`count > 1`) has `placeID == nil` and id `cluster:<ix>:<iy>`.
struct MapItem: Equatable, Sendable, Identifiable {
    let id: String
    let placeID: String?
    let count: Int
    let visitedCount: Int
    /// Place kind, or the most frequent member kind of a cluster (ties: declaration order).
    let kind: PlaceKind
    let latitude: Double
    let longitude: Double
}

/// Non-retired places sorted by (latitude, longitude, id), in flat arrays. Built once per catalog.
final class MapIndex: @unchecked Sendable {
    let latitudes: [Double]
    let longitudes: [Double]
    let kinds: [UInt8]
    let featured: [Bool]
    /// Index into `Catalog.places`.
    let placeIndex: [Int32]

    init(places: [Place]) {
        var order = places.indices.filter { !places[$0].retired }
        order.sort { a, b in
            let p = places[a], q = places[b]
            if p.latitude != q.latitude { return p.latitude < q.latitude }
            if p.longitude != q.longitude { return p.longitude < q.longitude }
            return p.id < q.id
        }
        let allKinds = PlaceKind.allCases
        latitudes = order.map { places[$0].latitude }
        longitudes = order.map { places[$0].longitude }
        kinds = order.map { UInt8(allKinds.firstIndex(of: places[$0].kind) ?? 0) }
        featured = order.map { places[$0].isFeatured }
        placeIndex = order.map { Int32($0) }
    }
}

/// Lazy, thread-safe holder of the map index.
final class MapIndexBox: @unchecked Sendable {
    private let lock = NSLock()
    private var index: MapIndex?

    func get(_ places: [Place]) -> MapIndex {
        lock.lock()
        defer { lock.unlock() }
        if let index { return index }
        let built = MapIndex(places: places)
        index = built
        return built
    }
}

extension Catalog {
    /// Places in `bounds` as pins, or as clusters when `cellSize` (degrees) > 0.
    /// Cells are a fixed grid (`floor(coord / cellSize)`), independent of `bounds`; only members inside the
    /// box count. Retired places are excluded; `kinds == nil` means all kinds, an empty set means none.
    /// Sorted by (latitude, longitude, id); a cluster sits at the mean of its members.
    func mapItems(in bounds: MapBounds, cellSize: Double, kinds: Set<PlaceKind>? = nil,
                  featuredOnly: Bool = false, visited: Set<String> = []) -> [MapItem] {
        guard bounds.minLatitude <= bounds.maxLatitude else { return [] }
        var mask: UInt8 = 0
        let allKinds = PlaceKind.allCases
        for (i, k) in allKinds.enumerated() where kinds?.contains(k) ?? true { mask |= 1 << UInt8(i) }
        if mask == 0 { return [] }
        let index = mapBox.get(places)
        let n = index.latitudes.count
        if n == 0 { return [] }
        let wraps = bounds.minLongitude > bounds.maxLongitude
        let checkVisited = !visited.isEmpty
        let clustering = cellSize > 1e-6
        let places = self.places

        return index.latitudes.withUnsafeBufferPointer { lats in
        index.longitudes.withUnsafeBufferPointer { lons in
        index.kinds.withUnsafeBufferPointer { kds in
        index.featured.withUnsafeBufferPointer { feat in
        index.placeIndex.withUnsafeBufferPointer { pidx in
            // First position with latitude >= minLatitude.
            var lo = 0, hi = n
            while lo < hi {
                let mid = (lo + hi) / 2
                if lats[mid] < bounds.minLatitude { lo = mid + 1 } else { hi = mid }
            }
            @inline(__always) func accepts(_ i: Int) -> Bool {
                if (mask >> kds[i]) & 1 == 0 { return false }
                if featuredOnly && !feat[i] { return false }
                let x = lons[i]
                if wraps { return x >= bounds.minLongitude || x <= bounds.maxLongitude }
                return x >= bounds.minLongitude && x <= bounds.maxLongitude
            }

            if !clustering {
                var out: [MapItem] = []
                var i = lo
                while i < n && lats[i] <= bounds.maxLatitude {
                    if accepts(i) {
                        let p = places[Int(pidx[i])]
                        out.append(MapItem(id: p.id, placeID: p.id, count: 1,
                                           visitedCount: checkVisited && visited.contains(p.id) ? 1 : 0,
                                           kind: p.kind, latitude: lats[i], longitude: lons[i]))
                    }
                    i += 1
                }
                return out  // index order is already (latitude, longitude, id)
            }

            // Cluster accumulation per grid cell, keyed by a packed Int.
            let ixMin = Int((-180 / cellSize).rounded(.down))
            let iyMin = Int((-90 / cellSize).rounded(.down))
            let nx = Int((180 / cellSize).rounded(.down)) - ixMin + 1
            let ny = Int((90 / cellSize).rounded(.down)) - iyMin + 1
            let cells = nx * ny
            let dense = cells <= 400_000
            var slotOfCell = [Int32](repeating: -1, count: dense ? cells : 0)
            var slotOfKey: [Int: Int32] = [:]
            var cellKeys: [Int] = []
            var counts: [Int] = [], visitedCounts: [Int] = [], first: [Int32] = []
            var sumLat: [Double] = [], sumLon: [Double] = [], kindCounts: [Int] = []
            var i = lo
            while i < n && lats[i] <= bounds.maxLatitude {
                defer { i += 1 }
                guard accepts(i) else { continue }
                let ix = Int((lons[i] / cellSize).rounded(.down)) - ixMin
                let iy = Int((lats[i] / cellSize).rounded(.down)) - iyMin
                let key = iy * nx + ix
                var slot: Int
                if dense {
                    slot = Int(slotOfCell[key])
                    if slot < 0 {
                        slot = counts.count
                        slotOfCell[key] = Int32(slot)
                    }
                } else if let s = slotOfKey[key] {
                    slot = Int(s)
                } else {
                    slot = counts.count
                    slotOfKey[key] = Int32(slot)
                }
                if slot == counts.count {
                    cellKeys.append(key)
                    counts.append(0); visitedCounts.append(0); first.append(Int32(i))
                    sumLat.append(0); sumLon.append(0)
                    kindCounts.append(contentsOf: [0, 0, 0, 0])
                }
                counts[slot] += 1
                sumLat[slot] += lats[i]
                sumLon[slot] += lons[i]
                kindCounts[slot * 4 + Int(kds[i])] += 1
                if checkVisited && visited.contains(places[Int(pidx[i])].id) { visitedCounts[slot] += 1 }
            }
            var out: [MapItem] = []
            out.reserveCapacity(counts.count)
            for s in 0..<counts.count {
                if counts[s] == 1 {
                    let f = Int(first[s])
                    let p = places[Int(pidx[f])]
                    out.append(MapItem(id: p.id, placeID: p.id, count: 1, visitedCount: visitedCounts[s],
                                       kind: p.kind, latitude: lats[f], longitude: lons[f]))
                } else {
                    var best = 0
                    for k in 1..<4 where kindCounts[s * 4 + k] > kindCounts[s * 4 + best] { best = k }
                    let key = cellKeys[s]
                    let ix = key % nx + ixMin, iy = key / nx + iyMin
                    let c = Double(counts[s])
                    out.append(MapItem(id: "cluster:\(ix):\(iy)", placeID: nil, count: counts[s],
                                       visitedCount: visitedCounts[s], kind: allKinds[best],
                                       latitude: sumLat[s] / c, longitude: sumLon[s] / c))
                }
            }
            out.sort { a, b in
                if a.latitude != b.latitude { return a.latitude < b.latitude }
                if a.longitude != b.longitude { return a.longitude < b.longitude }
                return a.id < b.id
            }
            return out
        }}}}}
    }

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
