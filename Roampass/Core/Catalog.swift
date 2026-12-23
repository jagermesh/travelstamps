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
    /// The query index of every place but the series umbrellas (always hidden unless visited). Cached buckets live here and never
    /// see a visit; `index(for:)` adds the visited umbrellas on top.
    private let baseLookup: CatalogLookup
    /// The non-retired umbrellas with the ids a visit on them may carry (the id itself and its aliases), and the other places.
    private let umbrellas: [(place: Place, ids: [String])]
    private let nonUmbrellaPlaces: [Place]
    /// Lookups that include a set of visited umbrellas, keyed by that set (at most a few kept).
    private let umbrellaLookups = UmbrellaLookupCache()
    /// Award totals derived from the whole catalog, computed once per catalog (shared by copies of the struct).
    private let totals = AwardTotalsCache()
    /// Ordered category lists (see `categoryPlaces`), built once per key.
    fileprivate let categoryLists = CategoryListCache()

    private struct Payload: Decodable {
        let places: [Place]
        let countries: [CountryProfile]
        let aliases: [String: String]?
    }

    /// Not private: `CatalogDatabase.swift` builds a catalog from rows through it, after `validate`.
    init(places: [Place], countries: [CountryProfile], aliases: [String: String] = [:]) {
        self.places = places
        self.countries = countries
        self.aliases = aliases
        self.index = Dictionary(uniqueKeysWithValues: places.map { ($0.id, $0) })
        let umbrellaPlaces = places.filter { $0.umbrella && !$0.retired }
        self.nonUmbrellaPlaces = umbrellaPlaces.isEmpty ? places : places.filter { !$0.umbrella }
        self.baseLookup = CatalogLookup(places: nonUmbrellaPlaces)
        var aliasesOf: [String: [String]] = [:]
        for key in aliases.keys {
            let target = Catalog.canonical(key, in: aliases)
            if target != key { aliasesOf[target, default: []].append(key) }
        }
        self.umbrellas = umbrellaPlaces.map { ($0, [$0.id] + (aliasesOf[$0.id] ?? [])) }
    }

    /// Alias resolution shared by `canonicalID` and `init` (which cannot call an instance method yet).
    private static func canonical(_ id: String, in aliases: [String: String]) -> String {
        guard !aliases.isEmpty, var current = aliases[id] else { return id }
        var seen: Set<String> = [id]
        while let next = aliases[current], next != current {
            guard seen.insert(current).inserted else { return id }
            current = next
        }
        return current
    }

    /// The one rule for series umbrellas: an umbrella is part of a list, search, count or total only when one of `visitedIDs`
    /// (raw visit place ids, aliases allowed) resolves to it. Sorted by id; empty for a catalog without umbrellas.
    func visibleUmbrellas(visitedIDs: Set<String>) -> [Place] {
        guard !umbrellas.isEmpty, !visitedIDs.isEmpty else { return [] }
        return umbrellas.filter { u in u.ids.contains { visitedIDs.contains($0) } }.map(\.place).sorted { $0.id < $1.id }
    }

    /// Ids of the umbrellas that one of `placeIDs` (raw visit ids, aliases allowed) resolves to. The small value screens keep in their
    /// task keys and pass back as `visitedIDs`; empty (and free) for a catalog without umbrellas.
    var hasUmbrellas: Bool { !umbrellas.isEmpty }

    func visitedUmbrellaIDs<S: Sequence>(_ placeIDs: S) -> Set<String> where S.Element == String {
        guard !umbrellas.isEmpty else { return [] }
        return Set(visibleUmbrellas(visitedIDs: Set(placeIDs)).map(\.id))
    }

    /// The query index for the umbrellas the visits reveal: the shared umbrella-free one when there are none.
    private func index(for visitedIDs: Set<String>) -> CatalogLookup {
        let shown = visibleUmbrellas(visitedIDs: visitedIDs)
        guard !shown.isEmpty else { return baseLookup }
        return umbrellaLookups.lookup(for: shown.map(\.id)) { CatalogLookup(places: nonUmbrellaPlaces + shown) }
    }

    static func decode(from data: Data) throws -> Catalog {
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        try validate(places: payload.places, countries: payload.countries)
        return Catalog(places: payload.places, countries: payload.countries, aliases: payload.aliases ?? [:])
    }

    /// The one rule set for both load paths (JSON and SQLite): unique ids, country codes, coordinate ranges.
    static func validate(places: [Place], countries: [CountryProfile]) throws {
        var seen = Set<String>()
        for p in places {
            guard seen.insert(p.id).inserted else { throw CatalogError.duplicateID(p.id) }
            for code in p.countryCodes where !isValid(code) { throw CatalogError.invalidCountryCode(code) }
            guard (-90.0...90.0).contains(p.latitude) else { throw CatalogError.invalidLatitude(p.id) }
            guard (-180.0...180.0).contains(p.longitude) else { throw CatalogError.invalidLongitude(p.id) }
        }
        for c in countries where !isValid(c.countryCode) {
            throw CatalogError.invalidCountryCode(c.countryCode)
        }
    }

    private static func isValid(_ code: String) -> Bool {
        code.utf8.count == 2 && code.utf8.allSatisfy { $0 >= 65 && $0 <= 90 }
    }

    /// Non-retired places per interest (any featured flag). Computed once.
    /// Umbrellas count only when visited (`visitedIDs`).
    func interestTotals(visitedIDs: Set<String> = []) -> [Interest: Int] {
        var t = totals.interestTotals(places)
        for p in visibleUmbrellas(visitedIDs: visitedIDs) where !p.retired { for i in p.interests { t[i, default: 0] += 1 } }
        return t
    }

    /// Distinct `primaryCountry(home:)` codes of the non-retired places. Computed once per `home`.
    func countryTotal(home: String, visitedIDs: Set<String> = []) -> Int {
        let base = totals.countryCodes(places, home: home)
        let extra = visibleUmbrellas(visitedIDs: visitedIDs).compactMap { $0.primaryCountry(home: home) }.filter { !base.contains($0) }
        return base.count + Set(extra).count
    }

    /// Lookup by ID; includes retired places so old visits still resolve.
    func place(id: String) -> Place? { index[id] ?? (aliases.isEmpty ? nil : index[canonicalID(id)]) }

    /// The kept id for an alias (a dropped duplicate), else the id itself, also for unknown ids. Follows alias chains and
    /// stops at a cycle (the id is returned unchanged then), so it always terminates.
    func canonicalID(_ id: String) -> String {
        Catalog.canonical(id, in: aliases)
    }

    func profile(for countryCode: String) -> CountryProfile? {
        countries.first { $0.countryCode == countryCode }
    }

    /// The single scope / kind / text filter (name or region). Retired places are excluded. Empty query: folded name, then id. Non-empty: tier (name prefix, later-word prefix, inside a word, region only), then popularity descending, folded name, id.
    func places(in scope: Scope, homeCountry: String, kind: PlaceKind?, query: String,
                featuredOnly: Bool = false, interests: Set<Interest> = [], hiddenBase: Set<PlaceGroup> = [],
                includingCountryOnly: Bool = false, visitedIDs: Set<String> = []) -> [Place] {
        let needle = Array(Catalog.fold(query.trimmingCharacters(in: .whitespacesAndNewlines)).utf8)
        let lookup = index(for: visitedIDs)
        let bucket = includingCountryOnly && scope == .global
            ? lookup.bucketIncludingCountryOnly(kind: kind, featuredOnly: featuredOnly, interests: interests, hiddenBase: hiddenBase)
            : lookup.bucket(scope: scope, home: homeCountry, kind: kind, featuredOnly: featuredOnly, interests: interests,
                            hiddenBase: hiddenBase)
        return lookup.select(bucket, needle: needle, interests: interests, hiddenBase: hiddenBase)
    }

    /// Same filter as the kind variant, for a `PlaceGroup`: shared scope buckets and text search, so results are the
    /// kind variant's places that belong to the group, in the same order.
    func places(in scope: Scope, homeCountry: String, group: PlaceGroup, query: String,
                featuredOnly: Bool = false, interests: Set<Interest> = [], hiddenBase: Set<PlaceGroup> = [],
                visitedIDs: Set<String> = []) -> [Place] {
        let needle = Array(Catalog.fold(query.trimmingCharacters(in: .whitespacesAndNewlines)).utf8)
        let lookup = index(for: visitedIDs)
        return lookup.select(lookup.bucket(scope: scope, home: homeCountry, group: group, featuredOnly: featuredOnly,
                                           interests: interests, hiddenBase: hiddenBase),
                             needle: needle, interests: interests, hiddenBase: hiddenBase)
    }

    /// Number of non-retired featured places of `group` in scope.
    func featuredCount(in scope: Scope, homeCountry: String, group: PlaceGroup, interests: Set<Interest> = [],
                       hiddenBase: Set<PlaceGroup> = [], visitedIDs: Set<String> = []) -> Int {
        index(for: visitedIDs).count(scope: scope, home: homeCountry, group: group, featuredOnly: true, interests: interests, hiddenBase: hiddenBase)
    }

    /// Non-retired places featured only, by popularity descending, then folded name, then id; scope / kind as `places`.
    func popular(in scope: Scope, homeCountry: String, kind: PlaceKind?, limit: Int,
                 excluding: Set<String>, interests: Set<Interest> = [], hiddenBase: Set<PlaceGroup> = [],
                 visitedIDs: Set<String> = []) -> [Place] {
        index(for: visitedIDs).popular(scope: scope, home: homeCountry, kind: kind, limit: limit,
                       excluding: aliases.isEmpty ? excluding : Set(excluding.map(canonicalID)),
                       // The Cities layer never widens the suggestions: only the featured flag (and the award interests) decide.
                       interests: interests.contains(.regionalCities) ? interests.subtracting([.regionalCities]) : interests,
                       hiddenBase: hiddenBase)
    }

    /// The places Suggested does not list: every shown place of the scope / kind (same rules as the category lists, Russian
    /// places included), minus `excluding` (visited and Suggested ids, alias-aware), featured first, then popularity
    /// descending, folded name, id. `offset` / `limit` page through the result; the order is cached per query.
    func restOfPlaces(in scope: Scope, homeCountry: String, kind: PlaceKind? = nil, interests: Set<Interest> = [],
                      hiddenBase: Set<PlaceGroup> = [], excluding: Set<String> = [], offset: Int, limit: Int,
                      visitedIDs: Set<String> = []) -> [Place] {
        index(for: visitedIDs).rest(scope: scope, home: homeCountry, kind: kind, interests: interests, hiddenBase: hiddenBase,
                    excluding: aliases.isEmpty ? excluding : Set(excluding.map(canonicalID)), offset: offset, limit: limit)
    }

    /// Kinds that have at least one place in scope, in fixed order.
    func groups(in scope: Scope, homeCountry: String, featuredOnly: Bool = false,
                visitedIDs: Set<String> = []) -> [PlaceKind] {
        let lookup = index(for: visitedIDs)
        return PlaceKind.allCases.filter { lookup.count(scope: scope, home: homeCountry, kind: $0, featuredOnly: featuredOnly) > 0 }
    }

    /// Number of non-retired places of `kind` in scope (bucket size, no allocation).
    func activeCount(in scope: Scope, homeCountry: String, kind: PlaceKind, visitedIDs: Set<String> = []) -> Int {
        index(for: visitedIDs).count(scope: scope, home: homeCountry, kind: kind)
    }

    /// Number of non-retired featured places of `kind` in scope.
    func featuredCount(in scope: Scope, homeCountry: String, kind: PlaceKind, interests: Set<Interest> = [],
                       hiddenBase: Set<PlaceGroup> = [], visitedIDs: Set<String> = []) -> Int {
        index(for: visitedIDs).count(scope: scope, home: homeCountry, kind: kind, featuredOnly: true, interests: interests, hiddenBase: hiddenBase)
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
    private var countries: [String: Set<String>] = [:]

    func interestTotals(_ places: [Place]) -> [Interest: Int] {
        lock.lock(); defer { lock.unlock() }
        if let interests { return interests }
        var t: [Interest: Int] = [:]
        for p in places where !p.retired && !p.umbrella { for i in p.interests { t[i, default: 0] += 1 } }
        interests = t
        return t
    }

    /// The distinct `primaryCountry(home:)` codes of the non-retired, non-umbrella places.
    func countryCodes(_ places: [Place], home: String) -> Set<String> {
        lock.lock(); defer { lock.unlock() }
        if let c = countries[home] { return c }
        var codes = Set<String>()
        for p in places where !p.retired && !p.umbrella { if let c = p.primaryCountry(home: home) { codes.insert(c) } }
        countries[home] = codes
        return codes
    }
}

