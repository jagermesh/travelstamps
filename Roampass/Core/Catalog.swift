import Foundation

enum CatalogError: Error, Equatable {
    case duplicateID(String)
    case invalidCountryCode(String)
    case invalidLatitude(String)
    case invalidLongitude(String)
}

struct Catalog: Sendable {
    let places: [Place]
    let countries: [CountryProfile]
    /// Duplicate places dropped from `places`: `{ dropped id: kept id }`. Empty when the catalog has no `aliases` key.
    let aliases: [String: String]
    private let index: [String: Place]
    private let lookup: CatalogLookup
    /// Award totals derived from the whole catalog, computed once per catalog (shared by copies of the struct).
    private let totals = AwardTotalsCache()
    /// Ordered category lists (see `categoryPlaces`), built once per key.
    fileprivate let categoryLists = CategoryListCache()

    private struct Payload: Decodable {
        let places: [Place]
        let countries: [CountryProfile]
        let aliases: [String: String]?
    }

    private init(places: [Place], countries: [CountryProfile], aliases: [String: String] = [:]) {
        self.places = places
        self.countries = countries
        self.aliases = aliases
        self.index = Dictionary(uniqueKeysWithValues: places.map { ($0.id, $0) })
        self.lookup = CatalogLookup(places: places)
    }

    static func decode(from data: Data) throws -> Catalog {
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        var seen = Set<String>()
        for p in payload.places {
            guard seen.insert(p.id).inserted else { throw CatalogError.duplicateID(p.id) }
            for code in p.countryCodes where !isValid(code) { throw CatalogError.invalidCountryCode(code) }
            guard (-90.0...90.0).contains(p.latitude) else { throw CatalogError.invalidLatitude(p.id) }
            guard (-180.0...180.0).contains(p.longitude) else { throw CatalogError.invalidLongitude(p.id) }
        }
        for c in payload.countries where !isValid(c.countryCode) {
            throw CatalogError.invalidCountryCode(c.countryCode)
        }
        return Catalog(places: payload.places, countries: payload.countries, aliases: payload.aliases ?? [:])
    }

    private static func isValid(_ code: String) -> Bool {
        code.utf8.count == 2 && code.utf8.allSatisfy { $0 >= 65 && $0 <= 90 }
    }

    /// Non-retired places per interest (any featured flag). Computed once.
    func interestTotals() -> [Interest: Int] { totals.interestTotals(places) }

    /// Distinct `primaryCountry(home:)` codes of the non-retired places. Computed once per `home`.
    func countryTotal(home: String) -> Int { totals.countryTotal(places, home: home) }

    /// Lookup by ID; includes retired places so old visits still resolve.
    func place(id: String) -> Place? { index[id] ?? (aliases.isEmpty ? nil : index[canonicalID(id)]) }

    /// The kept id for an alias (a dropped duplicate), else the id itself, also for unknown ids. Follows alias chains and
    /// stops at a cycle (the id is returned unchanged then), so it always terminates.
    func canonicalID(_ id: String) -> String {
        guard !aliases.isEmpty, var current = aliases[id] else { return id }
        var seen: Set<String> = [id]
        while let next = aliases[current], next != current {
            guard seen.insert(current).inserted else { return id }
            current = next
        }
        return current
    }

    func profile(for countryCode: String) -> CountryProfile? {
        countries.first { $0.countryCode == countryCode }
    }

    /// The single scope / kind / text filter (name or region). Retired places are excluded. Empty query: folded name, then id. Non-empty: tier (name prefix, later-word prefix, inside a word, region only), then popularity descending, folded name, id.
    func places(in scope: Scope, homeCountry: String, kind: PlaceKind?, query: String,
                featuredOnly: Bool = false, interests: Set<Interest> = [], hiddenBase: Set<PlaceGroup> = [],
                includingCountryOnly: Bool = false) -> [Place] {
        let needle = Array(Catalog.fold(query.trimmingCharacters(in: .whitespacesAndNewlines)).utf8)
        let bucket = includingCountryOnly && scope == .global
            ? lookup.bucketIncludingCountryOnly(kind: kind, featuredOnly: featuredOnly, interests: interests, hiddenBase: hiddenBase)
            : lookup.bucket(scope: scope, home: homeCountry, kind: kind, featuredOnly: featuredOnly, interests: interests,
                            hiddenBase: hiddenBase)
        return lookup.select(bucket, needle: needle, interests: interests, hiddenBase: hiddenBase)
    }

    /// Same filter as the kind variant, for a `PlaceGroup`: shared scope buckets and text search, so results are the
    /// kind variant's places that belong to the group, in the same order.
    func places(in scope: Scope, homeCountry: String, group: PlaceGroup, query: String,
                featuredOnly: Bool = false, interests: Set<Interest> = [], hiddenBase: Set<PlaceGroup> = []) -> [Place] {
        let needle = Array(Catalog.fold(query.trimmingCharacters(in: .whitespacesAndNewlines)).utf8)
        return lookup.select(lookup.bucket(scope: scope, home: homeCountry, group: group, featuredOnly: featuredOnly,
                                           interests: interests, hiddenBase: hiddenBase),
                             needle: needle, interests: interests, hiddenBase: hiddenBase)
    }

