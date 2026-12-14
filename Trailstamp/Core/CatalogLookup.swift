import Foundation

/// Immutable query index built once per catalog: non-retired places in (folded name, id) order,
/// their folded names in one contiguous byte buffer, and position buckets per scope / kind.
struct CatalogLookup: Sendable {
    private let sorted: [Place]
    /// Folded UTF-8 names back to back; `starts[i]..<starts[i+1]` is the name at sorted position i.
    private let bytes: [UInt8]
    private let starts: [Int32]
    /// Folded UTF-8 regions back to back, a place's regions joined by 0x1F (empty range when none).
    private let regionBytes: [UInt8]
    private let regionStarts: [Int32]
    /// Sorted positions by popularity descending, then name order (position order).
    private let popOrder: [Int32]
    private let byKind: [PlaceKind: [Int32]]
    private let byCountry: [String: [Int32]]
    private let byCountryKind: [String: [PlaceKind: [Int32]]]
    /// Same buckets restricted to featured places.
    private let featAll: [Int32]
    private let featByKind: [PlaceKind: [Int32]]
    private let featByCountry: [String: [Int32]]
    private let featByCountryKind: [String: [PlaceKind: [Int32]]]

    enum Bucket {
        case all
        case positions([Int32])
    }

    private static let none = Bucket.positions([])

    init(places: [Place]) {
        var rows: [(place: Place, key: String, region: String)] = []
        rows.reserveCapacity(places.count)
        for p in places where !p.retired {
            rows.append((p, CatalogLookup.foldFast(p.name), p.allRegions.map(CatalogLookup.foldFast).joined(separator: "\u{1F}")))
        }
        rows.sort { a, b in
            if a.key != b.key { return a.key < b.key }
            return a.place.id < b.place.id
        }
        var sorted: [Place] = []
        var bytes: [UInt8] = []
        var starts: [Int32] = []
        var regionBytes: [UInt8] = []
        var regionStarts: [Int32] = []
        regionStarts.reserveCapacity(rows.count + 1)
        sorted.reserveCapacity(rows.count)
        starts.reserveCapacity(rows.count + 1)
        var byKind: [PlaceKind: [Int32]] = [:]
        var byCountry: [String: [Int32]] = [:]
        var byCountryKind: [String: [PlaceKind: [Int32]]] = [:]
        var featAll: [Int32] = []
        var featByKind: [PlaceKind: [Int32]] = [:]
        var featByCountry: [String: [Int32]] = [:]
        var featByCountryKind: [String: [PlaceKind: [Int32]]] = [:]
        for (i, row) in rows.enumerated() {
            let pos = Int32(i)
            sorted.append(row.place)
            starts.append(Int32(bytes.count))
            bytes.append(contentsOf: row.key.utf8)
            regionStarts.append(Int32(regionBytes.count))
            regionBytes.append(contentsOf: row.region.utf8)
            byKind[row.place.kind, default: []].append(pos)
            if row.place.isFeatured {
                featAll.append(pos)
                featByKind[row.place.kind, default: []].append(pos)
            }
            for code in Set(row.place.countryCodes) {
                byCountry[code, default: []].append(pos)
                byCountryKind[code, default: [:]][row.place.kind, default: []].append(pos)
                if row.place.isFeatured {
                    featByCountry[code, default: []].append(pos)
                    featByCountryKind[code, default: [:]][row.place.kind, default: []].append(pos)
                }
            }
        }
        starts.append(Int32(bytes.count))
        regionStarts.append(Int32(regionBytes.count))
        self.regionBytes = regionBytes
        self.regionStarts = regionStarts
        self.popOrder = sorted.indices.map { Int32($0) }.sorted {
            let a = sorted[Int($0)].popularity, b = sorted[Int($1)].popularity
            return a != b ? a > b : $0 < $1
        }
        self.sorted = sorted
        self.bytes = bytes
        self.starts = starts
        self.byKind = byKind
        self.byCountry = byCountry
        self.byCountryKind = byCountryKind
        self.featAll = featAll
        self.featByKind = featByKind
        self.featByCountry = featByCountry
        self.featByCountryKind = featByCountryKind
    }

    /// Same result as `Catalog.fold`, with an ASCII shortcut.
    private static func foldFast(_ s: String) -> String {
        var ascii = true
        var out = [UInt8]()
        out.reserveCapacity(s.utf8.count)
        for b in s.utf8 {
            if b >= 0x80 { ascii = false; break }
            out.append(b >= 65 && b <= 90 ? b + 32 : b)
        }
        return ascii ? String(decoding: out, as: UTF8.self) : Catalog.fold(s)
    }

