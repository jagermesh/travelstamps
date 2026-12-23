import Testing
import Foundation
@testable import RoampassCore

/// Owner decision 2026-12-22: fame must NOT depend on the number of translations (the catalog `pop` field is a Wikipedia sitelink
/// count). The default suggestions list (`Catalog.popular`, `CatalogLookup.popular`) is ordered by the place's combined rating
/// (`ai_rating`, the Claude + GPT combined score) from highest to lowest. Ties break by the existing deterministic order (folded
/// name, then id). Places without a rating go after all rated ones, in the existing order (popularity, folded name, id).
/// Everything else is unchanged: featured places with a base group only, no cities / capitals / airports, RU hidden in Global,
/// scope through the one scope function, umbrellas hidden, retired places excluded.
struct SuggestionsOrderByRatingTests {
    typealias F = TestFixtures

    /// One place as catalog JSON. `rating` nil leaves `ai_rating` out; `featured` is the `ai_featured` flag.
    private static func place(_ id: String, _ name: String, rating: Double?, pop: Int, codes: [String] = ["US"],
                              kind: String = "national", subtype: String = "x", featured: Bool = true,
                              retired: Bool = false, umbrella: Bool = false) -> String {
        var extra = ",\"pop\":\(pop),\"ai_featured\":\(featured)"
        if let rating { extra += ",\"ai_rating\":\(rating)" }
        if retired { extra += ",\"retired\":true" }
        if umbrella { extra += ",\"umbrella\":true" }
        let cc = codes.map { "\"\($0)\"" }.joined(separator: ",")
        return """
        {"id":"\(id)","name":"\(name)","countryCodes":[\(cc)],"kind":"\(kind)","subtype":"\(subtype)",\
        "biome":"forest","latitude":10,"longitude":20\(extra)}
        """
    }

    private func ids(_ c: Catalog, scope: Scope = .global, home: String = "US", kind: PlaceKind? = nil, limit: Int = 100,
                     excluding: Set<String> = []) -> [String] {
        c.popular(in: scope, homeCountry: home, kind: kind, limit: limit, excluding: excluding).map(\.id)
    }

    // MARK: Order

    /// The sitelink count and the rating disagree: the rating decides.
    @Test func theListFollowsTheRatingNotThePopularity() throws {
        let c = try F.catalog(places: [
            Self.place("wd:low", "Low Rated Famous Wiki", rating: 5.0, pop: 1_000),
            Self.place("wd:top", "Top Rated Few Translations", rating: 9.5, pop: 10),
            Self.place("wd:mid", "Mid Rated", rating: 7.2, pop: 500),
        ])
        #expect(ids(c) == ["wd:top", "wd:mid", "wd:low"])
    }

