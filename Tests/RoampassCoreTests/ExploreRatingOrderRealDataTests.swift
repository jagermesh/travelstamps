import Testing
import Foundation
@testable import RoampassCore

// Real-data twin of ExploreRatingOrderTests (see its header for the rule and the API: no new symbols, existing entry points change).
// The expected lists are computed here by an independent re-implementation of the rule over `Catalog.places` (the raw rows of
// the bundled database `Roampass/Resources/roampass.sqlite`, which carries the test ratings), never by calling the production
// list functions. The database is opened read-only through `Catalog(databaseAt:)`.
struct ExploreRatingOrderRealDataTests {
    private static let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Roampass/Resources/roampass.sqlite")
    private static let result = Result { try Catalog(databaseAt: url) }
    static func catalog() throws -> Catalog { try result.get() }

    // MARK: Independent oracle

    private static func fold(_ s: String) -> String { s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil) }

    /// The rating of `p` for (country, group) read straight from the four axes.
    private static func score(_ p: Place, country: String?, group: Category?) -> Double? {
        guard let r = p.rps else { return nil }
        switch (country, group) {
        case (nil, nil): return r.global
        case let (c?, nil): return r.country[c]
        case let (nil, g?): return r.interest[g]
        case let (c?, g?): return r.countryInterest[c]?[g]
        }
    }

    /// Score descending, unscored last, then folded name, then id.
    private static func sorted(_ ps: [Place], country: String?, group: Category?) -> [Place] {
        let keyed = ps.map { (p: $0, s: score($0, country: country, group: group), n: fold($0.name)) }
        return keyed.sorted { a, b in
            if let x = a.s, let y = b.s, x != y { return x > y }
            if (a.s == nil) != (b.s == nil) { return a.s != nil }
            if a.n != b.n { return a.n < b.n }
            return a.p.id < b.p.id
        }.map(\.p)
    }

    /// Non-retired, non-umbrella places of the scope under the country-only rule (Russia is shown only at home).
    private static func inScope(_ c: Catalog, _ scope: Scope, _ home: String) -> [Place] {
        c.places.filter { p in
            guard !p.retired, !p.umbrella else { return false }
            switch scope {
            case .global: return !(p.countryOnly || p.countryCodes.contains("RU"))
            case .home: return p.countryCodes.contains(home)
            }
        }
    }

    private static func hasBase(_ p: Place) -> Bool { !(p.kind == .landmark && ["city", "capital", "airport"].contains(p.subtype)) }

    /// The "More places" rule: an enabled interest, or a base group that is not hidden (only national parks are ever hidden here).
    private static func listed(_ p: Place, interests: Set<Category>, hiddenNational: Bool) -> Bool {
        if p.interests.contains(where: interests.contains) { return true }
        return hasBase(p) && !(hiddenNational && p.kind == .national)
    }

    private static func expectedRest(_ c: Catalog, _ scope: Scope, _ home: String, interests: Set<Category>, hiddenNational: Bool = false) -> [Place] {
        sorted(inScope(c, scope, home).filter { listed($0, interests: interests, hiddenNational: hiddenNational) },
               country: scope == .home ? home : nil, group: nil)
    }

    private static func restIDs(_ c: Catalog, _ scope: Scope, _ home: String, interests: Set<Category>, hidden: Set<Category> = [],
                                excluding: Set<String> = [], offset: Int = 0, limit: Int = 1_000_000) -> [String] {
        c.restOfPlaces(in: scope, homeCountry: home, kind: nil, enabled: Enabled.of(interests, hidden: hidden), excluding: excluding,
                       offset: offset, limit: limit).map(\.id)
    }

    struct Case: Sendable, CustomStringConvertible {
        let scope: Scope; let home: String; let interests: Set<Category>
        var description: String { "\(scope) \(home) interests=\(interests.map(\.rawValue).sorted())" }
    }
    static let cases: [Case] = [
        Case(scope: .global, home: "US", interests: []),
        Case(scope: .global, home: "US", interests: [.cities, .castles, .airports]),
        Case(scope: .home, home: "US", interests: []),
        Case(scope: .home, home: "GB", interests: [.cities]),
        Case(scope: .home, home: "RU", interests: []),
        Case(scope: .home, home: "FR", interests: [.castles, .unesco]),
    ]

    // MARK: More places

    @Test(arguments: ExploreRatingOrderRealDataTests.cases)
    func moreOfPlacesIsTheScopeOrderedByTheContextualRating(_ k: Case) throws {
        let c = try Self.catalog()
        let expected = Self.expectedRest(c, k.scope, k.home, interests: k.interests)
        let actual = Self.restIDs(c, k.scope, k.home, interests: k.interests)
        #expect(actual == expected.map(\.id), "\(k)")
        // Non-vacuity: scored and unscored places both occur, and the list is wider than the featured places.
        let country = k.scope == .home ? k.home : nil
        let scored = expected.filter { Self.score($0, country: country, group: nil) != nil }.count
        #expect(scored > 0 && scored < expected.count, "\(k): scored \(scored) of \(expected.count)")
        let featured = c.places(in: k.scope, homeCountry: k.home, kind: nil, query: "", featuredOnly: true, enabled: Enabled.of(k.interests)).count
        #expect(expected.count > featured, "\(k): \(expected.count) listed, \(featured) featured")
    }

    /// True when some non-featured scored place stands ahead of a featured scored place with a strictly lower score.
    private static func nonFeaturedOutranksAFeaturedOne(_ list: [Place], country: String?, group: Category?) -> Bool {
        let scored = list.compactMap { p in score(p, country: country, group: group).map { (p, $0) } }
        guard let firstNonFeatured = scored.firstIndex(where: { !$0.0.isFeatured }) else { return false }
        guard let lowestFeatured = scored.last(where: { $0.0.isFeatured })?.1 else { return false }
        return scored[firstNonFeatured].1 > lowestFeatured
    }

    @Test func aNonFeaturedPlaceWithAHigherScorePrecedesAFeaturedOneWithALowerScore() throws {
        let c = try Self.catalog()
        for (scope, home) in [(Scope.global, "US"), (.home, "US")] {
            let list = c.restOfPlaces(in: scope, homeCountry: home, kind: nil, enabled: Enabled.of([], hidden: []), excluding: [], offset: 0, limit: 1_000_000)
            let country = scope == .home ? home : nil
            #expect(Self.nonFeaturedOutranksAFeaturedOne(list, country: country, group: nil), "\(scope)")
            // The strict statement over the whole list: scored places are in score order (never a lower score before a higher one).
            let scores = list.compactMap { Self.score($0, country: country, group: nil) }
            #expect(scores.count > 1_000 && zip(scores, scores.dropFirst()).allSatisfy { $0 >= $1 }, "\(scope): scores must not increase down the list")
            let firstUnscored = list.firstIndex { Self.score($0, country: country, group: nil) == nil } ?? list.count
            #expect(list[firstUnscored...].allSatisfy { Self.score($0, country: country, group: nil) == nil }, "\(scope): unscored places come last")
        }
    }

    @Test func aMultiCountryPlaceIsRankedByTheActiveCountryOfTheRealCatalog() throws {
        let c = try Self.catalog()
        // A place of two countries with different scores in them: its position follows the active country's score.
        let multi = c.places.first { p in
            guard !p.retired, !p.umbrella, p.countryCodes.count == 2, let r = p.rps else { return false }
            let a = r.country[p.countryCodes[0]], b = r.country[p.countryCodes[1]]
            return a != nil && b != nil && a != b
        }
        let m = try #require(multi, "the data has a two-country place with two different country scores")
        for code in m.countryCodes where code != "RU" {
            let list = Self.expectedRest(c, .home, code, interests: [])
            let i = try #require(list.firstIndex { $0.id == m.id }, "\(m.id) listed for \(code)")
            let actual = Self.restIDs(c, .home, code, interests: [])
            #expect(actual.firstIndex(of: m.id) == i, "\(m.id) at \(code)")
        }
    }

    @Test func excludingAndPagingOfTheRealListFollowTheSameOrder() throws {
        let c = try Self.catalog()
        let full = Self.expectedRest(c, .global, "US", interests: []).map(\.id)
        var pages: [String] = [], offset = 0
        let excluded = Set(full.prefix(40)).union(full.suffix(5))
        while pages.count < 500 {
            let page = Self.restIDs(c, .global, "US", interests: [], excluding: excluded, offset: offset, limit: 40)
            if page.isEmpty { break }
            pages += page; offset += page.count
        }
        let expected = full.filter { !excluded.contains($0) }
        #expect(pages == Array(expected.prefix(pages.count)) && pages.count >= 500)
    }

    @Test func aHiddenBaseGroupRemovesItsPlacesFromTheRealList() throws {
        let c = try Self.catalog()
        let expected = Self.expectedRest(c, .global, "US", interests: [], hiddenNational: true).map(\.id)
        let actual = Self.restIDs(c, .global, "US", interests: [], hidden: [.nationalParks])
        #expect(actual == expected)
        #expect(actual.count < Self.expectedRest(c, .global, "US", interests: []).count, "national parks were really removed")
    }

    // MARK: Group chips

    private static let chipGroups: [Category] = [.nationalParks, .landmarks, .stateAndRegionalParks, .castles, .unesco, .waterfalls]

    private static func expectedChip(_ c: Catalog, _ scope: Scope, _ home: String, _ g: Category) -> [Place] {
        let members = inScope(c, scope, home).filter { p in
            if !Category.kindDerived.contains(g) { return p.interests.contains(g) }
            return hasBase(p) && p.kindCategory == g
        }
        return sorted(members, country: scope == .home ? home : nil, group: g)
    }

    @Test(arguments: [("US", Scope.home), ("US", .global), ("GB", .home), ("RU", .home)])
    func everyChipListIsItsMembersOrderedByTheGroupRating(_ home: String, _ scope: Scope) throws {
        let c = try Self.catalog()
        var sawMixed = false
        for g in Self.chipGroups {
            let expected = Self.expectedChip(c, scope, home, g)
            let actual = c.categoryPlaces(in: scope, homeCountry: home, group: g, enabled: Enabled.of(Set(CategorySets.stored))).map(\.id)
            #expect(actual == expected.map(\.id), "\(scope) \(home) \(g)")
            let country = scope == .home ? home : nil
            let scored = expected.filter { Self.score($0, country: country, group: g) != nil }.count
            if scored > 0 && scored < expected.count { sawMixed = true }
        }
        #expect(sawMixed || scope == .home && home == "RU", "\(scope) \(home): scored and unscored places both occur in some chip list")
    }

    @Test func aChipListIsWiderThanItsFeaturedPlacesAndNotFeaturedFirst() throws {
        let c = try Self.catalog()
        let all = c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of([]))
        let featured = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: true, enabled: Enabled.of()).count
        #expect(all.count > featured)
        #expect(all.map(\.id) == Self.expectedChip(c, .global, "US", .landmarks).map(\.id))
        #expect(Self.nonFeaturedOutranksAFeaturedOne(all, country: nil, group: .landmarks))
    }

    @Test func aChipWithNoRatingForAPlaceDoesNotRankItByTheWorldwideScore() throws {
        let c = try Self.catalog()
        // A Home + chip list: places with a worldwide score but no country+group score sit with the unscored ones.
        let list = c.categoryPlaces(in: .home, homeCountry: "US", group: .landmarks, enabled: Enabled.of([])).map(\.id)
        let expected = Self.expectedChip(c, .home, "US", .landmarks)
        let hit = expected.contains { $0.rps?.global != nil && Self.score($0, country: "US", group: .landmarks) == nil }
        #expect(hit, "the data has a place with a worldwide score and no US+landmarks score")
        #expect(list == expected.map(\.id))
    }

    // MARK: Search

    /// Tier of a folded name for a folded needle: 1 prefix, 2 prefix of a later word, 3 inside a word, 0 no name match.
    private static func nameTier(_ name: String, _ q: String) -> Int {
        let n = fold(name)
        if n.hasPrefix(q) { return 1 }
        var best = 0
        var i = n.startIndex
        while let r = n.range(of: q, range: i..<n.endIndex) {
            if r.lowerBound > n.startIndex, !n[n.index(before: r.lowerBound)].isLetter && !n[n.index(before: r.lowerBound)].isNumber { return 2 }
            best = 3
            i = n.index(after: r.lowerBound)
        }
        return best
    }

    @Test(arguments: [("lon", Scope.global), ("park", .global), ("lon", .home), ("mount", .home)])
    func searchResultsKeepTheNameTierFirstThenTheRatingInsideATier(_ q: String, _ scope: Scope) throws {
        let c = try Self.catalog()
        let home = "GB"
        let actual = c.places(in: scope, homeCountry: home, kind: nil, query: q, featuredOnly: false, enabled: Enabled.of()).map(\.id)
        // Only the name-matched places are compared (region and film matches are a lower tier whose membership is not re-implemented here).
        let byID = Dictionary(uniqueKeysWithValues: c.places.map { ($0.id, $0) })
        let named = actual.compactMap { byID[$0] }.filter { Self.nameTier($0.name, q) > 0 }
        let country = scope == .home ? home : nil
        var expected: [Place] = []
        for tier in 1...3 { expected += Self.sorted(named.filter { Self.nameTier($0.name, q) == tier }, country: country, group: nil) }
        #expect(named.map(\.id) == expected.map(\.id), "\(q) \(scope)")
        // Every in-scope name match is found, nothing is dropped for being not featured.
        let inScope = Self.inScope(c, scope, home).filter { Self.nameTier($0.name, q) > 0 }
        #expect(Set(named.map(\.id)) == Set(inScope.map(\.id)))
        #expect(inScope.contains { !$0.isFeatured } && named.contains { Self.score($0, country: country, group: nil) != nil })
    }

    @Test func searchWithAGroupChipUsesTheGroupRatingInRealData() throws {
        let c = try Self.catalog()
        let actual = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "tower", featuredOnly: false, enabled: Enabled.of()).map(\.id)
        let members = Self.expectedChip(c, .global, "US", .landmarks)
        let hits = members.filter { Self.nameTier($0.name, "tower") > 0 }
        var expected: [Place] = []
        for tier in 1...3 { expected += Self.sorted(hits.filter { Self.nameTier($0.name, "tower") == tier }, country: nil, group: .landmarks) }
        let byID = Dictionary(uniqueKeysWithValues: c.places.map { ($0.id, $0) })
        #expect(actual.compactMap { byID[$0] }.filter { Self.nameTier($0.name, "tower") > 0 }.map(\.id) == expected.map(\.id))
        #expect(expected.count > 10)
    }

    // MARK: Unchanged

    @Test func theFeaturedCountsAndTheFeaturedOnlyListAreUnchangedInRealData() throws {
        let c = try Self.catalog()
        let featured = c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of())
        let expected = Set(Self.inScope(c, .global, "US").filter { $0.isFeatured && Self.hasBase($0) }.map(\.id))
        #expect(Set(featured.map(\.id)) == expected && featured.count == expected.count && expected.count > 1000)
        let byKind = PlaceKind.allCases.reduce(0) { $0 + c.featuredCount(in: .global, homeCountry: "US", kind: $1, enabled: Enabled.of()) }
        #expect(byKind == expected.count)
        let more = Self.expectedRest(c, .global, "US", interests: []).count
        #expect(more > expected.count, "the Explore list is wider than the featured set the progress counts use")
    }
}
