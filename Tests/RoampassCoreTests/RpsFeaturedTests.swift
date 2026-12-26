import Testing
import Foundation
@testable import RoampassCore

// Owner decisions 2026-12-23 (support/BACKLOG.md): the legacy `feat` flag is deleted; `Place.isFeatured` means exactly the new
// per-place flag `rps_featured` (best RPS over the four contexts >= rps_progress_threshold = 7, computed when the app database is
// built); `ai_featured` / `ai_rating` / `ai_confidence` stay readable but nothing may use them (status, order, popular, progress,
// counts); `Catalog.popular` orders by the WORLDWIDE RPS descending (stored 0 is a score, unscored last, ties by folded name, id).
//
// API these tests assume: `Place.oldFeatured` is gone (no test here names it); `Place.isFeatured` and the memberwise init
// parameter `isFeatured:` (default true) stay; JSON key `rps_featured` (Bool) is read when present, absent = featured; JSON `feat`
// is ignored on decode and never written on encode. Whether encode writes `rps_featured` is NOT asserted, only the round trip.
struct RpsFeaturedPlaceTests {
    private static func json(_ extra: String = "") -> Data {
        Data(("{\"id\":\"p\",\"name\":\"P\",\"countryCodes\":[\"US\"],\"kind\":\"national\",\"subtype\":\"x\","
              + "\"biome\":\"forest\",\"latitude\":10,\"longitude\":20,\"pop\":5\(extra)}").utf8)
    }
    private static func decode(_ extra: String = "") throws -> Place { try JSONDecoder().decode(Place.self, from: json(extra)) }

    @Test func jsonWithoutTheKeyCountsAsFeatured() throws {
        #expect(try Self.decode().isFeatured)
    }

    @Test func legacyFeatKeyIsIgnoredOnDecode() throws {
        #expect(try Self.decode(",\"feat\":false").isFeatured)
        #expect(try Self.decode(",\"feat\":true").isFeatured)
    }

    @Test func aiFeaturedFalseDoesNotMakeAPlaceNotFeatured() throws {
        let p = try Self.decode(",\"ai_featured\":false,\"ai_rating\":1.5")
        #expect(p.isFeatured)
        #expect(p.aiFeatured == false && p.aiRating == 1.5, "the AI fields stay readable")
    }

    @Test func aiFeaturedTrueDoesNotMakeANotFeaturedPlaceFeatured() throws {
        #expect(try !Self.decode(",\"rps_featured\":false,\"ai_featured\":true,\"ai_rating\":9.9").isFeatured)
    }

    @Test func rpsFeaturedKeyDecodesBothWays() throws {
        #expect(try Self.decode(",\"rps_featured\":true").isFeatured)
        #expect(try !Self.decode(",\"rps_featured\":false").isFeatured)
    }

    @Test func memberwiseInitDefaultsToFeaturedAndIgnoresAIFields() {
        func make(_ f: Bool?, ai: Bool?, rating: Double?) -> Place {
            if let f {
                return Place(id: "a", name: "A", countryCodes: ["US"], kind: .national, subtype: "x", biome: .forest, latitude: 1, longitude: 2,
                             isFeatured: f, aiFeatured: ai, aiRating: rating)
            }
            return Place(id: "a", name: "A", countryCodes: ["US"], kind: .national, subtype: "x", biome: .forest, latitude: 1, longitude: 2,
                         aiFeatured: ai, aiRating: rating)
        }
        #expect(make(nil, ai: nil, rating: nil).isFeatured)
        #expect(make(nil, ai: false, rating: 0.5).isFeatured)
        #expect(make(false, ai: true, rating: 9.9).isFeatured == false)
        #expect(make(true, ai: false, rating: 0.5).isFeatured)
    }

    @Test func encodeNeverWritesTheLegacyFeatKey() throws {
        for featured in [true, false] {
            let p = Place(id: "a", name: "A", countryCodes: ["US"], kind: .national, subtype: "x", biome: .forest, latitude: 1, longitude: 2,
                          isFeatured: featured)
            let obj = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(p)) as? [String: Any])
            #expect(obj["feat"] == nil, "isFeatured=\(featured)")
        }
    }

    @Test func notFeaturedSurvivesAnEncodeDecodeRoundTrip() throws {
        for featured in [true, false] {
            let p = Place(id: "a", name: "A", countryCodes: ["US"], kind: .national, subtype: "x", biome: .forest, latitude: 1, longitude: 2,
                          isFeatured: featured)
            let back = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(p))
            #expect(back.isFeatured == featured)
        }
    }
}

// MARK: - Nothing reads the AI fields any more