    /// Number of non-retired featured places of `group` in scope.
    func featuredCount(in scope: Scope, homeCountry: String, group: PlaceGroup, interests: Set<Interest> = [],
                       hiddenBase: Set<PlaceGroup> = []) -> Int {
        lookup.count(scope: scope, home: homeCountry, group: group, featuredOnly: true, interests: interests, hiddenBase: hiddenBase)
    }

    /// Non-retired places featured only, by popularity descending, then folded name, then id; scope / kind as `places`.
    func popular(in scope: Scope, homeCountry: String, kind: PlaceKind?, limit: Int,
                 excluding: Set<String>, interests: Set<Interest> = [], hiddenBase: Set<PlaceGroup> = []) -> [Place] {
        lookup.popular(scope: scope, home: homeCountry, kind: kind, limit: limit,
                       excluding: aliases.isEmpty ? excluding : Set(excluding.map(canonicalID)),
                       // The Cities layer never widens the suggestions: only the featured flag (and the award interests) decide.
                       interests: interests.contains(.regionalCities) ? interests.subtracting([.regionalCities]) : interests,
                       hiddenBase: hiddenBase)
    }

    /// The places Suggested does not list: every shown place of the scope / kind (same rules as the category lists, Russian
    /// places included), minus `excluding` (visited and Suggested ids, alias-aware), featured first, then popularity
    /// descending, folded name, id. `offset` / `limit` page through the result; the order is cached per query.
    func restOfPlaces(in scope: Scope, homeCountry: String, kind: PlaceKind? = nil, interests: Set<Interest> = [],
                      hiddenBase: Set<PlaceGroup> = [], excluding: Set<String> = [], offset: Int, limit: Int) -> [Place] {
        lookup.rest(scope: scope, home: homeCountry, kind: kind, interests: interests, hiddenBase: hiddenBase,
                    excluding: aliases.isEmpty ? excluding : Set(excluding.map(canonicalID)), offset: offset, limit: limit)
    }

    /// Kinds that have at least one place in scope, in fixed order.
    func groups(in scope: Scope, homeCountry: String, featuredOnly: Bool = false) -> [PlaceKind] {
        PlaceKind.allCases.filter { lookup.count(scope: scope, home: homeCountry, kind: $0, featuredOnly: featuredOnly) > 0 }
    }

    /// Number of non-retired places of `kind` in scope (bucket size, no allocation).
    func activeCount(in scope: Scope, homeCountry: String, kind: PlaceKind) -> Int {
        lookup.count(scope: scope, home: homeCountry, kind: kind)
    }

    /// Number of non-retired featured places of `kind` in scope.
    func featuredCount(in scope: Scope, homeCountry: String, kind: PlaceKind, interests: Set<Interest> = [],
                       hiddenBase: Set<PlaceGroup> = []) -> Int {
        lookup.count(scope: scope, home: homeCountry, kind: kind, featuredOnly: true, interests: interests, hiddenBase: hiddenBase)
    }

    /// Kind of a non-retired place that is in scope, else nil.
    func activeKind(ofID id: String, in scope: Scope, homeCountry: String) -> PlaceKind? {
        guard let p = place(id: id), !p.retired else { return nil }
        // Deliberately duplicated for speed; must stay identical to the `places(in:)` scope semantics.
        if scope == .home && !p.countryCodes.contains(homeCountry) { return nil }
        return p.kind
    }

    func label(for kind: PlaceKind, homeCountry: String, scope: Scope) -> String {
        switch kind {
        case .national: return "National Parks"
        case .protected: return "Nature & Protected Areas"
        case .landmark: return "Landmarks"
        case .regional:
            if scope == .home, let p = profile(for: homeCountry) { return p.regionalLabel }
            return "Regional Parks"
        }
    }

    static func fold(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }
}

enum HomeCountry {
    /// Device region if the catalog has a profile for it, else US, else the first profile, else US.
    static func defaultCode(regionIdentifier: String?, catalog: Catalog) -> String {
        if let region = regionIdentifier?.uppercased(), catalog.profile(for: region) != nil { return region }
        if catalog.profile(for: "US") != nil { return "US" }
        return catalog.countries.first?.countryCode ?? "US"
    }
}

/// Lock-protected memo of the catalog-wide award totals (the catalog never changes after decoding).
final class AwardTotalsCache: @unchecked Sendable {
    private let lock = NSLock()
    private var interests: [Interest: Int]?
    private var countries: [String: Int] = [:]

    func interestTotals(_ places: [Place]) -> [Interest: Int] {
        lock.lock(); defer { lock.unlock() }
        if let interests { return interests }
        var t: [Interest: Int] = [:]
        for p in places where !p.retired { for i in p.interests { t[i, default: 0] += 1 } }
        interests = t
        return t
    }

    func countryTotal(_ places: [Place], home: String) -> Int {
        lock.lock(); defer { lock.unlock() }
        if let n = countries[home] { return n }
        var codes = Set<String>()
        for p in places where !p.retired { if let c = p.primaryCountry(home: home) { codes.insert(c) } }
        countries[home] = codes.count
        return codes.count
    }
}