/// Lock-protected memo of the query indexes that include visited umbrellas, by the sorted umbrella ids. Bounded (a lookup is large).
final class UmbrellaLookupCache: @unchecked Sendable {
    private let lock = NSLock()
    private var store: [[String]: CatalogLookup] = [:]
    private var order: [[String]] = []
    private static let capacity = 3

    /// Built once per key: the lock is held while building, so tasks that ask for the same new key together wait for the one build
    /// instead of each building a copy. The build touches no other lock, so this cannot deadlock; a rare build delays other keys only.
    func lookup(for ids: [String], build: () -> CatalogLookup) -> CatalogLookup {
        lock.lock(); defer { lock.unlock() }
        if let hit = store[ids] {
            order.removeAll { $0 == ids }; order.append(ids)
            return hit
        }
        let built = build()
        store[ids] = built
        order.append(ids)
        while order.count > Self.capacity { store[order.removeFirst()] = nil }
        return built
    }
}

// MARK: Category lists (featured first, then every other place)

/// The ordered category lists, built once per (scope, home, groups, interests, hiddenBase) and shared by copies of the catalog.
/// Bounded: the least recently used list is dropped beyond `capacity` entries (a list can hold thousands of places).
final class CategoryListCache: @unchecked Sendable {
    struct Key: Hashable {
        let scope: Scope; let home: String; let groups: [String]; let interests: Set<Interest>; let hiddenBase: Set<PlaceGroup>
        /// Ids of the visited umbrellas the list includes (sorted), so a list never serves another visit set.
        let umbrellas: [String]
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
    private func listKey(_ scope: Scope, _ home: String, _ groups: [String], _ interests: Set<Interest>, _ hidden: Set<PlaceGroup>,
                         _ umbrellas: [String]) -> CategoryListCache.Key {
        CategoryListCache.Key(scope: scope, home: scope == .global ? "" : home, groups: groups, interests: interests, hiddenBase: hidden,
                              umbrellas: umbrellas)
    }

