import Testing
import Foundation
@testable import RoampassCore

/// Owner decision 2026-12-22: fame must NOT depend on the number of translations (the catalog `pop` field is a Wikipedia sitelink
/// count). Owner decision 2026-12-23: the default suggestions list (`Catalog.popular`, `CatalogLookup.popular`) is ordered by the
/// WORLDWIDE Roampass rating (RPS) from highest to lowest, no longer by `ai_rating` (which nothing uses any more). Ties break by the
/// folded name, then id. Places without a worldwide score go after all scored ones (a stored 0 is a score), by folded name, then id:
/// popularity no longer ranks. Everything else is unchanged: featured (`rps_featured`) places with a base group only, no cities /
/// capitals / airports, RU hidden in Global, scope through the one scope function, umbrellas hidden, retired places excluded.
struct SuggestionsOrderByRatingTests {
    /// One place. `rating` is the worldwide RPS (nil = no score); `aiRating` is set to the opposite of the order on purpose.
    private static func place(_ id: String, _ name: String, rating: Double?, pop: Int, codes: [String] = ["US"],
                              kind: PlaceKind = .national, subtype: String = "x", featured: Bool = true,
                              retired: Bool = false, umbrella: Bool = false) -> Place {
        Place(id: id, name: name, countryCodes: codes, kind: kind, subtype: subtype, biome: .forest, latitude: 10, longitude: 20,
              retired: retired, popularity: pop, isFeatured: featured, aiFeatured: !featured, aiRating: 10 - (rating ?? 0),
              umbrella: umbrella, rps: rating.map { PlaceRatings(global: $0) })
    }
    private static func catalog(_ ps: [Place]) -> Catalog { Catalog(places: ps, countries: []) }

    private func ids(_ c: Catalog, scope: Scope = .global, home: String = "US", kind: PlaceKind? = nil, limit: Int = 100,
                     excluding: Set<String> = []) -> [String] {
        c.popular(in: scope, homeCountry: home, kind: kind, limit: limit, excluding: excluding, enabled: Enabled.of()).map(\.id)
    }

    // MARK: Order

    /// The sitelink count and the rating disagree: the rating decides.
    @Test func theListFollowsTheRatingNotThePopularity() throws {
        let c = try Self.catalog([
            Self.place("wd:low", "Low Rated Famous Wiki", rating: 5.0, pop: 1_000),
            Self.place("wd:top", "Top Rated Few Translations", rating: 9.5, pop: 10),
            Self.place("wd:mid", "Mid Rated", rating: 7.2, pop: 500),
        ])
        #expect(ids(c) == ["wd:top", "wd:mid", "wd:low"])
    }

    @Test func aLimitKeepsTheHighestRatedPlaces() throws {
        let c = try Self.catalog([
            Self.place("wd:a", "Alpha", rating: 6.0, pop: 900),
            Self.place("wd:b", "Beta", rating: 9.0, pop: 1),
            Self.place("wd:c", "Gamma", rating: 8.0, pop: 2),
        ])
        #expect(ids(c, limit: 2) == ["wd:b", "wd:c"])
        #expect(ids(c, excluding: ["wd:b"]) == ["wd:c", "wd:a"], "excluding keeps the rating order")
    }

    /// Equal ratings: folded name (case and diacritics ignored), then id. Popularity must not break the tie.
    @Test func equalRatingsBreakByFoldedNameThenID() throws {
        // Ids deliberately disagree with the name order, so "ties by id only" fails; popularity favours Beta, so "popularity first" fails.
        let c = try Self.catalog([
            Self.place("wd:a", "Beta", rating: 8.0, pop: 9_000),
            Self.place("wd:m", "Alpha", rating: 8.0, pop: 2),
            Self.place("wd:k", "Álpha", rating: 8.0, pop: 1),
        ])
        #expect(ids(c) == ["wd:k", "wd:m", "wd:a"], "Álpha and Alpha fold equal and split by id; Beta (earliest id) is last by name")
    }

    /// Unrated places follow every rated one: folded name, then id. Popularity does not rank any more.
    @Test func unratedPlacesComeLastByFoldedNameThenID() throws {
        // The most popular unrated place has the alphabetically LAST name, so a popularity order would differ.
        let c = try Self.catalog([
            Self.place("wd:n1", "Zulu", rating: nil, pop: 900),
            Self.place("wd:n3", "Tie Beta", rating: nil, pop: 100),
            Self.place("wd:n2", "Yankee", rating: nil, pop: 800),
            Self.place("wd:n4", "Tie Alpha", rating: nil, pop: 100),
            Self.place("wd:r", "Rated But Obscure", rating: 0.5, pop: 1),
        ])
        #expect(ids(c) == ["wd:r", "wd:n4", "wd:n3", "wd:n2", "wd:n1"])
    }

