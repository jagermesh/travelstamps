import Testing
import Foundation
@testable import RoampassCore

/// Differential and timing tests for the catalog query API on the real bundled catalog (~12,800 places).
/// Behavior must match a straightforward reference; speed must fit a phone-friendly budget.
@Suite(.serialized)
struct CatalogPerformanceTests {
    // MARK: Helpers

    /// The bundled database: it carries the ratings and `rps_featured` (owner decision 2026-12-23), which the references below use.
    static func load() throws -> Catalog { try Catalog(databaseAt: BundledRpsCatalog.url) }   // a fresh instance every call

    static func fold(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// Reference: filter, then sort by folded name, then id.
    static func referencePlaces(_ catalog: Catalog, scope: Scope, home: String, kind: PlaceKind?, query: String,
                                featuredOnly: Bool = false, includingCountryOnly: Bool = false,
                                visited: Set<String> = [], hideUmbrellas: Bool = true) -> [Place] {
        let needle = fold(query.trimmingCharacters(in: .whitespacesAndNewlines))
        // Rank of a text match: 1 whole-name prefix, 2 prefix of a later word, 3 inside a word, 4 region only, 5 film title only
        // (a place matched by a film title but by neither its name nor its region; listed once, after every other match).
        func tier(_ key: String, _ p: Place) -> Int {
            if needle.isEmpty { return 0 }
            if key.hasPrefix(needle) { return 1 }
            var from = key.startIndex
            var inside = false
            while let r = key.range(of: needle, range: from..<key.endIndex) {
                let before = key[key.index(before: r.lowerBound)]   // r.lowerBound > start: the prefix case returned above
                // A word starts after any character that is neither a letter nor a digit: spaces, hyphens, en and em
                // dashes, apostrophes ("d'Arguin"), quotes, brackets, slashes.
                if !before.isLetter && !before.isNumber { return 2 }
                inside = true
                from = key.index(after: r.lowerBound)
            }
            return inside ? 3 : 4
        }
        let rows: [(Place, String, Int)] = catalog.places.compactMap { p in
            // A landmark of subtype city / capital has no base group: it is listed only through an enabled interest.
            let noBase = p.kind == .landmark && NoBaseGroupSubtypeTests.noBaseSubtypes.contains(p.subtype)
            if p.retired || (featuredOnly && (!p.isFeatured || noBase)) { return nil }
            // Series umbrellas (owner decision 2026-12-20): hidden unless visited. `hideUmbrellas: false` is the old, rule-free reference.
            if hideUmbrellas && p.umbrella && !visited.contains(p.id) { return nil }
            if scope == .home && !p.countryCodes.contains(home) { return nil }
            // Country-only places (any RU code, or the countryOnly flag) are hidden in Global (RussiaScopeTests).
            if scope == .global && p.isCountryOnly && !includingCountryOnly { return nil }
            if let kind, p.kind != kind { return nil }
            let key = fold(p.name)
            if !needle.isEmpty {
                let nameHit = key.range(of: needle) != nil
                let regionHit = p.allRegions.contains { fold($0).range(of: needle) != nil }
                let filmHit = p.films.contains { fold($0).range(of: needle) != nil }
                if !nameHit && !regionHit && !filmHit { return nil }
                if !nameHit && !regionHit { return (p, key, 5) }
            }
            return (p, key, tier(key, p))
        }
        // Empty query: folded name, then id. A non-empty query with `featuredOnly == false` (Explore search, owner decisions 2026-12-22/23):
        // tier, then the place's rating in the active context (country when Home, none for the group axis since this reference has no
        // group), score descending, a place without a score after every scored one (a stored 0 is a score), folded name, id. A non-empty
        // query with `featuredOnly == true` (the map) keeps the old order: tier, counted before not counted (SearchRankingInterestTests:
        // counted = featured), popularity descending, folded name, id.
        func shown(_ p: Place) -> Bool { p.isFeatured }   // since 2026-12-23 only the featured flag ranks; enabled categories play no part
        let context = RatingContext(country: scope == .home ? home : nil)
        let byRating = !featuredOnly
        return rows.sorted { a, b in
            if a.2 != b.2 { return a.2 < b.2 }
            if byRating, a.2 != 0 {
                let x = a.0.rps?.score(for: context), y = b.0.rps?.score(for: context)
                if let x, let y, x != y { return x > y }
                if (x == nil) != (y == nil) { return x != nil }
            } else {
                if a.2 != 0, shown(a.0) != shown(b.0) { return shown(a.0) }
                if a.2 != 0, a.0.popularity != b.0.popularity { return a.0.popularity > b.0.popularity }
            }
            return a.1 != b.1 ? a.1 < b.1 : a.0.id < b.0.id
        }.map(\.0)
    }

    /// Reference for `popular` (owner rule 2026-12-23): the WORLDWIDE RPS descending (a stored 0 is a score); unscored places after all
    /// scored ones; ties (and the whole unscored tail) by folded name, then id. `aiRating` and popularity play no part.
    static func referencePopular(_ catalog: Catalog, scope: Scope, home: String, kind: PlaceKind?,
                                 limit: Int, excluding: Set<String>, enabled: Set<Category> = Enabled.of(),
                                 visited: Set<String> = [],
                                 hideUmbrellas: Bool = true) -> [Place] {
        let rows: [(Place, String)] = catalog.places.compactMap { p in
            if hideUmbrellas && p.umbrella && !visited.contains(p.id) { return nil }
            // Owner rule 2026-12-23: featured AND a member of an enabled category; the Cities layer never widens suggestions.
            let shownBy = enabled.subtracting([.regionalCities])
            if p.retired || !p.isFeatured || !p.isShown(in: shownBy) || excluding.contains(p.id) { return nil }
            // Country-only places are hidden in Global and listed in `.home` of their own countries (owner decision).
            if scope == .global && p.isCountryOnly { return nil }
            if scope == .home && !p.countryCodes.contains(home) { return nil }
            if let kind, p.kind != kind { return nil }
            return (p, fold(p.name))
        }
        let rated = rows.filter { $0.0.rps?.global != nil }.sorted { a, b in
            if a.0.rps!.global! != b.0.rps!.global! { return a.0.rps!.global! > b.0.rps!.global! }
            return a.1 != b.1 ? a.1 < b.1 : a.0.id < b.0.id
        }
        let unrated = rows.filter { $0.0.rps?.global == nil }.sorted { a, b in
            a.1 != b.1 ? a.1 < b.1 : a.0.id < b.0.id
        }
        return Array((rated + unrated).prefix(max(limit, 0))).map(\.0)
    }

    static func referenceGroups(_ catalog: Catalog, scope: Scope, home: String, featuredOnly: Bool = false) -> [PlaceKind] {
        let present = Set(referencePlaces(catalog, scope: scope, home: home, kind: nil, query: "", featuredOnly: featuredOnly).map(\.kind))
        return PlaceKind.allCases.filter { present.contains($0) }
    }

    static func referenceSummary(_ catalog: Catalog, visits: [Visit], scope: Scope, home: String,
                                 hideUmbrellas: Bool = true) -> ProgressSummary {
        let visited = Set(visits.map(\.placeID))
        let shownPlaces = referencePlaces(catalog, scope: scope, home: home, kind: nil, query: "", visited: visited,
                                         hideUmbrellas: hideUmbrellas)
        // Global: visited country-only places count in visited and in total (they are added back), unvisited ones stay out.
        let hiddenVisited = scope == .global ? catalog.places.filter { !$0.retired && $0.isCountryOnly && visited.contains($0.id) } : []
        let all = shownPlaces + hiddenVisited
        // Owner decision 2026-12-23: base groups and interests are categories alike. A place is in a category when it has a base group
        // or carries an award interest (the Cities layer counts only when the caller enables it, which none of these comparisons does),
        // and it counts when it is featured or visited (a visited non-featured place counts on both sides).
        let everything = Set(CategorySets.award18)
        func categories(_ p: Place) -> [Category] {
            (p.hasKindCategory ? [p.kindCategory!] : []) + p.interests.filter(everything.contains).compactMap { Category(rawValue: $0.rawValue) }
        }
        let inScope = all.filter { !categories($0).isEmpty && ($0.isFeatured || visited.contains($0.id)) }
        var kinds: [KindProgress] = []
        for kind in PlaceKind.allCases {
            let ofKind = inScope.filter { $0.kind == kind }
            if ofKind.isEmpty { continue }
            kinds.append(KindProgress(kind: kind, visited: ofKind.filter { visited.contains($0.id) }.count, total: ofKind.count))
        }
        var groups: [GroupProgress] = []
        for group in Category.allCases {
            let ofGroup = inScope.filter { categories($0).contains(group) }
            if ofGroup.isEmpty { continue }
            groups.append(GroupProgress(group: group, visited: ofGroup.filter { visited.contains($0.id) }.count, total: ofGroup.count))
        }
        let extra = all.filter { categories($0).isEmpty && visited.contains($0.id) }.count
        return ProgressSummary(visited: kinds.reduce(0) { $0 + $1.visited },
                               total: kinds.reduce(0) { $0 + $1.total }, kinds: kinds, groups: groups, extraVisited: extra)
    }

    /// Deterministic SplitMix64.
    struct SeededGenerator: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    static func randomVisits(_ catalog: Catalog, count: Int, seed: UInt64) -> [Visit] {
        var rng = SeededGenerator(state: seed)
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        return (0..<count).map { i in
            let placeID = i % 25 == 24 ? "wd:Qunknown\(i)" : catalog.places.randomElement(using: &rng)!.id
            return Visit(id: UUID(), placeID: placeID, visitedAt: nil, note: "", inscription: "",
                         stampSeed: i, createdAt: now, updatedAt: now)
        }
    }

    static let homes = ["US", "CA", "AU", "FR", "JP"]
    static let queries = ["", " ", "park", "National", "yosemite", "zürich", "zurich", "ä", "x", "the", "Mount",
                          "maine", "alberta", "bavaria", "île", "ile de france", "catalonia",
                          "montana", "idaho", "north carolina", "mpumalanga", "nova scotia"]
    static let kinds: [PlaceKind?] = [nil] + PlaceKind.allCases.map { Optional($0) }

    /// Thread CPU time in nanoseconds: unaffected by other processes competing for the cores.
    static func cpuNanoseconds() -> UInt64 { clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) }