struct RpsFeaturedAIIndependenceTests {
    private static func place(_ id: String, name: String, pop: Int = 10, featured: Bool = true, global: Double? = nil,
                              aiFeatured: Bool?, aiRating: Double?, aiConfidence: Double? = nil, kind: PlaceKind = .national,
                              codes: [String] = ["US"]) -> Place {
        Place(id: id, name: name, countryCodes: codes, kind: kind, subtype: "x", biome: .forest, latitude: 10, longitude: 20,
              popularity: pop, isFeatured: featured, aiFeatured: aiFeatured, aiRating: aiRating, aiConfidence: aiConfidence,
              rps: global.map { PlaceRatings(global: $0) })
    }
    private static func catalog(_ places: [Place]) -> Catalog { Catalog(places: places, countries: []) }

    private static func visit(_ id: String) -> Visit {
        Visit(id: UUID(), placeID: id, visitedAt: nil, note: "", inscription: "", stampSeed: 0,
              createdAt: Date(timeIntervalSince1970: 1), updatedAt: Date(timeIntervalSince1970: 1))
    }

    /// The same six places twice; only `ai_featured`, `ai_rating`, `ai_confidence` differ (flipped / reversed).
    private static func twins() -> (Catalog, Catalog) {
        let specs: [(String, String, Int, Bool, Double?)] = [
            ("a", "Alpha", 90, true, 9.0), ("b", "Bravo", 80, true, 8.0), ("c", "Charlie", 70, true, 6.0),
            ("d", "Delta", 60, true, 5.0), ("e", "Echo", 50, false, 4.0), ("f", "Foxtrot", 40, false, nil),
        ]
        let one = specs.enumerated().map { i, s in
            place(s.0, name: s.1, pop: s.2, featured: s.3, global: s.4, aiFeatured: s.3, aiRating: Double(10 - i), aiConfidence: 0.9)
        }
        let two = specs.enumerated().map { i, s in
            place(s.0, name: s.1, pop: s.2, featured: s.3, global: s.4, aiFeatured: !s.3, aiRating: Double(i), aiConfidence: 0.1)
        }
        return (catalog(one), catalog(two))
    }

    @Test func featuredStatusIsTheSameWhateverTheAIFieldsSay() {
        let (a, b) = Self.twins()
        #expect(a.places.map(\.isFeatured) == b.places.map(\.isFeatured))
        #expect(a.places.map(\.isFeatured) == [true, true, true, true, false, false])
    }

    @Test func popularOrderAndContentIgnoreTheAIFields() {
        let (a, b) = Self.twins()
        for scope in Scope.allCases {
            let x = a.popular(in: scope, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of()).map(\.id)
            let y = b.popular(in: scope, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of()).map(\.id)
            #expect(x == y, "\(scope)")
            #expect(x == ["a", "b", "c", "d"], "\(scope): worldwide RPS order, not-featured places never suggested")
        }
    }

