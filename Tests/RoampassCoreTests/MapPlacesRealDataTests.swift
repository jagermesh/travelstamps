import Testing
import Foundation
@testable import RoampassCore

// Real-data twin of MapPlacesTests (rule and API assumed: see its header). The expected lists come from an independent brute force over
// `Catalog.places` (rows of the bundled `Roampass/Resources/roampass.sqlite`, which carries the ratings), never from `mapPlaces`.
struct MapPlacesRealDataTests {
    private static let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Roampass/Resources/roampass.sqlite")
    private static let result = Result { try Catalog(databaseAt: url) }
    static func catalog() throws -> Catalog { try result.get() }

    // MARK: Independent oracle

    private static func fold(_ s: String) -> String { s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil) }

    /// Best score over every rating row, read straight from the four axes; nil when the place has no row.
    static func best(_ p: Place) -> Double? {
        guard let r = p.rps else { return nil }
        var all: [Double] = []
        if let g = r.global { all.append(g) }
        all += r.country.values
        all += r.interest.values
        for byGroup in r.countryInterest.values { all += byGroup.values }
        return all.max()
    }

    /// Inside the rectangle, written out again (lon wrap when minLon > maxLon), edges inclusive.
    static func inside(_ p: Place, _ r: MapRect) -> Bool {
        guard p.latitude >= r.minLat, p.latitude <= r.maxLat else { return false }
        if r.minLon <= r.maxLon { return p.longitude >= r.minLon && p.longitude <= r.maxLon }
        return p.longitude >= r.minLon || p.longitude <= r.maxLon
    }

    static func categoryOK(_ p: Place, enabled: Set<Category>, selected: Category?) -> Bool {
        if let selected { guard enabled.contains(selected), p.categories.contains(selected) else { return false } }
        return p.isShown(in: enabled)
    }

    static func inScope(_ p: Place, scope: Scope, home: String) -> Bool {
        switch scope {
        case .global: return !(p.countryOnly || p.countryCodes.contains("RU"))
        case .home: return p.countryCodes.contains(home)
        }
    }

    /// The map order: best score descending, unrated last, then folded name, then id.
    static func mapOrder(_ ps: [Place]) -> [Place] {
        ps.map { (p: $0, s: best($0), n: fold($0.name)) }.sorted { a, b in
            switch (a.s, b.s) {
            case let (x?, y?) where x != y: return x > y
            case (nil, .some): return false
            case (.some, nil): return true
            default: break
            }
            if a.n != b.n { return a.n < b.n }
            return a.p.id < b.p.id
        }.map(\.p)
    }

    /// The rule written out again: the N best rated eligible UNVISITED places inside the rect (visited places never use up N), plus every
    /// visited place inside the rect that is not retired and passes the category / chip rule (any scope, any rating, umbrellas allowed).
    /// `visited` holds canonical ids only.
    static func expected(_ c: Catalog, _ r: MapRect, scope: Scope, home: String, enabled: Set<Category>, selected: Category?,
                         limit: Int, visited: Set<String> = []) -> [Place] {
        var pool: [Place] = []
        var extra: [Place] = []
        for p in c.places where !p.retired && inside(p, r) && categoryOK(p, enabled: enabled, selected: selected) {
            if visited.contains(p.id) { extra.append(p); continue }
            if !p.umbrella, inScope(p, scope: scope, home: home), best(p) != nil { pool.append(p) }
        }
        return mapOrder(Array(mapOrder(pool).prefix(max(0, limit))) + extra)
    }

    static func around(_ p: Place, _ d: Double = 0.5) -> MapRect {
        MapRect(minLat: p.latitude - d, maxLat: p.latitude + d, minLon: p.longitude - d, maxLon: p.longitude + d)
    }

    static func run(_ c: Catalog, _ r: MapRect, scope: Scope = .global, home: String = "US", enabled: Set<Category>, selected: Category? = nil,
                    limit: Int = 300, visited: Set<String> = []) -> [Place] {
        c.mapPlaces(in: r, scope: scope, homeCountry: home, enabled: enabled, selected: selected, limit: limit, visitedIDs: visited)
    }

    // MARK: Rectangles

    static let world = MapRect(minLat: -90, maxLat: 90, minLon: -180, maxLon: 180)
    static let europe = MapRect(minLat: 35, maxLat: 60, minLon: -10, maxLon: 30)
    static let usa = MapRect(minLat: 24, maxLat: 50, minLon: -125, maxLon: -66)
    static let pacific = MapRect(minLat: -30, maxLat: 30, minLon: 150, maxLon: -150)   // crosses the antimeridian
    static let alps = MapRect(minLat: 45, maxLat: 48, minLon: 5, maxLon: 11)

    struct Case: Sendable, CustomStringConvertible {
        let name: String; let rect: MapRect; let scope: Scope; let home: String; let all: Bool; let selected: Category?; let limit: Int
        var description: String { "\(name) \(scope) \(home) all=\(all) chip=\(selected?.rawValue ?? "-") N=\(limit)" }
    }
    static let cases: [Case] = [
        Case(name: "world", rect: world, scope: .global, home: "US", all: false, selected: nil, limit: 300),
        Case(name: "world", rect: world, scope: .global, home: "US", all: true, selected: nil, limit: 300),
        Case(name: "world", rect: world, scope: .global, home: "US", all: true, selected: .castles, limit: 300),
        Case(name: "world", rect: world, scope: .global, home: "US", all: true, selected: nil, limit: 25),
        Case(name: "europe", rect: europe, scope: .global, home: "US", all: false, selected: nil, limit: 300),
        Case(name: "europe", rect: europe, scope: .global, home: "GB", all: true, selected: nil, limit: 100),
        Case(name: "usa", rect: usa, scope: .home, home: "US", all: false, selected: nil, limit: 300),
        Case(name: "usa", rect: usa, scope: .home, home: "US", all: true, selected: .lighthouses, limit: 40),
        Case(name: "russia", rect: world, scope: .home, home: "RU", all: true, selected: nil, limit: 300),
        Case(name: "pacific", rect: pacific, scope: .global, home: "US", all: true, selected: nil, limit: 300),
        Case(name: "alps", rect: alps, scope: .global, home: "CH", all: true, selected: nil, limit: 50),
        Case(name: "alps", rect: alps, scope: .global, home: "CH", all: true, selected: nil, limit: 5000),
    ]

    static func enabled(_ c: Case) -> Set<Category> { c.all ? Set(Category.allCases) : Enabled.of() }

    // MARK: Tests

    @Test(arguments: cases)
    func theResultIsTheBruteForceTopNOfTheRectangle(_ k: Case) throws {
        let c = try Self.catalog()
        let en = Self.enabled(k)
        let got = Self.run(c, k.rect, scope: k.scope, home: k.home, enabled: en, selected: k.selected, limit: k.limit)
        let want = Self.expected(c, k.rect, scope: k.scope, home: k.home, enabled: en, selected: k.selected, limit: k.limit)
        #expect(got.map(\.id) == want.map(\.id))
    }

    @Test func theWorldRectangleWithTheDefaultLimitReturnsExactlyTheThreeHundredBestPlaces() throws {
        let c = try Self.catalog()
        let en = Enabled.of()
        let got = c.mapPlaces(in: Self.world, scope: .global, homeCountry: "US", enabled: en, selected: nil, visitedIDs: [])
        let want = Self.expected(c, Self.world, scope: .global, home: "US", enabled: en, selected: nil, limit: 300)
        #expect(want.count == 300, "the bundled catalog has far more than 300 rated places")
        #expect(got.map(\.id) == want.map(\.id))
    }

    @Test(arguments: cases)
    func everyPlaceIsInsideTheRectangleRanksNeverRiseAndThereAreNoDuplicates(_ k: Case) throws {
        let c = try Self.catalog()
        let got = Self.run(c, k.rect, scope: k.scope, home: k.home, enabled: Self.enabled(k), selected: k.selected, limit: k.limit)
        #expect(got.count <= k.limit)
        #expect(Set(got.map(\.id)).count == got.count)
        for p in got { #expect(Self.inside(p, k.rect), "\(p.id) is outside \(k.name)") }
        let scores = got.map { Self.best($0) ?? -1 }
        #expect(!scores.contains(-1), "without visits every place is rated")
        #expect(zip(scores, scores.dropFirst()).allSatisfy { $0 >= $1 }, "best score never rises down the list")
    }

    @Test func aSmallerRectangleReachesDeeperDownTheRatingsThanTheWorld() throws {
        let c = try Self.catalog()
        let en = Enabled.of()
        let world = Self.run(c, Self.world, enabled: en)
        let alps = Self.run(c, Self.alps, enabled: en)
        let worldFloor = try #require(world.compactMap(Self.best).min())
        let alpsFloor = try #require(alps.compactMap(Self.best).min())
        #expect(alpsFloor < worldFloor, "zooming in shows lower-rated places")
    }

    @Test func visitedPlacesAreAddedOnTopOfTheLimitAndNeverCountedAgainstIt() throws {
        let c = try Self.catalog()
        let en = Enabled.of()
        let limit = 20
        let top = Self.expected(c, Self.europe, scope: .global, home: "US", enabled: en, selected: nil, limit: limit)
        let pool = c.places.filter { Self.inside($0, Self.europe) && Self.categoryOK($0, enabled: en, selected: nil) && !$0.retired
            && !$0.umbrella && Self.inScope($0, scope: .global, home: "US") }
        let topIDs = Set(top.map(\.id))
        let unrated = Array(pool.filter { Self.best($0) == nil }.sorted { $0.id < $1.id }.prefix(5))
        let low = Array(pool.filter { Self.best($0) != nil && !topIDs.contains($0.id) }.sorted { $0.id < $1.id }.prefix(5))
        let amongBest = Array(top.prefix(3))                               // visited places that ARE among the best
        let outside = try #require(pool.first { !Self.inside($0, Self.europe) } ?? c.places.first {
            !$0.retired && !$0.umbrella && !Self.inside($0, Self.europe) && Self.categoryOK($0, enabled: en, selected: nil) })
        #expect(unrated.count == 5 && low.count == 5 && amongBest.count == 3)
        let visited = Set((unrated + low + amongBest + [outside]).map(\.id))
        let got = Self.run(c, Self.europe, enabled: en, limit: limit, visited: visited)
        let want = Self.expected(c, Self.europe, scope: .global, home: "US", enabled: en, selected: nil, limit: limit, visited: visited)
        #expect(got.map(\.id) == want.map(\.id), "full list: the rank-sorted union of the N best unvisited and the visited places")
        #expect(Set(got.map(\.id)).isSubset(of: Set(want.map(\.id))) && got.count == Set(got.map(\.id)).count)
        #expect(got.count == limit + 13 && !got.contains { $0.id == outside.id })
        #expect(visited.isSubset(of: Set(got.map(\.id)).union([outside.id])), "every visited place inside the rectangle is shown")
    }

    @Test func aVisitedPlaceIgnoresTheScopeInTheRealCatalog() throws {
        let c = try Self.catalog()
        let all = Set(Category.allCases)
        let russian = try #require(c.places.first { !$0.retired && !$0.umbrella && $0.countryCodes.contains("RU") && $0.isShown(in: all) })
        let inGlobal = Self.run(c, Self.around(russian), enabled: all, limit: 0, visited: [russian.id])
        #expect(inGlobal.map(\.id) == [russian.id], "a visited Russian place in Global")
        #expect(!Self.run(c, Self.around(russian), enabled: all, limit: 300).contains { $0.id == russian.id }, "unvisited it stays out of Global")
        let foreign = try #require(c.places.first { !$0.retired && !$0.umbrella && !$0.countryCodes.contains("US") && $0.isShown(in: all) && Self.best($0) != nil })
        let atHome = Self.run(c, Self.around(foreign), scope: .home, home: "US", enabled: all, limit: 300, visited: [foreign.id])
        #expect(atHome.contains { $0.id == foreign.id }, "a visited foreign place at Home US")
        #expect(!Self.run(c, Self.around(foreign), scope: .home, home: "US", enabled: all, limit: 300).contains { $0.id == foreign.id })
        let want = Self.expected(c, Self.around(foreign), scope: .home, home: "US", enabled: all, selected: nil, limit: 300, visited: [foreign.id])
        #expect(atHome.map(\.id) == want.map(\.id))
    }

    @Test func aVisitedUmbrellaIsShownAndAnUnvisitedOneIsNotInTheRealCatalog() throws {
        let c = try Self.catalog()
        let all = Set(Category.allCases)
        let umbrella = try #require(c.places.first { !$0.retired && $0.umbrella && $0.isShown(in: all) })
        let rect = Self.around(umbrella, 0.01)
        #expect(Self.run(c, rect, enabled: all, limit: 0, visited: [umbrella.id]).map(\.id) == [umbrella.id])
        #expect(!Self.run(c, rect, enabled: all).contains { $0.id == umbrella.id })
        let want = Self.expected(c, rect, scope: .global, home: "US", enabled: all, selected: nil, limit: 300, visited: [umbrella.id])
        #expect(Self.run(c, rect, enabled: all, visited: [umbrella.id]).map(\.id) == want.map(\.id))
    }

    @Test func aVisitedAliasOfARealPlaceShowsTheCanonicalPlaceOnce() throws {
        let c = try Self.catalog()
        let all = Set(Category.allCases)
        let usable = c.aliases.sorted { $0.key < $1.key }.compactMap { key, _ -> (String, Place)? in
            guard let t = c.place(id: c.canonicalID(key)), t.id != key, !t.retired, !t.umbrella, t.isShown(in: all) else { return nil }
            return (key, t)
        }
        let (key, target) = try #require(usable.first, "the bundled catalog has aliases of normal places")
        #expect(c.aliases[key] != nil && c.place(id: key)?.id == target.id, "the key resolves to the kept place only as an alias")
        let rect = Self.around(target)
        // Only the alias key is visited: the kept place must appear, once.
        let viaAlias = Self.run(c, rect, enabled: all, limit: 0, visited: [key])
        #expect(viaAlias.map(\.id) == [target.id])
        let both = Self.run(c, rect, enabled: all, limit: 0, visited: [key, target.id])
        #expect(both.map(\.id) == [target.id])
    }

    @Test func aVisitedPlaceInADisabledCategoryIsNotAdded() throws {
        let c = try Self.catalog()
        let en = Enabled.of(hidden: [.nationalParks])
        let national = try #require(c.places.first { !$0.retired && !$0.umbrella && $0.kind == .national && $0.kindCategory == .nationalParks
            && $0.interests.isEmpty && !$0.countryCodes.contains("RU") && !$0.countryOnly })
        let got = Self.run(c, Self.around(national, 1), enabled: en, visited: [national.id])
        #expect(!got.contains { $0.id == national.id })
    }

    @Test func retiredPlacesAreNeverReturnedEvenWhenVisited() throws {
        let c = try Self.catalog()
        let retired = c.places.filter(\.retired).prefix(50)
        try #require(!retired.isEmpty)
        let got = Self.run(c, Self.world, enabled: Set(Category.allCases), limit: 5000, visited: Set(retired.map(\.id)))
        #expect(!got.contains { $0.retired })
    }

    @Test func repeatedCallsAgree() throws {
        let c = try Self.catalog()
        let en = Enabled.of()
        let rects = [Self.alps, Self.europe, Self.pacific, MapRect(minLat: 40, maxLat: 41, minLon: -75, maxLon: -73)]
        let firsts = rects.map { Self.run(c, $0, enabled: en).map(\.id) }
        for _ in 0..<3 { for (r, first) in zip(rects, firsts) { #expect(Self.run(c, r, enabled: en).map(\.id) == first) } }
    }

    @Test func aWarmSmallRectangleCallIsMuchCheaperThanOneScanOfTheCatalog() throws {
        let c = try Self.catalog()
        let en = Enabled.of()
        let clock = ContinuousClock()
        let rects = [MapRect(minLat: 40, maxLat: 41, minLon: -75, maxLon: -73), MapRect(minLat: -34, maxLat: -33, minLon: 150, maxLon: 152),
                     MapRect(minLat: 35, maxLat: 36, minLon: 139, maxLon: 140), MapRect(minLat: 47, maxLat: 48, minLon: 8, maxLon: 9)]
        for r in rects { _ = Self.run(c, r, enabled: en) }   // builds the index, not measured
        var scanTotal = Duration.zero
        var warmTotal = Duration.zero
        for r in rects {
            var s = Duration.seconds(1000)
            var w = Duration.seconds(1000)
            for _ in 0..<7 { s = min(s, clock.measure { var n = 0; for p in c.places where Self.inside(p, r) && Self.best(p) != nil { n += 1 }; withExtendedLifetime(n) {} }) }
            for _ in 0..<20 { w = min(w, clock.measure { withExtendedLifetime(Self.run(c, r, enabled: en)) {} }) }
            scanTotal += s; warmTotal += w
        }
        // Loose relative bound (no absolute time): the best warm calls are at least 3x cheaper than the best full passes.
        #expect(warmTotal * 3 < scanTotal, "warm \(warmTotal) vs full scan \(scanTotal)")
    }
}