    /// Best (minimum) batch mean, in milliseconds of thread CPU time per call, after a warm-up batch.
    /// `body` must be synchronous: CPU time is read on the calling thread.
    static func bestMilliseconds(batches: Int = 6, iterations: Int, _ body: (Int) -> Void) -> Double {
        for i in 0..<iterations { body(i) }   // warm-up (also builds lazy indexes)
        var best = Double.infinity
        for _ in 0..<batches {
            let t0 = cpuNanoseconds()
            for i in 0..<iterations { body(i) }
            let ms = Double(cpuNanoseconds() - t0) / 1e6 / Double(iterations)
            best = min(best, ms)
        }
        return best
    }

    /// One shared catalog for the read-only correctness tests (the first-call test loads its own).
    private static let sharedResult = Result { try BundledRpsCatalog.load() }
    static func shared() throws -> Catalog { try sharedResult.get() }

    struct HomeKind: Sendable, CustomStringConvertible {
        let home: String
        let kind: PlaceKind?
        var description: String { "home=\(home) kind=\(kind?.rawValue ?? "all")" }
    }
    struct KindCase: Sendable, CustomStringConvertible {
        let kind: PlaceKind?
        var description: String { "kind=\(kind?.rawValue ?? "all")" }
    }
    struct PopularCase: Sendable, CustomStringConvertible {
        let scope: Scope
        let home: String
        let kind: PlaceKind?
        let limit: Int
        var description: String { "scope=\(scope) home=\(home) kind=\(kind?.rawValue ?? "all") limit=\(limit)" }
    }
    static let homeKindCases: [HomeKind] = homes.flatMap { h in kinds.map { HomeKind(home: h, kind: $0) } }
    static let kindCases: [KindCase] = kinds.map { KindCase(kind: $0) }
    static let popularCases: [PopularCase] = {
        var configs: [(Scope, String)] = [(.global, "US")]
        for home in ["US", "CA", "FR"] { configs.append((.home, home)) }
        return configs.flatMap { c in kinds.flatMap { k in [10, 300].map { PopularCase(scope: c.0, home: c.1, kind: k, limit: $0) } } }
    }()

