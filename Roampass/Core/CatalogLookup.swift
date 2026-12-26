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
    /// Folded film titles back to back, a place's titles joined by 0x1F (empty range when none); indexed once at build.
    private let filmBytes: [UInt8]
    private let filmStarts: [Int32]
    /// Folded former names of the (few) renamed places, by ascending position, matched by `Place.formerName(_:startsWith:)`.
    private let formerNames: [(position: Int32, name: [UInt8])]
    /// Per position, the ranking key of a search without the tier, packed into one integer so a search never touches the `Place`
    /// values to rank: not featured (bit 60) | dense popularity rank (bits 28...59; 0 = most popular, equal popularity = equal rank) | position.
    private let rankKeys: [UInt64]
    /// Number of bits the largest popularity rank needs.
    private let popRankBits: Int
    /// Positions of the places Global shows (every place but the country-only ones), ascending; and per kind with them all.
    private let globalPositions: [Int32]
    private let allByKind: [PlaceKind: [Int32]]
    private let hasCountryOnly: Bool
    private let byKind: [PlaceKind: [Int32]]
    private let byCountry: [String: [Int32]]
    private let byCountryKind: [String: [PlaceKind: [Int32]]]
    /// Same buckets restricted to featured places.
    private let featAll: [Int32]
    private let featByKind: [PlaceKind: [Int32]]
    private let featByCountry: [String: [Int32]]
    private let featByCountryKind: [String: [PlaceKind: [Int32]]]
    /// Membership buckets of EVERY category (kind-derived and stored), any featured flag.
    private let byCategory: [Category: [Int32]]
    private let byCountryCategory: [String: [Category: [Int32]]]

    /// Buckets for an enabled set, built on first use from the base buckets and kept (one filter pass each).
    private let cache = BucketCache()
    /// The rating order of every place per `RatingContext`, built on first use and kept (bounded).
    private let ratingOrders = RatingOrderCache()

    /// One rating context's order over ALL places of this lookup: `rank[position]` and its inverse `position[rank]`.
    /// Score descending (a stored 0 is a score), no score after every scored place, ties by position (= folded name, then id).
    final class RatingTable: @unchecked Sendable {
        let rank: [Int32]
        let position: [Int32]
        /// Bits the largest rank needs (at least 1).
        let rankBits: Int
        init(rank: [Int32], position: [Int32]) {
            self.rank = rank
            self.position = position
            self.rankBits = max(1, UInt32.bitWidth - UInt32(max(0, position.count - 1)).leadingZeroBitCount)
        }
    }

    private final class RatingOrderCache: @unchecked Sendable {
        private let lock = NSLock()
        private var store: [RatingContext: RatingTable] = [:]
        private var use: [RatingContext] = []
        private static let limit = 24
        /// Built once per context: the lock is held while building (the build takes no other lock).
        func table(_ context: RatingContext, build: () -> RatingTable) -> RatingTable {
            lock.lock(); defer { lock.unlock() }
            if let hit = store[context] {
                use.removeAll { $0 == context }; use.append(context)
                return hit
            }
            let built = build()
            store[context] = built
            use.append(context)
            while use.count > Self.limit { store[use.removeFirst()] = nil }
            return built
        }
    }

    private func ratingTable(_ context: RatingContext) -> RatingTable {
        ratingOrders.table(context) {
            let n = sorted.count
            var scores = [Double](repeating: 0, count: n)
            var scored = [Bool](repeating: false, count: n)
            for i in 0..<n {
                if let v = sorted[i].rps?.score(for: context) { scores[i] = v; scored[i] = true }
            }
            var position = (0..<n).map { Int32($0) }
            position.withUnsafeMutableBufferPointer { buf in
                scores.withUnsafeBufferPointer { sc in
                    scored.withUnsafeBufferPointer { has in
                        buf.sort { a, b in
                            let x = Int(a), y = Int(b)
                            if has[x] != has[y] { return has[x] }
                            if has[x], sc[x] != sc[y] { return sc[x] > sc[y] }
                            return a < b
                        }
                    }
                }
            }
            var rank = [Int32](repeating: 0, count: n)
            for (r, pos) in position.enumerated() { rank[Int(pos)] = Int32(r) }
            return RatingTable(rank: rank, position: position)
        }
    }

    private struct BucketKey: Hashable {
        let home: String?          // nil = worldwide
        let group: Category?
        let kind: PlaceKind?
        let featuredOnly: Bool
        var ordered = false        // the "rest of places" order (rating) instead of name order
        var enabled: Set<Category> = []   // empty for the buckets that do not depend on it
    }

    private final class BucketCache: @unchecked Sendable {
        private let lock = NSLock()
        private var store: [BucketKey: [Int32]] = [:]
        /// Ordered "rest" lists are large (one position per place): at most `orderedLimit` are kept, least recently used out.
        private var ordered: [BucketKey: [Int32]] = [:]
        private var orderedUse: [BucketKey] = []
        private static let orderedLimit = 32
        func peek(_ key: BucketKey) -> [Int32]? {
            lock.lock(); defer { lock.unlock() }
            guard let v = ordered[key] else { return nil }
            if let i = orderedUse.firstIndex(of: key) { orderedUse.remove(at: i) }
            orderedUse.append(key)
            return v
        }
        func set(_ key: BucketKey, _ v: [Int32]) {
            lock.lock(); defer { lock.unlock() }
            ordered[key] = v
            orderedUse.removeAll { $0 == key }
            orderedUse.append(key)
            while orderedUse.count > Self.orderedLimit { ordered[orderedUse.removeFirst()] = nil }
        }
        func value(_ key: BucketKey, build: () -> [Int32]) -> [Int32] {
            lock.lock(); defer { lock.unlock() }
            if let v = store[key] { return v }
            let v = build()
            store[key] = v
            return v
        }
    }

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
        var filmBytes: [UInt8] = []
        var filmStarts: [Int32] = []
        var globalPositions: [Int32] = []
        var formerNames: [(position: Int32, name: [UInt8])] = []
        var allByKind: [PlaceKind: [Int32]] = [:]
        var hasCountryOnly = false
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
        var byCategory: [Category: [Int32]] = [:]
        var byCountryCategory: [String: [Category: [Int32]]] = [:]
        for (i, row) in rows.enumerated() {
            let pos = Int32(i)
            sorted.append(row.place)
            starts.append(Int32(bytes.count))
            bytes.append(contentsOf: row.key.utf8)
            regionStarts.append(Int32(regionBytes.count))
            regionBytes.append(contentsOf: row.region.utf8)
            filmStarts.append(Int32(filmBytes.count))
            filmBytes.append(contentsOf: row.place.films.map(CatalogLookup.foldFast).joined(separator: "\u{1F}").utf8)
            for former in row.place.formerNames { formerNames.append((pos, Array(CatalogLookup.foldFast(former).utf8))) }
            // A city, capital or airport has no kind-derived category: it is in no featured kind bucket (only an enabled
            // category shows it); search and the plain kind lists still reach it.
            let inBase = row.place.kindCategory != nil
            allByKind[row.place.kind, default: []].append(pos)
            // Global shows no country-only place (Russian places, restricted holy sites): the global buckets skip them, the
            // per-country buckets below keep them so the own country lists them normally.
            let inGlobal = !row.place.isCountryOnly
            if !inGlobal { hasCountryOnly = true }
            let categories = row.place.categories
            if inGlobal {
                for cat in categories { byCategory[cat, default: []].append(pos) }
                globalPositions.append(pos)
                byKind[row.place.kind, default: []].append(pos)
                if row.place.isFeatured && inBase {
                    featAll.append(pos)
                    featByKind[row.place.kind, default: []].append(pos)
                }
            }
            for code in Set(row.place.countryCodes) {
                for cat in categories { byCountryCategory[code, default: [:]][cat, default: []].append(pos) }
                byCountry[code, default: []].append(pos)
                byCountryKind[code, default: [:]][row.place.kind, default: []].append(pos)
                if row.place.isFeatured && inBase {
                    featByCountry[code, default: []].append(pos)
                    featByCountryKind[code, default: [:]][row.place.kind, default: []].append(pos)
                }
            }
        }
        starts.append(Int32(bytes.count))
        regionStarts.append(Int32(regionBytes.count))
        filmStarts.append(Int32(filmBytes.count))
        self.filmBytes = filmBytes
        self.filmStarts = filmStarts
        self.formerNames = formerNames
        self.globalPositions = globalPositions
        self.allByKind = allByKind
        self.hasCountryOnly = hasCountryOnly
        self.regionBytes = regionBytes
        self.regionStarts = regionStarts
        let pops = Array(Set(sorted.map(\.popularity))).sorted(by: >)
        var rankOf: [Int: UInt32] = [:]
        rankOf.reserveCapacity(pops.count)
        for (r, p) in pops.enumerated() { rankOf[p] = UInt32(r) }
        self.rankKeys = (0..<sorted.count).map { i in
            (sorted[i].isFeatured ? 0 : UInt64(1) << 60) | UInt64(rankOf[sorted[i].popularity] ?? 0) << 28 | UInt64(i)
        }
        self.popRankBits = max(1, UInt32.bitWidth - UInt32(max(0, pops.count - 1)).leadingZeroBitCount)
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
        self.byCategory = byCategory
        self.byCountryCategory = byCountryCategory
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

    /// Positions of the scope's places, ascending (all non-retired places worldwide, or those listing `home`).
    private func scopePositions(_ scope: Scope, _ home: String) -> [Int32] {
        scope == .global ? globalPositions : (byCountry[home] ?? [])
    }

    /// The plain bucket of a scope / kind (any category): featured places only with `featuredOnly` (those that have a kind-derived
    /// category; no `enabled` rule, see the `enabled:` variant).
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
        case (.global, nil): return hasCountryOnly ? .positions(globalPositions) : .all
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

    // MARK: `enabled: Set<Category>` queries (one visibility rule: categories ∩ enabled ≠ ∅)

    /// The members of one category in scope, any featured flag (a Global scope leaves out the country-only places).
    private func members(scope: Scope, home: String, group: Category) -> [Int32] {
        scope == .global ? (byCategory[group] ?? []) : (byCountryCategory[home]?[group] ?? [])
    }

    /// Featured and shown in `enabled`, of the scope / kind base (`base` already follows scope and country-only rules).
    private func featuredShown(_ base: [Int32], _ enabled: Set<Category>) -> [Int32] {
        base.filter { let p = sorted[Int($0)]; return p.isFeatured && p.isShown(in: enabled) }
    }

    /// Kind variant. Without `featuredOnly` every place of the scope / kind (`enabled` plays no part); with it the featured places
    /// that belong to an enabled category.
    func bucket(scope: Scope, home: String, kind: PlaceKind?, featuredOnly: Bool, enabled: Set<Category>) -> Bucket {
        guard featuredOnly else { return bucket(scope: scope, home: home, kind: kind) }
        if enabled.isEmpty { return Self.none }
        let key = BucketKey(home: scope == .home ? home : nil, group: nil, kind: kind, featuredOnly: true, enabled: enabled)
        return .positions(cache.value(key) {
            let base: [Int32]
            if let kind { base = scope == .global ? (byKind[kind] ?? []) : (byCountryKind[home]?[kind] ?? []) } else { base = scopePositions(scope, home) }
            return featuredShown(base, enabled)
        })
    }

    func bucketIncludingCountryOnly(kind: PlaceKind?, featuredOnly: Bool, enabled: Set<Category>) -> Bucket {
        let base: [Int32] = kind.map { allByKind[$0] ?? [] } ?? sorted.indices.map { Int32($0) }
        guard featuredOnly else { return .positions(base) }
        return .positions(featuredShown(base, enabled))
    }

    /// Group variant: nothing while `group` is not enabled, else its members (with `featuredOnly` only the featured ones).
    func bucket(scope: Scope, home: String, group: Category, featuredOnly: Bool, enabled: Set<Category>) -> Bucket {
        guard enabled.contains(group) else { return Self.none }
        let all = members(scope: scope, home: home, group: group)
        guard featuredOnly else { return .positions(all) }
        let key = BucketKey(home: scope == .home ? home : nil, group: group, kind: nil, featuredOnly: true)
        return .positions(cache.value(key) { all.filter { sorted[Int($0)].isFeatured } })
    }

    /// The number of places the chip of `group` lists (all members while enabled).
    func count(scope: Scope, home: String, group: Category, enabled: Set<Category>) -> Int {
        enabled.contains(group) ? members(scope: scope, home: home, group: group).count : 0
    }

    func count(scope: Scope, home: String, kind: PlaceKind, featuredOnly: Bool, enabled: Set<Category>) -> Int {
        guard case .positions(let ps) = bucket(scope: scope, home: home, kind: kind, featuredOnly: featuredOnly, enabled: enabled) else { return 0 }
        return ps.count
    }

    /// The members of the enabled ones among `groups` (union without duplicates), rating order of the chip's context.
    func chipList(scope: Scope, home: String, groups: [Category], enabled: Set<Category>) -> [Place] {
        let shown = groups.filter(enabled.contains)
        var positions: [Int32] = []
        var seen = Set<Int32>()
        for g in shown {
            let ps = members(scope: scope, home: home, group: g)
            if shown.count == 1 { positions = ps; break }
            for p in ps where seen.insert(p).inserted { positions.append(p) }
        }
        let rank = ratingTable(RatingContext(country: scope == .home ? home : nil, group: shown.count == 1 ? shown[0] : nil)).rank
        positions.sort { rank[Int($0)] < rank[Int($1)] }
        return positions.map { sorted[Int($0)] }
    }

    /// The "rest of places" order of the scope / kind: every place in an enabled category, rating order of the scope's context.
    private func orderedShown(scope: Scope, home: String, kind: PlaceKind?, enabled: Set<Category>) -> [Int32] {
        let key = BucketKey(home: scope == .home ? home : nil, group: nil, kind: kind, featuredOnly: false, ordered: true, enabled: enabled)
        if let hit = cache.peek(key) { return hit }
        let base: [Int32]
        if let kind { base = scope == .global ? (byKind[kind] ?? []) : (byCountryKind[home]?[kind] ?? []) } else { base = scopePositions(scope, home) }
        let rank = ratingTable(RatingContext(country: scope == .home ? home : nil)).rank
        var listed = base.filter { sorted[Int($0)].isShown(in: enabled) }
        listed.sort { rank[Int($0)] < rank[Int($1)] }
        cache.set(key, listed)
        return listed
    }

    func rest(scope: Scope, home: String, kind: PlaceKind?, enabled: Set<Category>, excluding: Set<String>, offset: Int, limit: Int) -> [Place] {
        guard limit > 0, offset >= 0 else { return [] }
        let order = orderedShown(scope: scope, home: home, kind: kind, enabled: enabled)
        var skipped = 0
        var out: [Place] = []
        for pos in order {
            let p = sorted[Int(pos)]
            if excluding.contains(p.id) { continue }
            if skipped < offset { skipped += 1; continue }
            out.append(p)
            if out.count == limit { break }
        }
        return out
    }

    /// Top-rated featured places in an enabled category (worldwide RPS, descending; unscored last), as `popular` above.
    func popular(scope: Scope, home: String, kind: PlaceKind?, limit: Int, excluding: Set<String>, enabled: Set<Category>) -> [Place] {
        guard limit > 0 else { return [] }
        var result: [Place] = []
        for pos in ratingTable(RatingContext(country: nil)).position {
            let p = sorted[Int(pos)]
            if let kind, p.kind != kind { continue }
            if scope == .home && !p.countryCodes.contains(home) { continue }
            if p.isHidden(in: scope) { continue }
            if !p.isFeatured || !p.isShown(in: enabled) || excluding.contains(p.id) { continue }
            result.append(p)
            if result.count == limit { break }
        }
        return result
    }

    /// Places of the bucket whose folded name contains `needle` (folded UTF-8; empty matches all).
    /// With a `ratingContext` the matches are ranked tier first, then by that context's rating (score descending, unscored last, then
    /// folded name, id) and the featured flag plays no part; without one, tier, featured / shown, popularity, name (the featured-only map and counts).
    func select(_ bucket: Bucket, needle: [UInt8], ratingContext: RatingContext? = nil) -> [Place] {
        if needle.isEmpty {
            switch bucket {
            case .all: return sorted
            case .positions(let ps): return ps.map { sorted[Int($0)] }
            }
        }
        if needle.contains(0) || needle.contains(0x1F) { return [] }
        let byName = CatalogLookup.hits(buffer: bytes, starts: starts, needle: needle)
        let byRegion = CatalogLookup.hits(buffer: regionBytes, starts: regionStarts, needle: needle)
        var byFilm = filmBytes.isEmpty ? [] : CatalogLookup.hits(buffer: filmBytes, starts: filmStarts, needle: needle)
        // A former-name match ranks like a film title: after every name or region match, listed once.
        let byFormer = formerNames.filter { Place.formerName($0.name, startsWith: needle) }.map(\.position)
        if !byFormer.isEmpty { byFilm = Set(byFilm + byFormer).sorted() }
        // Union of two ascending position lists.
        var matched: [Int32]
        if byRegion.isEmpty {
            matched = byName
        } else {
            matched = []
            matched.reserveCapacity(byName.count + byRegion.count)
            var x = 0, y = 0
            while x < byName.count || y < byRegion.count {
                if y == byRegion.count || (x < byName.count && byName[x] < byRegion[y]) {
                    matched.append(byName[x]); x += 1
                } else if x == byName.count || byRegion[y] < byName[x] {
                    matched.append(byRegion[y]); y += 1
                } else {
                    matched.append(byName[x]); x += 1; y += 1
                }
            }
        }
        // Places matched only by a film title rank after every name or region match (`filmOnly`, ascending).
        var filmOnly: [Int32] = []
        if !byFilm.isEmpty {
            // Linear merge of two ascending lists; a film position that is not already matched is film-only.
            var merged: [Int32] = []
            merged.reserveCapacity(matched.count + byFilm.count)
            var x = 0, y = 0
            while x < matched.count || y < byFilm.count {
                if y == byFilm.count || (x < matched.count && matched[x] < byFilm[y]) {
                    merged.append(matched[x]); x += 1
                } else if x == matched.count || byFilm[y] < matched[x] {
                    merged.append(byFilm[y]); filmOnly.append(byFilm[y]); y += 1
                } else {
                    merged.append(matched[x]); x += 1; y += 1
                }
            }
            matched = merged
        }
        if matched.isEmpty { return [] }
        // Positions of the bucket that match, ascending (= folded name, then id order).
        var found: [Int32]
        switch bucket {
        case .all:
            found = matched
        case .positions(let ps):
            // Intersect the ascending bucket positions with the ascending matches.
            found = []
            found.reserveCapacity(min(ps.count, matched.count))
            var x = 0, y = 0
            while x < ps.count && y < matched.count {
                let u = ps[x], v = matched[y]
                if u < v { x += 1 } else if v < u { y += 1 } else { found.append(u); x += 1; y += 1 }
            }
        }
        if found.isEmpty { return [] }
        // Rank only the matches: tier 1 name prefix, 2 prefix of a later word, 3 inside a word, 4 region only, 5 film title only; then
        // featured places first, then popularity descending, then position (folded name, id). Keys are built once, then one sort. The enabled set
        // plays no part in the order of a typed search.
        // One packed integer per match, so the sort compares plain UInt64 values: tier (3 bits) | not shown (1 bit) |
        // dense popularity rank, most popular first (32 bits) | position (28 bits). Positions are unique, so the order is total.
        let table = ratingContext.map(ratingTable)
        let ratingRank = table?.rank ?? []
        let byRating = table != nil
        var filmCursor = 0
        let filmCount = filmOnly.count
        var keys = [UInt64](unsafeUninitializedCapacity: found.count) { out, written in
            written = found.count
            bytes.withUnsafeBufferPointer { buf in
            needle.withUnsafeBufferPointer { nb in
            starts.withUnsafeBufferPointer { stb in
            rankKeys.withUnsafeBufferPointer { rankb in
            filmOnly.withUnsafeBufferPointer { filmb in
            found.withUnsafeBufferPointer { foundb in
                // Raw pointers: this loop runs once per match (thousands for a short prefix).
                let st = stb.baseAddress!, rk = rankb.baseAddress!
                for k in 0..<foundb.count {
                    let pos = foundb[k]
                    let i = Int(pos)
                    var isFilmOnly = false
                    if filmCount > 0 {
                        while filmCursor < filmCount && filmb[filmCursor] < pos { filmCursor += 1 }
                        isFilmOnly = filmCursor < filmCount && filmb[filmCursor] == pos
                    }
                    let t = isFilmOnly ? UInt8(5) : CatalogLookup.tier(buf, Int(st[i]), Int(st[i + 1]), nb)
                    let key = byRating ? UInt64(ratingRank[i]) << 28 | UInt64(i) : rk[i]
                    out[k] = UInt64(t) << 61 | key
                }
            }}}}}}
        }
        Self.sortRanked(&keys, rankBits: table?.rankBits ?? popRankBits)
        var out: [Place] = []
        out.reserveCapacity(keys.count)
        for k in keys { out.append(sorted[Int(k & 0x0FFF_FFFF)]) }
        return out
    }

    /// Sorts the packed ranking keys of `select` (tier | not shown | rank | position, see there). The keys arrive in ascending
    /// position order, so a stable least-significant-digit radix sort on the rank bits and then on the tier / shown bits gives
    /// exactly the order of a full sort (ties on every field are impossible: positions are unique). Small inputs use `sort()`.
    private static func sortRanked(_ keys: inout [UInt64], rankBits: Int) {
        let n = keys.count
        if n < 256 { keys.sort(); return }
        let chunk = 11
        var spare = [UInt64](repeating: 0, count: n)
        var counts = [Int](repeating: 0, count: 1 << chunk)
        // The digits, least significant first: the rank in chunks of 11 bits, then the 4 tier / shown bits.
        var digits: [(shift: UInt64, bits: Int)] = []
        var done = 0
        while done < rankBits { let b = min(chunk, rankBits - done); digits.append((UInt64(28 + done), b)); done += b }
        digits.append((60, 4))
        keys.withUnsafeMutableBufferPointer { a in
            spare.withUnsafeMutableBufferPointer { b in
                counts.withUnsafeMutableBufferPointer { c in
                    var src = a.baseAddress!, dst = b.baseAddress!
                    let cp = c.baseAddress!
                    var swapped = false
                    for (shift, bits) in digits {
                        let size = 1 << bits
                        let mask = UInt64(size - 1)
                        for i in 0..<size { cp[i] = 0 }
                        for i in 0..<n { cp[Int((src[i] >> shift) & mask)] += 1 }
                        var total = 0
                        for i in 0..<size { let k = cp[i]; cp[i] = total; total += k }
                        for i in 0..<n {
                            let v = src[i]
                            let d = Int((v >> shift) & mask)
                            dst[cp[d]] = v
                            cp[d] += 1
                        }
                        swap(&src, &dst)
                        swapped.toggle()
                    }
                    // After an odd number of passes the sorted data sits in the spare buffer.
                    if swapped { a.baseAddress!.update(from: b.baseAddress!, count: n) }
                }
            }
        }
    }

    /// True when the character just before byte index `i` (not before `lo`) is a letter or digit, in Unicode. ASCII is
    /// decided from the byte; a multi-byte scalar is decoded only here, around a match.
    private static func endsWithWordCharacter(_ buf: UnsafeBufferPointer<UInt8>, _ lo: Int, _ i: Int) -> Bool {
        let c = buf[i - 1]
        if c < 0x80 { return (c >= 0x30 && c <= 0x39) || (c >= 0x61 && c <= 0x7A) || (c >= 0x41 && c <= 0x5A) }
        var start = i - 1
        while start > lo, buf[start] & 0xC0 == 0x80, i - start < 4 { start -= 1 }
        var scalar: Unicode.Scalar?
        var decoder = UTF8()
        var it = buf[start..<i].makeIterator()
        if case .scalarValue(let v) = decoder.decode(&it) { scalar = v }
        guard let scalar else { return true }
        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
             .decimalNumber, .letterNumber, .otherNumber, .nonspacingMark, .spacingMark, .enclosingMark: return true
        default: return false
        }
    }

    /// Match tier of the name bytes `lo..<hi` for `needle` (1 prefix, 2 later word start, 3 inside a word, 4 not in the name).
    private static func tier(_ buf: UnsafeBufferPointer<UInt8>, _ lo: Int, _ hi: Int, _ needle: UnsafeBufferPointer<UInt8>) -> UInt8 {
        let n = needle.count
        guard hi - lo >= n, let base = buf.baseAddress, let nd = needle.baseAddress else { return 4 }
        var best: UInt8 = 4
        var i = lo
        // memmem (C speed) finds each occurrence inside the name; Swift only looks at the occurrences.
        while i + n <= hi, let hit = memmem(base + i, hi - i, nd, n) {
            let h = base.distance(to: hit.assumingMemoryBound(to: UInt8.self))
            if h == lo { return 1 }
            if !endsWithWordCharacter(buf, lo, h) { return 2 }
            best = 3
            i = h + 1
        }
        return best
    }

    /// One memmem sweep over a whole buffer; ascending positions of the places whose range contains `needle`.
    /// A hit that straddles two places is ignored and the sweep resumes just after it.
    private static func hits(buffer: [UInt8], starts: [Int32], needle: [UInt8]) -> [Int32] {
        let nlen = needle.count
        let n = starts.count - 1
        var out: [Int32] = []
        buffer.withUnsafeBufferPointer { buf in
            needle.withUnsafeBufferPointer { nb in
                guard let base = buf.baseAddress, let nbase = nb.baseAddress, buf.count >= nlen else { return }
                starts.withUnsafeBufferPointer { st in
                    var off = 0
                    var i = 0  // hits are monotonic, so the place cursor only moves forward
                    while off + nlen <= buf.count {
                        guard let hit = memmem(base + off, buf.count - off, nbase, nlen) else { return }
                        let h = base.distance(to: hit.assumingMemoryBound(to: UInt8.self))
                        while i + 1 < n && Int(st[i + 1]) <= h { i += 1 }
                        let end = Int(st[i + 1])
                        if h + nlen <= end {
                            out.append(Int32(i))
                            off = end
                        } else {
                            off = h + 1
                        }
                    }
                }
            }
        }
        return out
    }
}