// MARK: Category lists (featured first, then every other place)

/// The ordered category lists, built once per (scope, home, groups, interests, hiddenBase) and shared by copies of the catalog.
/// Bounded: the least recently used list is dropped beyond `capacity` entries (a list can hold thousands of places).
final class CategoryListCache: @unchecked Sendable {
    struct Key: Hashable {
        let scope: Scope; let home: String; let groups: [String]; let interests: Set<Interest>; let hiddenBase: Set<PlaceGroup>
    }
    static let capacity = 8
    private let lock = NSLock()
    private var lists: [Key: [Place]] = [:]
    /// Keys from the least to the most recently used.
    private var order: [Key] = []

    func list(_ key: Key, build: () -> [Place]) -> [Place] {
        lock.lock()
        if let hit = lists[key] {
            if let i = order.firstIndex(of: key) { order.remove(at: i) }
            order.append(key)
            lock.unlock()
            return hit
        }
        lock.unlock()
        let built = build()
        lock.lock()
        lists[key] = built
        if let i = order.firstIndex(of: key) { order.remove(at: i) }
        order.append(key)
        while order.count > Self.capacity { lists[order.removeFirst()] = nil }
        lock.unlock()
        return built
    }
}

extension Catalog {
    /// The home country only matters in the home scope: global lists share one cache entry whatever the home country.
    private func listKey(_ scope: Scope, _ home: String, _ groups: [String], _ interests: Set<Interest>, _ hidden: Set<PlaceGroup>) -> CategoryListCache.Key {
        CategoryListCache.Key(scope: scope, home: scope == .global ? "" : home, groups: groups, interests: interests, hiddenBase: hidden)
    }

    /// One group in scope. A base group switched off in `hiddenBase` gives []. A base group: the featured places in the order of
    /// `places(group:featuredOnly: true)` (today's name order), then every other non-retired place in the order of the full list. An interest
    /// group is the one-element union (featured first by popularity, then the rest by popularity). `offset` / `limit` page through it.
    func categoryPlaces(in scope: Scope, homeCountry: String, group: PlaceGroup, interests: Set<Interest> = [],
                        hiddenBase: Set<PlaceGroup> = [], offset: Int = 0, limit: Int = Int.max) -> [Place] {
        let isBase = PlaceGroup.baseGroups.contains(group)
        if isBase, hiddenBase.contains(group) { return [] }
        if !isBase { return categoryPlaces(in: scope, homeCountry: homeCountry, groups: [group], interests: interests, hiddenBase: hiddenBase,
                                           offset: offset, limit: limit) }
        let key = listKey(scope, homeCountry, [group.rawValue], interests, hiddenBase)
        let list = categoryLists.list(key) {
            let featured = places(in: scope, homeCountry: homeCountry, group: group, query: "", featuredOnly: true,
                                  interests: interests, hiddenBase: hiddenBase)
            let all = places(in: scope, homeCountry: homeCountry, group: group, query: "", featuredOnly: false,
                             interests: interests, hiddenBase: hiddenBase)
            let have = Set(featured.map(\.id))
            return featured + all.filter { !have.contains($0.id) }
        }
        return Self.page(list, offset: offset, limit: limit)
    }

    /// Several groups (multi-select): the union without duplicates, the featured places first, then all the others; each part by popularity
    /// descending, then folded name, then id. A base group switched off in `hiddenBase` contributes nothing.
    func categoryPlaces(in scope: Scope, homeCountry: String, groups: Set<PlaceGroup>, interests: Set<Interest> = [],
                        hiddenBase: Set<PlaceGroup> = [], offset: Int = 0, limit: Int = Int.max) -> [Place] {
        let shown = groups.filter { !(PlaceGroup.baseGroups.contains($0) && hiddenBase.contains($0)) }
        let key = listKey(scope, homeCountry, shown.map(\.rawValue).sorted(), interests, hiddenBase)
        let list = categoryLists.list(key) {
            var seen = Set<String>(), union: [(place: Place, name: String)] = []
            for g in PlaceGroup.allCases where shown.contains(g) {
                for p in places(in: scope, homeCountry: homeCountry, group: g, query: "", featuredOnly: false,
                                interests: interests, hiddenBase: hiddenBase) where seen.insert(p.id).inserted {
                    union.append((p, Catalog.fold(p.name)))
                }
            }
            union.sort {
                if $0.place.popularity != $1.place.popularity { return $0.place.popularity > $1.place.popularity }
                return $0.name != $1.name ? $0.name < $1.name : $0.place.id < $1.place.id
            }
            return union.filter { $0.place.isFeatured }.map(\.place) + union.filter { !$0.place.isFeatured }.map(\.place)
        }
        return Self.page(list, offset: offset, limit: limit)
    }

    private static func page(_ list: [Place], offset: Int, limit: Int) -> [Place] {
        guard limit > 0, offset >= 0, offset < list.count else { return [] }
        let end = limit >= list.count - offset ? list.count : offset + limit
        return Array(list[offset..<end])
    }
}