    // MARK: Equivalence

    @Test(arguments: homeKindCases)
    func placesMatchReferenceForHomeScope(_ c: HomeKind) throws {
        let catalog = try Self.shared()
        for q in Self.queries {
            let got = catalog.places(in: .home, homeCountry: c.home, kind: c.kind, query: q, enabled: Enabled.of()).map(\.id)
            let want = Self.referencePlaces(catalog, scope: .home, home: c.home, kind: c.kind, query: q).map(\.id)
            #expect(got == want, "\(c) q='\(q)'")
        }
    }

    @Test(arguments: kindCases)
    func placesMatchReferenceForGlobalScope(_ c: KindCase) throws {
        let catalog = try Self.shared()
        for q in Self.queries {
            let got = catalog.places(in: .global, homeCountry: "US", kind: c.kind, query: q, enabled: Enabled.of()).map(\.id)
            let want = Self.referencePlaces(catalog, scope: .global, home: "US", kind: c.kind, query: q).map(\.id)
            #expect(got == want, "global \(c) q='\(q)'")
        }
    }

    @Test(arguments: homeKindCases)
    func featuredOnlyPlacesMatchReferenceForHomeScope(_ c: HomeKind) throws {
        let catalog = try Self.shared()
        for q in Self.queries {
            let got = catalog.places(in: .home, homeCountry: c.home, kind: c.kind, query: q, featuredOnly: true, enabled: Enabled.of()).map(\.id)
            let want = Self.referencePlaces(catalog, scope: .home, home: c.home, kind: c.kind, query: q, featuredOnly: true).map(\.id)
            #expect(got == want, "featured \(c) q='\(q)'")
        }
    }