    @Test func progressAndCountsIgnoreTheAIFields() {
        let (a, b) = Self.twins()
        let visits = [Self.visit("a"), Self.visit("e")]
        let sa = Progress.summary(catalog: a, visits: visits, scope: .global, homeCountry: "US", enabled: Enabled.of())
        let sb = Progress.summary(catalog: b, visits: visits, scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(sa == sb)
        #expect(sa.total == 5 && sa.visited == 2 && sa.extraVisited == 0, "a, b, c, d featured plus the visited non-featured e")
        let fa = a.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of()).map(\.id)
        let fb = b.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of()).map(\.id)
        #expect(fa == fb)
        #expect(Set(fa) == ["a", "b", "c", "d"])
    }

    @Test func progressDenominatorIsTheNotRetiredFeaturedPlacesPlusTheVisitedOnes() {
        // ai_featured says the opposite of isFeatured everywhere: only isFeatured may count.
        let places = [
            Self.place("a", name: "A", featured: true, aiFeatured: false, aiRating: 1),
            Self.place("b", name: "B", featured: false, aiFeatured: true, aiRating: 10),
            Self.place("c", name: "C", featured: true, aiFeatured: true, aiRating: 10),
        ]
        let none = Progress.summary(catalog: Self.catalog(places), visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(none.total == 2 && none.visited == 0, "only the featured a and c")
        let s = Progress.summary(catalog: Self.catalog(places), visits: [Self.visit("b")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.total == 3 && s.visited == 1 && s.extraVisited == 0, "the visited non-featured b joins both sides")
    }
}

// MARK: - Catalog.popular orders by the worldwide RPS

struct RpsFeaturedPopularTests {
    private static func place(_ id: String, name: String, global: Double?, aiRating: Double? = nil, pop: Int = 0,
                              kind: PlaceKind = .national, codes: [String] = ["US"], featured: Bool = true,
                              country: [String: Double] = [:]) -> Place {
        let ratings = (global == nil && country.isEmpty) ? nil : PlaceRatings(global: global, country: country)
        return Place(id: id, name: name, countryCodes: codes, kind: kind, subtype: "x", biome: .forest, latitude: 1, longitude: 2,
                     popularity: pop, isFeatured: featured, aiRating: aiRating, rps: ratings)
    }
    private static func ids(_ c: Catalog, scope: Scope = .global, home: String = "US", kind: PlaceKind? = nil, limit: Int = 100,
                            excluding: Set<String> = []) -> [String] {
        c.popular(in: scope, homeCountry: home, kind: kind, limit: limit, excluding: excluding, enabled: Enabled.of()).map(\.id)
    }
    private static func catalog(_ ps: [Place]) -> Catalog { Catalog(places: ps, countries: []) }

    @Test func ordersByWorldwideScoreDescendingNotByAIRatingNorPopularity() {
        let c = Self.catalog([
            Self.place("low", name: "Low", global: 5.5, aiRating: 10, pop: 100),
            Self.place("high", name: "High", global: 9.1, aiRating: 1, pop: 1),
            Self.place("mid", name: "Mid", global: 7.0, aiRating: 5, pop: 50),
        ])
        #expect(Self.ids(c) == ["high", "mid", "low"])
    }

    @Test func storedZeroIsAScoreAndUnscoredPlacesComeLast() {
        let c = Self.catalog([
            Self.place("none", name: "Aaa", global: nil, aiRating: 10, pop: 999),
            Self.place("zero", name: "Zzz", global: 0.0),
            Self.place("one", name: "Mmm", global: 1.0),
        ])
        #expect(Self.ids(c) == ["one", "zero", "none"])
    }

    @Test func onlyTheWorldwideAxisCountsEvenAtHome() {
        let c = Self.catalog([
            Self.place("a", name: "A", global: 6, country: ["US": 9.9]),
            Self.place("b", name: "B", global: 8, country: ["US": 1.0]),
        ])
        #expect(Self.ids(c, scope: .home) == ["b", "a"])
    }

    @Test func tiesGoByFoldedNameThenID() {
        let c = Self.catalog([
            Self.place("3", name: "beta", global: 8), Self.place("2", name: "Alpha", global: 8),
            Self.place("1", name: "alpha", global: 8), Self.place("4", name: "Émile", global: 8),
            Self.place("5", name: "Zed", global: 8.5),
        ])
        // folded: alpha(1), alpha(2) (id order), beta, emile
        #expect(Self.ids(c) == ["5", "1", "2", "3", "4"])
    }

    @Test func unscoredTiesAlsoGoByFoldedNameThenID() {
        let c = Self.catalog([
            Self.place("9", name: "Bb", global: nil), Self.place("8", name: "aa", global: nil), Self.place("7", name: "Aa", global: nil),
        ])
        #expect(Self.ids(c) == ["7", "8", "9"])
    }

    @Test func limitExcludingKindAndScopeKeepTheirMeaning() {
        let c = Self.catalog([
            Self.place("n1", name: "N1", global: 9), Self.place("n2", name: "N2", global: 8),
            Self.place("l1", name: "L1", global: 7.5, kind: .landmark), Self.place("n3", name: "N3", global: 6),
            Self.place("ch", name: "Ch", global: 9.5, codes: ["CH"]),
            Self.place("hid", name: "Hid", global: 9.9, featured: false),
        ])
        #expect(Self.ids(c) == ["ch", "n1", "n2", "l1", "n3"], "not featured places are never suggested")
        #expect(Self.ids(c, limit: 2) == ["ch", "n1"])
        #expect(Self.ids(c, limit: 0).isEmpty)
        #expect(Self.ids(c, excluding: ["n1", "ch"]) == ["n2", "l1", "n3"])
        #expect(Self.ids(c, kind: .national) == ["ch", "n1", "n2", "n3"])
        #expect(Self.ids(c, scope: .home, home: "US") == ["n1", "n2", "l1", "n3"])
    }

    @Test func retiredPlacesAreNotSuggested() {
        let retired = Place(id: "r", name: "R", countryCodes: ["US"], kind: .national, subtype: "x", biome: .forest, latitude: 1, longitude: 2,
                            retired: true, rps: PlaceRatings(global: 10))
        let c = Self.catalog([retired, Self.place("ok", name: "Ok", global: 1)])
        #expect(Self.ids(c) == ["ok"])
    }
}
