import Testing
import Foundation
@testable import RoampassCore

/// Exercises `Catalog.places(in:homeCountry:kind:query:...)` and `Catalog.places(in:homeCountry:group:query:...)`.
/// Ranking of a non-empty query: tier 1 the whole name starts with it, tier 2 a later word starts with it, tier 3 it
/// only occurs inside a word, tier 4 region only. Within a tier (owner decisions 2026-12-22/23, replacing "featured first, then popularity"):
/// the place's rating in the active context, score descending, unscored last, then folded name, then id. The JSON fixtures of this file
/// carry no ratings, so inside a tier they are ordered by folded name, then id; the rating rules are in ExploreRatingOrderTests.
/// An empty query keeps the existing order (folded name, then id).
struct SearchRankingTests {
    private static func place(_ id: String, _ name: String, pop: Int = 0, codes: [String] = ["US"], kind: String = "national",
                              subtype: String = "national_park", region: String? = nil, feat: Bool = true) -> String {
        (region.map { _ in "" } ?? "") + "{\"id\":\"\(id)\",\"name\":\"\(name)\",\"countryCodes\":[\(codes.map { "\"\($0)\"" }.joined(separator: ","))],"
        + "\"kind\":\"\(kind)\",\"subtype\":\"\(subtype)\",\"biome\":\"forest\",\"latitude\":10,\"longitude\":20,\"pop\":\(pop)"
        + (region.map { ",\"region\":\"\($0)\"" } ?? "") + (feat ? "" : ",\"rps_featured\":false") + "}"
    }

    private func catalog(_ places: [String]) throws -> Catalog { try TestFixtures.catalog(places: places) }

    private func names(_ ps: [Place]) -> [String] { ps.map(\.name) }

    private func search(_ c: Catalog, _ q: String, scope: Scope = .global, home: String = "US", kind: PlaceKind? = nil) -> [Place] {
        c.places(in: scope, homeCountry: home, kind: kind, query: q, enabled: Enabled.of())
    }

    /// Synthetic catalog: for the query "yo" every tier has two places with different popularity.
    private func yoCatalog() throws -> Catalog {
        try catalog([
            Self.place("a1", "Bayonne Cathedral", pop: 100, kind: "landmark", subtype: "tower"),          // mid-word, most popular
            Self.place("a2", "Black Canyon of the Gunnison", pop: 99),                                    // mid-word
            Self.place("b1", "Old Yorkshire Abbey", pop: 5, kind: "landmark", subtype: "tower"),          // word start
            Self.place("b2", "Mount Yonder", pop: 90, kind: "protected", subtype: "nature_reserve"),     // word start
            Self.place("c1", "Yoho National Park", pop: 10),                                              // prefix
            Self.place("c2", "Yosemite Valley", pop: 50),                                                 // prefix
            Self.place("zz", "Unrelated Place", pop: 1000),
        ])
    }

    // MARK: Tiers

    @Test func prefixBeatsWordStartBeatsMidWordAndNameOrdersEachTier() throws {
        let r = search(try yoCatalog(), "yo")
        #expect(names(r) == ["Yoho National Park", "Yosemite Valley", "Mount Yonder", "Old Yorkshire Abbey",
                             "Bayonne Cathedral", "Black Canyon of the Gunnison"])
    }

    @Test func equalPopularityFallsBackToTheFoldedNameThenId() throws {
        let c = try catalog([Self.place("2", "Yotz", pop: 7), Self.place("1", "Yotz", pop: 7), Self.place("3", "Yacht", pop: 7),
                             Self.place("4", "Yaaa", pop: 7)])
        #expect(search(c, "y").map(\.id) == ["4", "3", "1", "2"])
    }

    @Test func aMidWordMatchNeverOutranksAWordStartMatchHoweverPopular() throws {
        let c = try catalog([Self.place("m", "Canyon Cave", pop: 1_000_000), Self.place("w", "Old Yosemite", pop: 0),
                             Self.place("p", "Yosemite", pop: 0)])
        #expect(names(search(c, "yo")) == ["Yosemite", "Old Yosemite", "Canyon Cave"])
        #expect(names(search(c, "YO")) == ["Yosemite", "Old Yosemite", "Canyon Cave"])
    }

    @Test func aLongerQueryStillRanksByTier() throws {
        let c = try catalog([Self.place("x", "Yoho National Park", pop: 90), Self.place("y", "National Park of Yo", pop: 1),
                             Self.place("z", "Grand National Parks", pop: 50)])
        #expect(names(search(c, "national park")) == ["National Park of Yo", "Grand National Parks", "Yoho National Park"])
        #expect(names(search(c, "Yoho")) == ["Yoho National Park"])
    }

    @Test func regionOnlyMatchesComeAfterEveryNameMatchWhateverTheirPopularity() throws {
        let c = try catalog([
            Self.place("r", "Zion", pop: 1_000_000, region: "Yonder Province"),       // region only
            Self.place("m", "Canyon Lodge", pop: 5),                                  // inside a word
            Self.place("w", "Old Yoke", pop: 1),                                      // word start
            Self.place("p", "Yoga", pop: 0),                                          // prefix
            Self.place("r2", "Alpha", pop: 1_000_000, region: "Yonder Province"),     // region only, name before Zion
        ])
        #expect(names(search(c, "yo")) == ["Yoga", "Old Yoke", "Canyon Lodge", "Alpha", "Zion"])
        #expect(names(search(c, "yonder")) == ["Alpha", "Zion"], "region-only matches keep popularity then name")
    }

    // MARK: Case and diacritics

    @Test func caseAndDiacriticsDoNotChangeTheResultOrTheRanking() throws {
        let c = try catalog([Self.place("1", "Zürich Old Town", pop: 1, codes: ["CH"], kind: "landmark", subtype: "city"),
                             Self.place("2", "Lake Zürichsee", pop: 90, codes: ["CH"], kind: "protected", subtype: "x"),
                             Self.place("3", "Neu Zürich Berg", pop: 40, codes: ["CH"], kind: "landmark", subtype: "city"),
                             Self.place("4", "Hotel Yosemite", pop: 3)])
        // "Zürich Old Town" starts with it; "Lake Zürichsee" (word Zürichsee) and "Neu Zürich Berg" are word starts.
        let expected = ["Zürich Old Town", "Neu Zürich Berg", "Lake Zürichsee"]
        for q in ["zurich", "ZURICH", "Zürich", "zÜrich", " zurich "] {
            let r = names(search(c, q, scope: .global))
            #expect(r.first == "Zürich Old Town", "\(q): \(r)")
            #expect(Set(r) == Set(expected), "\(q)")
            #expect(r == ["Zürich Old Town", "Lake Zürichsee", "Neu Zürich Berg"], "\(q): word-start tier by popularity: \(r)")
        }
        let yo = ["yo", "YO", "Yo", "yO"].map { names(search(c, $0)) }
        #expect(Set(yo.map { $0.joined(separator: "|") }).count == 1)
        #expect(yo[0] == ["Hotel Yosemite"])
    }

    // MARK: Scope and filters keep the ranking

    @Test func theSameRankingHoldsUnderAHomeScope() throws {
        let c = try catalog([
            Self.place("a", "Bayonne", pop: 100, codes: ["CH"]), Self.place("b", "Old Yonder", pop: 1, codes: ["CH"]),
            Self.place("c", "Yoga Peak", pop: 2, codes: ["CH"]), Self.place("d", "Yosemite", pop: 99, codes: ["US"]),
        ])
        #expect(names(search(c, "yo", scope: .home, home: "CH")) == ["Yoga Peak", "Old Yonder", "Bayonne"])
        #expect(names(search(c, "yo", scope: .home, home: "US")) == ["Yosemite"])
        #expect(names(search(c, "yo", scope: .global, home: "CH")) == ["Yoga Peak", "Yosemite", "Old Yonder", "Bayonne"])
    }

    @Test func theSameRankingHoldsWithAKindFilter() throws {
        let r = search(try yoCatalog(), "yo", kind: .landmark)
        #expect(names(r) == ["Old Yorkshire Abbey", "Bayonne Cathedral"])
        let national = search(try yoCatalog(), "yo", kind: .national)
        #expect(names(national) == ["Yoho National Park", "Yosemite Valley", "Black Canyon of the Gunnison"])
    }

    @Test func theSameRankingHoldsWithAGroupFilterAndFeaturedOnly() throws {
        let c = try yoCatalog()
        let r = c.places(in: .global, homeCountry: "US", group: .nationalParks, query: "yo", featuredOnly: true, enabled: Enabled.of())
        #expect(names(r) == ["Yosemite Valley", "Yoho National Park", "Black Canyon of the Gunnison"])
        let landmarks = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "yo", enabled: Enabled.of())
        #expect(names(landmarks) == ["Old Yorkshire Abbey", "Bayonne Cathedral"])
    }

    // MARK: Unchanged behaviour

    @Test func anEmptyOrBlankQueryKeepsTheNameOrder() throws {
        let c = try yoCatalog()
        let expected = ["Bayonne Cathedral", "Black Canyon of the Gunnison", "Mount Yonder", "Old Yorkshire Abbey", "Unrelated Place",
                        "Yoho National Park", "Yosemite Valley"]
        #expect(names(search(c, "")) == expected)
        #expect(names(search(c, "   ")) == expected)
    }

    @Test func anExactFullNameFindsItFirstAndNothingElseDisappears() throws {
        let c = try yoCatalog()
        #expect(search(c, "Mount Yonder").first?.name == "Mount Yonder")
        #expect(names(search(c, "mount yonder")) == ["Mount Yonder"])
        #expect(search(c, "no such place").isEmpty)
        // Every place containing the query is still returned, just reordered.
        #expect(Set(names(search(c, "yo"))) == ["Yosemite Valley", "Yoho National Park", "Mount Yonder", "Old Yorkshire Abbey",
                                                "Bayonne Cathedral", "Black Canyon of the Gunnison"])
    }

    // MARK: Real catalog

    private static func fold(_ s: String) -> String { Catalog.fold(s) }

    /// 1 = whole-name prefix, 2 = word start, 3 = inside a word, nil = not a name match (region-only hit).
    private static func tier(_ p: Place, _ q: String) -> Int? {
        let name = fold(p.name), needle = fold(q)
        if name.hasPrefix(needle) { return 1 }
        var idx = name.startIndex
        var inside = false
        while let r = name.range(of: needle, range: idx..<name.endIndex) {
            if r.lowerBound > name.startIndex, !name[name.index(before: r.lowerBound)].isLetter,
               !name[name.index(before: r.lowerBound)].isNumber { return 2 }
            inside = true
            idx = name.index(after: r.lowerBound)
        }
        return inside ? 3 : nil
    }

    // MARK: Featured places rank first inside a tier

    @Test func theFeaturedFlagAndPopularityNoLongerRankAPlaceInATier() throws {
        let c = try catalog([Self.place("a", "Yoshkar-Ola", pop: 94, kind: "landmark", subtype: "city", feat: false),
                             Self.place("b", "Yosemite National Park", pop: 87),
                             Self.place("c", "Yoa Hut", pop: 0, feat: false)])
        #expect(names(search(c, "Yos")) == ["Yosemite National Park", "Yoshkar-Ola"])
        #expect(names(search(c, "Yo")) == ["Yoa Hut", "Yosemite National Park", "Yoshkar-Ola"], "the non-featured, unpopular Yoa Hut leads by name")
    }

    @Test func theFeaturedFlagDoesNotRankInAnyTier() throws {
        let c = try catalog([
            // tier 1
            Self.place("t1n", "Alpha Zone", pop: 90, feat: false), Self.place("t1f", "Alpha Park", pop: 1),
            // tier 2
            Self.place("t2n", "Big Alpha Lake", pop: 80, feat: false), Self.place("t2f", "Old Alpha Hill", pop: 2),
            // tier 3
            Self.place("t3n", "Xalphax One", pop: 70, feat: false), Self.place("t3f", "Yalphay Two", pop: 3),
            // tier 4 (region only)
            Self.place("t4n", "Zed", pop: 60, region: "Alpha County", feat: false), Self.place("t4f", "Zee", pop: 4, region: "Alpha Shire"),
        ])
        #expect(search(c, "alpha").map(\.id) == ["t1f", "t1n", "t2n", "t2f", "t3n", "t3f", "t4n", "t4f"], "inside each tier by folded name")
    }

    @Test func aBetterTierNonFeaturedPlaceStillBeatsALowerTierFeaturedOne() throws {
        let c = try catalog([Self.place("p", "Yoshi", pop: 0, feat: false), Self.place("w", "Old Yosemite", pop: 99),
                             Self.place("m", "Mayo Clinic", pop: 99)])
        // "Yoshi" is tier 1 (non-featured) and outranks the featured tier 2 and 3 places.
        #expect(search(c, "yo").map(\.id) == ["p", "w", "m"], "tier 1 (non-featured), tier 2, tier 3")
    }

    @Test func insideATierTheOrderIsFoldedNameThenIdWhateverThePopularityAndFlag() throws {
        let c = try catalog([Self.place("2", "Yotz", pop: 7), Self.place("1", "Yotz", pop: 7), Self.place("3", "Yacht", pop: 7),
                             Self.place("4", "Yaaa", pop: 9), Self.place("5", "Yzzz", pop: 100, feat: false),
                             Self.place("6", "Yaab", pop: 7, feat: false), Self.place("7", "Yaaa", pop: 7, feat: false)])
        #expect(search(c, "y").map(\.id) == ["4", "7", "6", "3", "1", "2", "5"])
    }

    @Test func aMillionPopularNonFeaturedPlaceDoesNotBeatAFeaturedOneByPopularity() throws {
        let c = try catalog([Self.place("n", "Yoyo Big", pop: 1_000_000, feat: false), Self.place("f", "Yoyo Small", pop: 0)])
        #expect(search(c, "yoyo").map(\.id) == ["n", "f"], "yoyo big before yoyo small")
    }

    @Test func lonListsTheLondonPlacesAndLongyearbyenByNameInsideTheirTier() throws {
        let c = try catalog([
            Self.place("lhr", "London Heathrow Airport", pop: 98, kind: "landmark", subtype: "airport"),
            Self.place("lbr", "London Bridge", pop: 60, kind: "landmark", subtype: "bridge"),
            Self.place("leye", "London Eye", pop: 55, kind: "landmark", subtype: "landmark"),
            Self.place("lyb", "Longyearbyen", pop: 101, kind: "landmark", subtype: "city", feat: false),
            Self.place("old", "Old London Wall", pop: 90, kind: "landmark", subtype: "landmark"),
        ])
        let r = search(c, "Lon")
        #expect(r.map(\.id) == ["lbr", "leye", "lhr", "lyb", "old"], "tier 1 by name (bridge, eye, heathrow, longyearbyen), then tier 2")
    }

    @Test func theNameOrderAppliesToEveryKindAndToGroupKindAndScopeVariants() throws {
        let c = try catalog([
            Self.place("rn", "Zeta Reserve", pop: 50, kind: "regional", subtype: "regional_park", feat: false),
            Self.place("nf", "Zeta Park", pop: 1),
            Self.place("fr", "Zeta Cité", pop: 5, codes: ["FR"], kind: "landmark", subtype: "landmark"),
            Self.place("frn", "Zeta Ville", pop: 99, codes: ["FR"], kind: "landmark", subtype: "landmark", feat: false),
        ])
        #expect(search(c, "zeta").map(\.id) == ["fr", "nf", "rn", "frn"])
        #expect(search(c, "zeta", scope: .home, home: "FR").map(\.id) == ["fr", "frn"])
        #expect(search(c, "zeta", kind: .landmark).map(\.id) == ["fr", "frn"])
        #expect(c.places(in: .global, homeCountry: "US", group: .landmarks, query: "zeta", enabled: Enabled.of()).map(\.id) == ["fr", "frn"])
        #expect(c.places(in: .global, homeCountry: "US", group: .stateAndRegionalParks, query: "zeta", enabled: Enabled.of()).map(\.id) == ["rn"])
    }

    @Test func anEmptyQueryKeepsTheNameOrderRegardlessOfFeatured() throws {
        let c = try catalog([Self.place("b", "Beta", pop: 1), Self.place("a", "Alpha", pop: 9, feat: false), Self.place("c", "Gamma", pop: 5)])
        #expect(search(c, "").map(\.id) == ["a", "b", "c"])
    }

    /// The bundled database carries the ratings (the JSON catalog has none), so the real-data ordering checks use it.
    private static func rated() throws -> Catalog { try ExploreRatingOrderRealDataTests.catalog() }

    @Test func inEveryRealTierThePlacesFollowTheWorldwideRatingUnscoredLast() throws {
        let c = try Self.rated()
        for q in ["yo", "yos", "lon", "par", "new", "san", "st"] {
            var byTier: [Int: [Double?]] = [:]
            for p in search(c, q) { if let t = Self.tier(p, q) { byTier[t, default: []].append(p.rps?.global) } }
            #expect(!byTier.isEmpty, "\(q)")
            for (t, scores) in byTier {
                let firstUnscored = scores.firstIndex { $0 == nil } ?? scores.count
                #expect(!scores[firstUnscored...].contains { $0 != nil }, "\(q) tier \(t): a scored place follows an unscored one")
                let known = scores[..<firstUnscored].compactMap { $0 }
                #expect(known == known.sorted(by: >), "\(q) tier \(t): scores must not increase")
            }
        }
    }

    @Test func lonListsANamePrefixHitFirstInTheRealCatalog() throws {
        let r = search(try Self.rated(), "Lon")
        let first = try #require(r.first)
        #expect(Self.fold(first.name).hasPrefix("lon"), "first: \(first.name)")
        let tierOne = r.filter { Self.tier($0, "Lon") == 1 }
        let best = tierOne.compactMap { $0.rps?.global }.max()
        #expect(first.rps?.global == best, "the first hit has the best worldwide score of tier 1")
    }

    @Test func yoListsYosemiteBeforeBlackCanyonInTheRealCatalog() throws {
        let c = try CatalogDataTests.load()
        let r = search(c, "Yo")
        let yosemite = try #require(r.firstIndex { $0.id == "wd:Q180402" }, "Yosemite National Park missing")
        let canyon = try #require(r.firstIndex { $0.id == "wd:Q305880" }, "Black Canyon missing")
        #expect(yosemite < canyon)
        #expect(Self.fold(r[0].name).hasPrefix("yo"), "first result: \(r[0].name)")
    }

    @Test(arguments: ["yo", "YO", "Yo", "yos"])
    func realResultsAreInTierOrderForEveryCaseVariant(_ q: String) throws {
        let c = try CatalogDataTests.load()
        let tiers = search(c, q).compactMap { Self.tier($0, q) }
        #expect(!tiers.isEmpty)
        #expect(tiers == tiers.sorted(), "tiers must not decrease: \(Array(tiers.prefix(40)))")
        #expect(Self.fold(try #require(search(c, q).first).name).hasPrefix(Self.fold(q)))
    }

    /// Under the rating rule, whatever comes before Yosemite National Park is a tier-1 "yos" name hit that is scored at least as high.
    @Test func yosFindsYosemiteAndOnlyBetterRatedTierOneHitsRankAhead() throws {
        let r = search(try Self.rated(), "Yos")
        let i = try #require(r.firstIndex { $0.id == "wd:Q180402" }, "Yosemite National Park is missing")
        let own = r[i].rps?.global
        for p in r[..<i] {
            #expect(Self.tier(p, "Yos") == 1, "\(p.name) ranks ahead of Yosemite in an other tier")
            if let mine = own { #expect((p.rps?.global ?? -1) >= mine, "\(p.name) ranks ahead of Yosemite with a lower score") }
            else { #expect(p.rps?.global != nil || Catalog.fold(p.name) < Catalog.fold(r[i].name), "\(p.name)") }
        }
    }

    @Test func realRankingHoldsUnderScopeKindAndGroup() throws {
        let c = try CatalogDataTests.load()
        let variants: [[Place]] = [
            search(c, "yo", scope: .home, home: "US"),
            search(c, "yo", kind: .national),
            c.places(in: .global, homeCountry: "US", group: .nationalParks, query: "yo", enabled: Enabled.of()),
            c.places(in: .home, homeCountry: "US", group: .nationalParks, query: "yo", featuredOnly: true, enabled: Enabled.of()),
        ]
        for r in variants {
            let tiers = r.compactMap { Self.tier($0, "yo") }
            #expect(tiers == tiers.sorted() && !tiers.isEmpty)
            let y = r.firstIndex { $0.id == "wd:Q180402" }, b = r.firstIndex { $0.id == "wd:Q305880" }
            if let y, let b { #expect(y < b) }
            #expect(y != nil, "Yosemite in every national-parks variant")
        }
    }

    @Test func realEmptyQueryKeepsTheNameOrder() throws {
        let c = try CatalogDataTests.load()
        let r = search(c, "")
        let folded = r.map { Self.fold($0.name) }
        #expect(folded == folded.sorted())
    }

    @Test func diacriticsFindTheSamePlacesInTheRealCatalog() throws {
        let c = try CatalogDataTests.load()
        #expect(search(c, "zurich").map(\.id) == search(c, "Zürich").map(\.id))
        #expect(search(c, "ZURICH").map(\.id) == search(c, "zürich").map(\.id))
        #expect(!search(c, "zurich").isEmpty)
    }
}