    @Test(arguments: kindCases)
    func featuredOnlyPlacesMatchReferenceForGlobalScope(_ c: KindCase) throws {
        let catalog = try Self.shared()
        for q in Self.queries {
            let got = catalog.places(in: .global, homeCountry: "US", kind: c.kind, query: q, featuredOnly: true, enabled: Enabled.of()).map(\.id)
            let want = Self.referencePlaces(catalog, scope: .global, home: "US", kind: c.kind, query: q, featuredOnly: true).map(\.id)
            #expect(got == want, "featured global \(c) q='\(q)'")
        }
    }

    @Test(arguments: homes)
    func featuredOnlyGroupsMatchReferenceForHome(_ home: String) throws {
        let catalog = try Self.shared()
        #expect(catalog.groups(in: .home, homeCountry: home, featuredOnly: true)
                == Self.referenceGroups(catalog, scope: .home, home: home, featuredOnly: true), "home=\(home)")
    }

    @Test func featuredOnlyGroupsMatchReferenceGlobally() throws {
        let catalog = try Self.shared()
        #expect(catalog.groups(in: .global, homeCountry: "US", featuredOnly: true)
                == Self.referenceGroups(catalog, scope: .global, home: "US", featuredOnly: true))
    }

    @Test func featuredOnlyIsAStrictSubsetOfAllPlacesInTheRealCatalog() throws {
        // Guards the featured differential tests against being vacuous.
        let catalog = try Self.shared()
        let all = catalog.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())
        let featured = catalog.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of())
        try #require(!featured.isEmpty)
        #expect(featured.count < all.count)
        #expect(featured.allSatisfy { $0.isFeatured })
    }

    @Test(arguments: popularCases)
    func popularMatchesReference(_ c: PopularCase) throws {
        let catalog = try Self.shared()
        let excluded = Set(catalog.places.filter { !$0.retired }.prefix(20).map(\.id))
            .union(catalog.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of()).map(\.id))
        for ex in [Set<String>(), excluded] {
            let got = catalog.popular(in: c.scope, homeCountry: c.home, kind: c.kind, limit: c.limit, excluding: ex, enabled: Enabled.of()).map(\.id)
            let want = Self.referencePopular(catalog, scope: c.scope, home: c.home, kind: c.kind, limit: c.limit, excluding: ex).map(\.id)
            #expect(got == want, "\(c) ex=\(ex.count)")
        }
    }

    struct GroupCase: Sendable, CustomStringConvertible {
        let name: String
        let enabled: Set<Category>
        var description: String { name }
    }
    static let groupCases = [
        GroupCase(name: "all categories", enabled: Set(Category.allCases)),
        GroupCase(name: "one interest and the kind categories", enabled: Enabled.of([.castles])),
        GroupCase(name: "landmarks off", enabled: Enabled.of([], hidden: [.landmarks])),
        GroupCase(name: "national and historic off + all interests", enabled: Enabled.of(Set(CategorySets.stored), hidden: [.nationalParks, .historicSites])),
    ]

    @Test(arguments: groupCases, [Scope.global, .home])
    func popularMatchesReferenceWithInterestsAndHiddenGroups(_ g: GroupCase, _ scope: Scope) throws {
        let catalog = try Self.shared()
        for kind in [nil, PlaceKind.landmark, .national] {
            let got = catalog.popular(in: scope, homeCountry: "US", kind: kind, limit: 300, excluding: [],
                                      enabled: g.enabled).map(\.id)
            let want = Self.referencePopular(catalog, scope: scope, home: "US", kind: kind, limit: 300, excluding: [],
                                             enabled: g.enabled).map(\.id)
            // A hidden base group can legitimately empty its own kind; the unfiltered list never is.
            if kind == nil { #expect(!want.isEmpty, "\(g) \(scope)") }
            #expect(got == want, "\(g) \(scope) \(kind?.rawValue ?? "all")")
        }
    }

    @Test func theReferenceHidesCountryOnlyPlacesInGlobalAndListsThemAtHome() throws {
        let catalog = try Self.shared()
        for (scope, home) in [(Scope.global, "US"), (.global, "RU"), (.home, "US")] {
            let r = Self.referencePopular(catalog, scope: scope, home: home, kind: nil, limit: 2_000, excluding: [],
                                          enabled: Enabled.of(Set(CategorySets.stored)))
            #expect(r.allSatisfy { !$0.isCountryOnly }, "\(scope) \(home)")
        }
        // The rule is not vacuous: the catalog has RU places, Moscow is hidden in Global and listed with Russia as the scope.
        #expect(catalog.places.contains { $0.countryCodes.contains("RU") })
        let global = Self.referencePopular(catalog, scope: .global, home: "US", kind: nil, limit: 2_000, excluding: [],
                                           enabled: Enabled.of(Set(CategorySets.stored)))
        #expect(!global.contains { $0.id == "wd:Q649" })
        let ru = Self.referencePopular(catalog, scope: .home, home: "RU", kind: nil, limit: 2_000, excluding: [],
                                       enabled: Enabled.of(Set(CategorySets.stored)))
        #expect(!ru.isEmpty && ru.allSatisfy { $0.countryCodes.contains("RU") } && ru.contains { $0.id == "wd:Q649" })
    }

    @Test func referencePopularIsNotVacuous() throws {
        let catalog = try Self.shared()
        let r = Self.referencePopular(catalog, scope: .global, home: "US", kind: nil, limit: 300, excluding: [])
        #expect(!r.isEmpty && r.count == 300)
        let ratings = r.compactMap { $0.rps?.global }
        #expect(!ratings.isEmpty, "the list really contains scored places")
        let first = try #require(r.first)
        #expect(first.rps?.global == ratings.max(), "the first entry has the highest worldwide score in the list")
        // Scored places come first, and their scores never rise down the list.
        #expect(r.prefix(ratings.count).allSatisfy { $0.rps?.global != nil }, "unscored places only after all scored ones")
        #expect(zip(ratings, ratings.dropFirst()).allSatisfy { $0 >= $1 }, "scored part is non-increasing")
    }

    /// Self-check of the reference on a tiny synthetic catalog, so neither branch of it can be dropped unnoticed:
    /// scored first (score desc, ties folded name then id), then unscored (folded name, then id; popularity does not rank).
    @Test func referencePopularOrdersScoredThenUnscoredWithTieBreaks() throws {
        func place(_ id: String, _ name: String, rating: Double?, pop: Int) -> Place {
            Place(id: id, name: name, countryCodes: ["US"], kind: .national, subtype: "x", biome: .forest, latitude: 10, longitude: 20,
                  popularity: pop, aiRating: 10 - (rating ?? 0), rps: rating.map { PlaceRatings(global: $0) })
        }
        let catalog = Catalog(places: [
            place("wd:u1", "Zulu", rating: nil, pop: 900),        // unscored, most popular, last name
            place("wd:u2", "Yankee", rating: nil, pop: 100),
            place("wd:u3", "Xray", rating: nil, pop: 100),
            place("wd:u4", "Xray", rating: nil, pop: 100),        // same name as u3: id decides
            place("wd:r0", "Zero Rated", rating: 0.0, pop: 1),    // a stored 0 is a score: before every unscored place
            place("wd:r1", "Beta", rating: 8.0, pop: 9_000),      // tie: name decides, not popularity or id
            place("wd:r2", "Alpha", rating: 8.0, pop: 1),
            place("wd:r3", "Álpha", rating: 8.0, pop: 1),         // folds equal to Alpha: id decides
            place("wd:r4", "Top", rating: 9.5, pop: 1),
        ], countries: [])
        let ids = Self.referencePopular(catalog, scope: .global, home: "US", kind: nil, limit: 100, excluding: []).map(\.id)
        #expect(ids == ["wd:r4", "wd:r2", "wd:r3", "wd:r1", "wd:r0", "wd:u3", "wd:u4", "wd:u2", "wd:u1"], "got \(ids)")
    }

    @Test func referenceQueriesAreNotAllEmpty() throws {
        // Guards against a vacuous differential test.
        let catalog = try Self.shared()
        let nonEmpty = Self.queries.filter {
            !Self.referencePlaces(catalog, scope: .global, home: "US", kind: nil, query: $0).isEmpty
        }
        #expect(nonEmpty.count >= 6)
        #expect(Self.referencePlaces(catalog, scope: .global, home: "US", kind: nil, query: "").count > 5000)
    }

    @Test(arguments: homes)
    func groupsMatchReferenceForHome(_ home: String) throws {
        let catalog = try Self.shared()
        #expect(catalog.groups(in: .home, homeCountry: home) == Self.referenceGroups(catalog, scope: .home, home: home), "home=\(home)")
    }

    @Test func groupsMatchReferenceGlobally() throws {
        let catalog = try Self.shared()
        #expect(catalog.groups(in: .global, homeCountry: "US") == Self.referenceGroups(catalog, scope: .global, home: "US"))
    }

    @Test(arguments: homes)
    func progressSummaryMatchesReferenceWithNoVisitsForHome(_ home: String) throws {
        let catalog = try Self.shared()
        #expect(Progress.summary(catalog: catalog, visits: [], scope: .home, homeCountry: home, enabled: Enabled.of())
                == Self.referenceSummary(catalog, visits: [], scope: .home, home: home), "home=\(home)")
    }

    @Test func progressSummaryMatchesReferenceWithNoVisitsGlobally() throws {
        let catalog = try Self.shared()
        #expect(Progress.summary(catalog: catalog, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
                == Self.referenceSummary(catalog, visits: [], scope: .global, home: "US"))
    }

    @Test(arguments: homes)
    func progressSummaryMatchesReferenceWithRandomVisitsForHome(_ home: String) throws {
        let catalog = try Self.shared()
        let visits = Self.randomVisits(catalog, count: 200, seed: 42)
        #expect(Progress.summary(catalog: catalog, visits: visits, scope: .home, homeCountry: home, enabled: Enabled.of())
                == Self.referenceSummary(catalog, visits: visits, scope: .home, home: home), "home=\(home)")
    }

    @Test func progressSummaryMatchesReferenceWithRandomVisitsGlobally() throws {
        let catalog = try Self.shared()
        let visits = Self.randomVisits(catalog, count: 200, seed: 42)
        let global = Progress.summary(catalog: catalog, visits: visits, scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(global == Self.referenceSummary(catalog, visits: visits, scope: .global, home: "US"))
        // Non-vacuous: visits happened in several kinds. Rings cover every category, so a visit is "extra" only when the place is in
        // no category at all: no base group (city, capital, airport) and no award interest (cities of the browsing layer only).
        let everything = Set(CategorySets.award18)
        let visited = Set(visits.map(\.placeID))
        let expectedExtra = catalog.places.filter { visited.contains($0.id) && !($0.hasKindCategory || $0.interests.contains(where: everything.contains)) }.count
        #expect(global.visited > 0)
        #expect(global.extraVisited > 0)
        #expect(global.extraVisited == expectedExtra)
        #expect(!global.kinds.isEmpty)
        #expect(global.kinds.contains { $0.visited > 0 })
    }

    // MARK: Identity

    @Test func repeatedPlacesCallsReturnIdenticalArrays() throws {
        let catalog = try Self.shared()
        for q in ["", "national", "ä"] {
            let first = catalog.places(in: .global, homeCountry: "US", kind: nil, query: q, enabled: Enabled.of())
            let second = catalog.places(in: .global, homeCountry: "US", kind: nil, query: q, enabled: Enabled.of())
            let third = catalog.places(in: .home, homeCountry: "US", kind: .national, query: q, enabled: Enabled.of())
            let fourth = catalog.places(in: .home, homeCountry: "US", kind: .national, query: q, enabled: Enabled.of())
            #expect(first == second)
            #expect(third == fourth)
            #expect(first.map(\.id) == second.map(\.id))
        }
    }

    // MARK: Performance (debug configuration)
    //
    // Timing uses thread CPU time, the best of several batches after a warm-up. The main assertion is
    // relative: the indexed query must beat a brute-force reference timed in the same test. The absolute
    // limit (about 5x the old budget) is only a safety net against pathological regressions.

    @Test func typingNationalParkGloballyIsMuchFasterThanTheReference() throws {
        let catalog = try Self.shared()
        let full = Array("national park")
        let prefixes = (0..<full.count).map { String(full.prefix($0 + 1)) }
        let fast = Self.bestMilliseconds(iterations: 100) { i in
            _ = catalog.places(in: .global, homeCountry: "US", kind: nil, query: prefixes[i % prefixes.count], enabled: Enabled.of())
        }
        let reference = Self.bestMilliseconds(batches: 3, iterations: 4) { i in
            _ = Self.referencePlaces(catalog, scope: .global, home: "US", kind: nil, query: prefixes[i % prefixes.count])
        }
        #expect(fast <= reference / 3, "fast \(fast) ms vs reference \(reference) ms")
        #expect(fast < 20, "fast \(fast) ms")
    }

    @Test func homeScopePlacesIsMuchFasterThanTheReference() throws {
        let catalog = try Self.shared()
        let fast = Self.bestMilliseconds(iterations: 50) { i in
            _ = catalog.places(in: .home, homeCountry: Self.homes[i % Self.homes.count], kind: nil, query: "", enabled: Enabled.of())
        }
        let reference = Self.bestMilliseconds(batches: 3, iterations: 5) { i in
            _ = Self.referencePlaces(catalog, scope: .home, home: Self.homes[i % Self.homes.count], kind: nil, query: "")
        }
        #expect(fast <= reference / 3, "fast \(fast) ms vs reference \(reference) ms")
        #expect(fast < 20, "fast \(fast) ms")
    }

    @Test func progressSummaryWith200VisitsIsMuchFasterThanTheReference() throws {
        let catalog = try Self.shared()
        let visits = Self.randomVisits(catalog, count: 200, seed: 7)
        let fast = Self.bestMilliseconds(iterations: 20) { i in
            _ = Progress.summary(catalog: catalog, visits: visits, scope: i % 2 == 0 ? .global : .home, homeCountry: "US", enabled: Enabled.of())
        }
        let reference = Self.bestMilliseconds(batches: 3, iterations: 4) { i in
            _ = Self.referenceSummary(catalog, visits: visits, scope: i % 2 == 0 ? .global : .home, home: "US")
        }
        #expect(fast <= reference / 3, "fast \(fast) ms vs reference \(reference) ms")
        #expect(fast < 40, "fast \(fast) ms")
    }

    @Test func firstCallIncludingIndexBuildIsBoundedByTheReferenceScan() throws {
        // Fresh catalogs so the lazy index is built inside the timed call; best of three.
        var best = Double.infinity
        for _ in 0..<3 {
            let catalog = try Self.load()
            let t0 = Self.cpuNanoseconds()
            _ = catalog.places(in: .global, homeCountry: "US", kind: nil, query: "park", enabled: Enabled.of())
            best = min(best, Double(Self.cpuNanoseconds() - t0) / 1e6)
        }
        let catalog = try Self.shared()
        let reference = Self.bestMilliseconds(batches: 3, iterations: 3) { _ in
            _ = Self.referencePlaces(catalog, scope: .global, home: "US", kind: nil, query: "park")
        }
        #expect(best <= reference * 5, "first call \(best) ms vs one reference scan \(reference) ms")
        #expect(best < 2000, "first call \(best) ms")
    }
}