    /// A stored rating of 0.0 is a rating: after every positive one, but before every unrated place (even a famous, alphabetically earlier one).
    @Test func aStoredZeroRatingRanksAfterPositiveAndBeforeUnrated() throws {
        let c = try Self.catalog([
            Self.place("wd:unrated", "Aaa Unrated Famous", rating: nil, pop: 9_000),
            Self.place("wd:zero", "Zzz Zero Rated", rating: 0.0, pop: 1),
            Self.place("wd:pos", "Mmm Positive", rating: 0.1, pop: 1),
        ])
        #expect(ids(c) == ["wd:pos", "wd:zero", "wd:unrated"])
    }

    // MARK: Unchanged rules

    @Test func aFeaturedPlaceWithoutABaseGroupStaysOutWhateverItsRating() throws {
        let c = try Self.catalog([
            Self.place("wd:city", "Great City", rating: 9.9, pop: 5_000, kind: .landmark, subtype: "city"),
            Self.place("wd:airport", "Great Airport", rating: 9.8, pop: 5_000, kind: .landmark, subtype: "airport"),
            Self.place("wd:park", "Plain Park", rating: 4.0, pop: 1),
        ])
        #expect(ids(c) == ["wd:park"])
    }

    @Test func notFeaturedRetiredAndUmbrellaPlacesStayOut() throws {
        let c = try Self.catalog([
            Self.place("wd:nf", "Not Featured", rating: 9.9, pop: 1, featured: false),
            Self.place("wd:ret", "Retired", rating: 9.8, pop: 1, retired: true),
            Self.place("wd:umb", "Umbrella", rating: 9.7, pop: 1, umbrella: true),
            Self.place("wd:ok", "Fine", rating: 3.0, pop: 1),
        ])
        #expect(ids(c) == ["wd:ok"])
    }

    @Test func russianPlacesAreHiddenInGlobalButOrderedByRatingInHomeRussia() throws {
        let c = try Self.catalog([
            Self.place("wd:ru1", "Russian Low", rating: 6.0, pop: 900, codes: ["RU"]),
            Self.place("wd:ru2", "Russian High", rating: 9.0, pop: 1, codes: ["RU"]),
            Self.place("wd:us", "American", rating: 5.0, pop: 1),
        ])
        #expect(ids(c) == ["wd:us"], "RU is hidden in Global")
        #expect(ids(c, scope: .home, home: "RU") == ["wd:ru2", "wd:ru1"], "Home RU lists the Russian places by rating")
    }

    @Test func homeScopeKeepsOnlyTheHomeCountryAndKindFilterStillApplies() throws {
        let c = try Self.catalog([
            Self.place("wd:us1", "American Park", rating: 7.0, pop: 1),
            Self.place("wd:fr1", "French Park", rating: 9.0, pop: 1, codes: ["FR"]),
            Self.place("wd:us2", "American Landmark", rating: 8.0, pop: 1, kind: .landmark, subtype: "tower"),
        ])
        #expect(ids(c, scope: .home, home: "US") == ["wd:us2", "wd:us1"])
        #expect(ids(c, scope: .home, home: "FR") == ["wd:fr1"])
        #expect(ids(c, kind: .landmark) == ["wd:us2"])
        #expect(ids(c) == ["wd:fr1", "wd:us2", "wd:us1"])
    }

    // MARK: Real catalog (the bundled database, with the preview ratings)

    /// Fame is the rating: the head of the real suggestions list holds the best worldwide scores of the whole list.
    @Test func theTopTenOfTheRealSuggestionsAreAmongTheTwentyFiveBestRated() throws {
        let c = try BundledRpsCatalog.load()
        let ranked = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 1_500, excluding: [], enabled: Enabled.of())
        try #require(ranked.count == 1_500)
        let scores = ranked.map { $0.rps?.global ?? -1 }.sorted(by: >)
        let cut = scores[24]
        let low = ranked.prefix(10).filter { ($0.rps?.global ?? -1) < cut }.map { "\($0.name) \(String(describing: $0.rps?.global))" }
        #expect(low.isEmpty, "top 10 places below the 25th highest score \(cut): \(low)")
    }

    @Test func theRealSuggestionsListNeverRisesInWorldwideScore() throws {
        let c = try BundledRpsCatalog.load()
        let ranked = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 1_500, excluding: [], enabled: Enabled.of())
        let scores = ranked.map { $0.rps?.global ?? -1 }
        let rises = zip(ranked, ranked.dropFirst()).filter { ($0.rps?.global ?? -1) < ($1.rps?.global ?? -1) }.map { "\($0.name) < \($1.name)" }
        #expect(rises.isEmpty, "score order violated \(rises.count) times, e.g. \(rises.prefix(3))")
        #expect(scores.first != nil && ranked.allSatisfy { $0.isFeatured })
    }
}