    /// One group in scope. A base group switched off in `hiddenBase` gives []. A base group: the featured places in the order of
    /// `places(group:featuredOnly: true)` (today's name order), then every other non-retired place in the order of the full list. An interest
    /// group is the one-element union (featured first by popularity, then the rest by popularity). `offset` / `limit` page through it.
    func categoryPlaces(in scope: Scope, homeCountry: String, group: PlaceGroup, interests: Set<Interest> = [],
                        hiddenBase: Set<PlaceGroup> = [], offset: Int = 0, limit: Int = Int.max,
                        visitedIDs: Set<String> = []) -> [Place] {
        let isBase = PlaceGroup.baseGroups.contains(group)
        if isBase, hiddenBase.contains(group) { return [] }
        if !isBase { return categoryPlaces(in: scope, homeCountry: homeCountry, groups: [group], interests: interests, hiddenBase: hiddenBase,
                                           offset: offset, limit: limit, visitedIDs: visitedIDs) }
        let key = listKey(scope, homeCountry, [group.rawValue], interests, hiddenBase, visibleUmbrellas(visitedIDs: visitedIDs).map(\.id))
        let list = categoryLists.list(key) {
            let featured = places(in: scope, homeCountry: homeCountry, group: group, query: "", featuredOnly: true,
                                  interests: interests, hiddenBase: hiddenBase, visitedIDs: visitedIDs)
            let all = places(in: scope, homeCountry: homeCountry, group: group, query: "", featuredOnly: false,
                             interests: interests, hiddenBase: hiddenBase, visitedIDs: visitedIDs)
            let have = Set(featured.map(\.id))
            return featured + all.filter { !have.contains($0.id) }
        }
        return Self.page(list, offset: offset, limit: limit)
    }

    /// Several groups (multi-select): the union without duplicates, the featured places first, then all the others; each part by popularity
    /// descending, then folded name, then id. A base group switched off in `hiddenBase` contributes nothing.
    func categoryPlaces(in scope: Scope, homeCountry: String, groups: Set<PlaceGroup>, interests: Set<Interest> = [],
                        hiddenBase: Set<PlaceGroup> = [], offset: Int = 0, limit: Int = Int.max,
                        visitedIDs: Set<String> = []) -> [Place] {
        let shown = groups.filter { !(PlaceGroup.baseGroups.contains($0) && hiddenBase.contains($0)) }
        let key = listKey(scope, homeCountry, shown.map(\.rawValue).sorted(), interests, hiddenBase,
                          visibleUmbrellas(visitedIDs: visitedIDs).map(\.id))
        let list = categoryLists.list(key) {
            var seen = Set<String>(), union: [(place: Place, name: String)] = []
            for g in PlaceGroup.allCases where shown.contains(g) {
                for p in places(in: scope, homeCountry: homeCountry, group: g, query: "", featuredOnly: false,
                                interests: interests, hiddenBase: hiddenBase, visitedIDs: visitedIDs) where seen.insert(p.id).inserted {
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