    func bucket(scope: Scope, home: String, kind: PlaceKind?, featuredOnly: Bool = false) -> Bucket {
        if featuredOnly {
            switch (scope, kind) {
            case (.global, nil): return .positions(featAll)
            case (.global, let k?): return .positions(featByKind[k] ?? [])
            case (.home, nil): return .positions(featByCountry[home] ?? [])
            case (.home, let k?): return .positions(featByCountryKind[home]?[k] ?? [])
            }
        }
        switch (scope, kind) {
        case (.global, nil): return .all
        case (.global, let k?): return .positions(byKind[k] ?? [])
        case (.home, nil): return .positions(byCountry[home] ?? [])
        case (.home, let k?): return .positions(byCountryKind[home]?[k] ?? [])
        }
    }

    func count(scope: Scope, home: String, kind: PlaceKind, featuredOnly: Bool = false) -> Int {
        switch (scope, featuredOnly) {
        case (.global, false): return byKind[kind]?.count ?? 0
        case (.home, false): return byCountryKind[home]?[kind]?.count ?? 0
        case (.global, true): return featByKind[kind]?.count ?? 0
        case (.home, true): return featByCountryKind[home]?[kind]?.count ?? 0
        }
    }

    /// Places of the bucket whose folded name contains `needle` (folded UTF-8; empty matches all).
    func select(_ bucket: Bucket, needle: [UInt8]) -> [Place] {
        if needle.isEmpty {
            switch bucket {
            case .all: return sorted
            case .positions(let ps): return ps.map { sorted[Int($0)] }
            }
        }
        if needle.contains(0) { return [] }
        var flags = [Bool](repeating: false, count: sorted.count)
        CatalogLookup.mark(&flags, buffer: bytes, starts: starts, needle: needle)
        CatalogLookup.mark(&flags, buffer: regionBytes, starts: regionStarts, needle: needle)
        var count = 0
        for f in flags where f { count += 1 }
        if count == 0 { return [] }
        if case .all = bucket, count == sorted.count { return sorted }
        var result: [Place] = []
        result.reserveCapacity(count)
        sorted.withUnsafeBufferPointer { sp in
            flags.withUnsafeBufferPointer { fl in
                switch bucket {
                case .all: for i in 0..<sp.count where fl[i] { result.append(sp[i]) }
                case .positions(let ps): for p in ps where fl[Int(p)] { result.append(sp[Int(p)]) }
                }
            }
        }
        return result
    }

    /// One memmem sweep over a whole buffer; flags every place whose range contains `needle`.
    /// A hit that straddles two places is ignored and the sweep resumes just after it.
    private static func mark(_ flags: inout [Bool], buffer: [UInt8], starts: [Int32], needle: [UInt8]) {
        let nlen = needle.count
        let n = flags.count
        buffer.withUnsafeBufferPointer { buf in
            needle.withUnsafeBufferPointer { nb in
                guard let base = buf.baseAddress, let nbase = nb.baseAddress, buf.count >= nlen else { return }
                starts.withUnsafeBufferPointer { st in
                    flags.withUnsafeMutableBufferPointer { fl in
                        var off = 0
                        var i = 0  // hits are monotonic, so the place cursor only moves forward
                        while off + nlen <= buf.count {
                            guard let hit = memmem(base + off, buf.count - off, nbase, nlen) else { return }
                            let h = base.distance(to: hit.assumingMemoryBound(to: UInt8.self))
                            while i + 1 < n && Int(st[i + 1]) <= h { i += 1 }
                            let end = Int(st[i + 1])
                            if h + nlen <= end {
                                fl[i] = true
                                off = end
                            } else {
                                off = h + 1
                            }
                        }
                    }
                }
            }
        }
    }

    /// Most popular places of the bucket's scope / kind, skipping `excluding`, up to `limit`.
    func popular(scope: Scope, home: String, kind: PlaceKind?, limit: Int, excluding: Set<String>) -> [Place] {
        guard limit > 0 else { return [] }
        var result: [Place] = []
        for pos in popOrder {
            let p = sorted[Int(pos)]
            if let kind, p.kind != kind { continue }
            if scope == .home && !p.countryCodes.contains(home) { continue }
            if !p.isFeatured || excluding.contains(p.id) { continue }
            result.append(p)
            if result.count == limit { break }
        }
        return result
    }
}
