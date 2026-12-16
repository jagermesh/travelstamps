import Testing
import Foundation
@testable import RoampassCore

/// Exercises `Catalog.places(in:homeCountry:kind:query:...)` and `Catalog.places(in:homeCountry:group:query:...)`.
/// Ranking of a non-empty query: tier 1 the whole name starts with it, tier 2 a later word starts with it, tier 3 it
/// only occurs inside a word, tier 4 region only. Within a tier: FEATURED places first, then popularity descending, then
/// folded name, then id (owner decision; applies to every place, not only the Cities layer).
/// An empty query keeps the existing order (folded name, then id).
struct SearchRankingTests {
    private static func place(_ id: String, _ name: String, pop: Int = 0, codes: [String] = ["US"], kind: String = "national",
                              subtype: String = "national_park", region: String? = nil, feat: Bool = true) -> String {
        (region.map { _ in "" } ?? "") + "{\"id\":\"\(id)\",\"name\":\"\(name)\",\"countryCodes\":[\(codes.map { "\"\($0)\"" }.joined(separator: ","))],"
        + "\"kind\":\"\(kind)\",\"subtype\":\"\(subtype)\",\"biome\":\"forest\",\"latitude\":10,\"longitude\":20,\"pop\":\(pop)"
        + (region.map { ",\"region\":\"\($0)\"" } ?? "") + (feat ? "" : ",\"feat\":false") + "}"
    }

    private func catalog(_ places: [String]) throws -> Catalog { try TestFixtures.catalog(places: places) }

    private func names(_ ps: [Place]) -> [String] { ps.map(\.name) }

    private func search(_ c: Catalog, _ q: String, scope: Scope = .global, home: String = "US", kind: PlaceKind? = nil) -> [Place] {
        c.places(in: scope, homeCountry: home, kind: kind, query: q)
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

    @Test func prefixBeatsWordStartBeatsMidWordAndPopularityOrdersEachTier() throws {
        let r = search(try yoCatalog(), "yo")
        #expect(names(r) == ["Yosemite Valley", "Yoho National Park", "Mount Yonder", "Old Yorkshire Abbey",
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
        #expect(names(search(c, "national park")) == ["National Park of Yo", "Yoho National Park", "Grand National Parks"])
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
        #expect(names(search(c, "yo", scope: .global, home: "CH")) == ["Yosemite", "Yoga Peak", "Old Yonder", "Bayonne"])
    }

    @Test func theSameRankingHoldsWithAKindFilter() throws {
        let r = search(try yoCatalog(), "yo", kind: .landmark)
        #expect(names(r) == ["Old Yorkshire Abbey", "Bayonne Cathedral"])
        let national = search(try yoCatalog(), "yo", kind: .national)
        #expect(names(national) == ["Yosemite Valley", "Yoho National Park", "Black Canyon of the Gunnison"])
    }

    @Test func theSameRankingHoldsWithAGroupFilterAndFeaturedOnly() throws {
        let c = try yoCatalog()
        let r = c.places(in: .global, homeCountry: "US", group: .nationalParks, query: "yo", featuredOnly: true)
        #expect(names(r) == ["Yosemite Valley", "Yoho National Park", "Black Canyon of the Gunnison"])
        let landmarks = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "yo")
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

    @Test func aFeaturedLowPopularityPlaceBeatsANonFeaturedHighPopularityOneInTheSameTier() throws {
        let c = try catalog([Self.place("a", "Yoshkar-Ola", pop: 94, kind: "landmark", subtype: "city", feat: false),
                             Self.place("b", "Yosemite National Park", pop: 87)])
        #expect(names(search(c, "Yos")) == ["Yosemite National Park", "Yoshkar-Ola"])
    }

    @Test func featuredBeatsNonFeaturedInEveryTier() throws {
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
        #expect(search(c, "alpha").map(\.id) == ["t1f", "t1n", "t2f", "t2n", "t3f", "t3n", "t4f", "t4n"])
    }

    @Test func aBetterTierNonFeaturedPlaceStillBeatsALowerTierFeaturedOne() throws {
        let c = try catalog([Self.place("p", "Yoshi", pop: 0, feat: false), Self.place("w", "Old Yosemite", pop: 99),
                             Self.place("m", "Mayo Clinic", pop: 99)])
        // "Yoshi" is tier 1 (non-featured) and outranks the featured tier 2 and 3 places.
        #expect(search(c, "yo").map(\.id) == ["p", "w", "m"], "tier 1 (non-featured), tier 2, tier 3")
    }

    @Test func tiesInsideTheFeaturedClassStillUsePopularityThenNameThenId() throws {
        let c = try catalog([Self.place("2", "Yotz", pop: 7), Self.place("1", "Yotz", pop: 7), Self.place("3", "Yacht", pop: 7),
                             Self.place("4", "Yaaa", pop: 9), Self.place("5", "Yzzz", pop: 100, feat: false),
                             Self.place("6", "Yaab", pop: 7, feat: false), Self.place("7", "Yaaa", pop: 7, feat: false)])
        #expect(search(c, "y").map(\.id) == ["4", "3", "1", "2", "5", "7", "6"])
    }

    @Test func aFeaturedPlaceWithZeroPopularityBeatsAMillionPopularNonFeaturedOne() throws {
        let c = try catalog([Self.place("n", "Yoyo Big", pop: 1_000_000, feat: false), Self.place("f", "Yoyo Small", pop: 0)])
        #expect(search(c, "yoyo").map(\.id) == ["f", "n"])
    }

    @Test func lonFindsFeaturedLondonPlacesBeforeLongyearbyen() throws {
        let c = try catalog([
            Self.place("lhr", "London Heathrow Airport", pop: 98, kind: "landmark", subtype: "airport"),
            Self.place("lbr", "London Bridge", pop: 60, kind: "landmark", subtype: "bridge"),
            Self.place("leye", "London Eye", pop: 55, kind: "landmark", subtype: "landmark"),
            Self.place("lyb", "Longyearbyen", pop: 101, kind: "landmark", subtype: "city", feat: false),
            Self.place("old", "Old London Wall", pop: 90, kind: "landmark", subtype: "landmark"),
        ])
        let r = search(c, "Lon")
        #expect(r.map(\.id) == ["lhr", "lbr", "leye", "lyb", "old"], "tier 1 featured, then tier 1 non-featured, then tier 2")
    }

    @Test func theRuleAppliesToEveryKindAndToGroupKindAndScopeVariants() throws {
        let c = try catalog([
            Self.place("rn", "Zeta Reserve", pop: 50, kind: "regional", subtype: "regional_park", feat: false),
            Self.place("nf", "Zeta Park", pop: 1),
            Self.place("fr", "Zeta Cité", pop: 5, codes: ["FR"], kind: "landmark", subtype: "landmark"),
            Self.place("frn", "Zeta Ville", pop: 99, codes: ["FR"], kind: "landmark", subtype: "landmark", feat: false),
        ])
        #expect(search(c, "zeta").map(\.id) == ["fr", "nf", "frn", "rn"])
        #expect(search(c, "zeta", scope: .home, home: "FR").map(\.id) == ["fr", "frn"])
        #expect(search(c, "zeta", kind: .landmark).map(\.id) == ["fr", "frn"])
        #expect(c.places(in: .global, homeCountry: "US", group: .landmarks, query: "zeta").map(\.id) == ["fr", "frn"])
        #expect(c.places(in: .global, homeCountry: "US", group: .stateAndRegionalParks, query: "zeta").map(\.id) == ["rn"])
    }

    @Test func anEmptyQueryKeepsTheNameOrderRegardlessOfFeatured() throws {
        let c = try catalog([Self.place("b", "Beta", pop: 1), Self.place("a", "Alpha", pop: 9, feat: false), Self.place("c", "Gamma", pop: 5)])
        #expect(search(c, "").map(\.id) == ["a", "b", "c"])
    }

    @Test func inEveryRealTierFeaturedPlacesComeBeforeNonFeaturedOnes() throws {
        let c = try CatalogDataTests.load()
        for q in ["yo", "yos", "lon", "par", "new", "san", "st"] {
            var byTier: [Int: [Bool]] = [:]
            for p in search(c, q) { if let t = Self.tier(p, q) { byTier[t, default: []].append(p.isFeatured) } }
            #expect(!byTier.isEmpty, "\(q)")
            for (t, flags) in byTier {
                let firstNon = flags.firstIndex(of: false) ?? flags.count
                #expect(!flags[firstNon...].contains(true), "\(q) tier \(t): a featured place follows a non-featured one")
            }
        }
    }

    @Test func lonFindsALondonPlaceFirstInTheRealCatalog() throws {
        let r = search(try CatalogDataTests.load(), "Lon")
        let first = try #require(r.first)
        #expect(first.isFeatured && first.name.hasPrefix("London"), "first: \(first.name)")
        let featuredLondon = r.firstIndex { $0.isFeatured && $0.name.hasPrefix("London") }
        let longyearbyen = r.firstIndex { $0.name == "Longyearbyen" }
        if let featuredLondon, let longyearbyen { #expect(featuredLondon < longyearbyen) }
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

    /// Final catalog: the featured city Yoshkar-Ola (pop 94) legitimately outranks Yosemite National Park (pop 87) under the
    /// rule "tier, featured first, popularity": both are tier 1 and featured. So the test pins the RULE: whatever comes before
    /// Yosemite is a featured name-prefix hit at least as popular, and Yosemite is still within the first three results.
    @Test func yosFindsYosemiteAmongTheFirstHitsAndOnlyMorePopularFeaturedPlacesRankAhead() throws {
        let r = search(try CatalogDataTests.load(), "Yos")
        let i = try #require(r.firstIndex { $0.id == "wd:Q180402" }, "Yosemite National Park is missing")
        #expect(i <= 2, "Yosemite is hit \(i + 1): \(r.prefix(5).map(\.name))")
        for p in r[..<i] {
            #expect(p.isFeatured && p.popularity >= r[i].popularity && p.name.lowercased().hasPrefix("yos"), "\(p.name) ranks ahead of Yosemite")
        }
        #expect(r.first { $0.name.hasPrefix("Yosemite") }?.id == "wd:Q180402", "the national park is the first Yosemite hit")
    }

    @Test func realRankingHoldsUnderScopeKindAndGroup() throws {
        let c = try CatalogDataTests.load()
        let variants: [[Place]] = [
            search(c, "yo", scope: .home, home: "US"),
            search(c, "yo", kind: .national),
            c.places(in: .global, homeCountry: "US", group: .nationalParks, query: "yo"),
            c.places(in: .home, homeCountry: "US", group: .nationalParks, query: "yo", featuredOnly: true),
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