    @Test func aLimitKeepsTheHighestRatedPlaces() throws {
        let c = try F.catalog(places: [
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
        let c = try F.catalog(places: [
            Self.place("wd:a", "Beta", rating: 8.0, pop: 9_000),
            Self.place("wd:m", "Alpha", rating: 8.0, pop: 2),
            Self.place("wd:k", "Álpha", rating: 8.0, pop: 1),
        ])
        #expect(ids(c) == ["wd:k", "wd:m", "wd:a"], "Álpha and Alpha fold equal and split by id; Beta (earliest id) is last by name")
    }

    /// Unrated places follow every rated one, in the old order: popularity descending, folded name, id.
    @Test func unratedPlacesComeLastInTheOldOrder() throws {
        // The most popular unrated place has the alphabetically LAST name, so ignoring popularity changes the order.
        let c = try F.catalog(places: [
            Self.place("wd:n1", "Zulu", rating: nil, pop: 900),
            Self.place("wd:n3", "Tie Beta", rating: nil, pop: 100),
            Self.place("wd:n2", "Yankee", rating: nil, pop: 800),
            Self.place("wd:n4", "Tie Alpha", rating: nil, pop: 100),
            Self.place("wd:r", "Rated But Obscure", rating: 0.5, pop: 1),
        ])
        #expect(ids(c) == ["wd:r", "wd:n1", "wd:n2", "wd:n4", "wd:n3"])
    }

    /// A stored rating of 0.0 is a rating: after every positive one, but before every unrated place (even a famous, alphabetically earlier one).
    @Test func aStoredZeroRatingRanksAfterPositiveAndBeforeUnrated() throws {
        let c = try F.catalog(places: [
            Self.place("wd:unrated", "Aaa Unrated Famous", rating: nil, pop: 9_000),
            Self.place("wd:zero", "Zzz Zero Rated", rating: 0.0, pop: 1),
            Self.place("wd:pos", "Mmm Positive", rating: 0.1, pop: 1),
        ])
        #expect(ids(c) == ["wd:pos", "wd:zero", "wd:unrated"])
    }

    // MARK: Unchanged rules

    @Test func aFeaturedPlaceWithoutABaseGroupStaysOutWhateverItsRating() throws {
        let c = try F.catalog(places: [
            Self.place("wd:city", "Great City", rating: 9.9, pop: 5_000, kind: "landmark", subtype: "city"),
            Self.place("wd:airport", "Great Airport", rating: 9.8, pop: 5_000, kind: "landmark", subtype: "airport"),
            Self.place("wd:park", "Plain Park", rating: 4.0, pop: 1),
        ])
        #expect(ids(c) == ["wd:park"])
    }

    @Test func notFeaturedRetiredAndUmbrellaPlacesStayOut() throws {
        let c = try F.catalog(places: [
            Self.place("wd:nf", "Not Featured", rating: 9.9, pop: 1, featured: false),
            Self.place("wd:ret", "Retired", rating: 9.8, pop: 1, retired: true),
            Self.place("wd:umb", "Umbrella", rating: 9.7, pop: 1, umbrella: true),
            Self.place("wd:ok", "Fine", rating: 3.0, pop: 1),
        ])
        #expect(ids(c) == ["wd:ok"])
    }

    @Test func russianPlacesAreHiddenInGlobalButOrderedByRatingInHomeRussia() throws {
        let c = try F.catalog(places: [
            Self.place("wd:ru1", "Russian Low", rating: 6.0, pop: 900, codes: ["RU"]),
            Self.place("wd:ru2", "Russian High", rating: 9.0, pop: 1, codes: ["RU"]),
            Self.place("wd:us", "American", rating: 5.0, pop: 1),
        ])
        #expect(ids(c) == ["wd:us"], "RU is hidden in Global")
        #expect(ids(c, scope: .home, home: "RU") == ["wd:ru2", "wd:ru1"], "Home RU lists the Russian places by rating")
    }

    @Test func homeScopeKeepsOnlyTheHomeCountryAndKindFilterStillApplies() throws {
        let c = try F.catalog(places: [
            Self.place("wd:us1", "American Park", rating: 7.0, pop: 1),
            Self.place("wd:fr1", "French Park", rating: 9.0, pop: 1, codes: ["FR"]),
            Self.place("wd:us2", "American Landmark", rating: 8.0, pop: 1, kind: "landmark", subtype: "tower"),
        ])
        #expect(ids(c, scope: .home, home: "US") == ["wd:us2", "wd:us1"])
        #expect(ids(c, scope: .home, home: "FR") == ["wd:fr1"])
        #expect(ids(c, kind: .landmark) == ["wd:us2"])
        #expect(ids(c) == ["wd:fr1", "wd:us2", "wd:us1"])
    }

    // MARK: Real catalog

    /// Fame is the rating: the head of the real suggestions list holds the best rated places of the whole list.
    @Test func theTopTenOfTheRealSuggestionsAreAmongTheTwentyFiveBestRated() throws {
        let c = try CatalogDataTests.load()
        let ranked = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 1_500, excluding: [])
        try #require(ranked.count == 1_500)
        let ratings = ranked.map { $0.aiRating ?? -1 }.sorted(by: >)
        let cut = ratings[24]
        let low = ranked.prefix(10).filter { ($0.aiRating ?? -1) < cut }.map { "\($0.name) \(String(describing: $0.aiRating))" }
        #expect(low.isEmpty, "top 10 places below the 25th highest rating \(cut): \(low)")
    }

    @Test func theRealSuggestionsListNeverRisesInRating() throws {
        let c = try CatalogDataTests.load()
        let ranked = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 1_500, excluding: [])
        let ratings = ranked.compactMap(\.aiRating)
        try #require(ratings.count == ranked.count, "every listed place carries a rating")
        let rises = zip(ranked, ranked.dropFirst()).filter { ($0.aiRating ?? 0) < ($1.aiRating ?? 0) }.map { "\($0.name) < \($1.name)" }
        #expect(rises.isEmpty, "rating order violated \(rises.count) times, e.g. \(rises.prefix(3))")
    }
}
