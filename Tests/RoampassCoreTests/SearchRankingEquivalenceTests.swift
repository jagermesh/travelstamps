import Testing
import Foundation
@testable import RoampassCore

/// Behaviour pin for the search speed work in CatalogLookup (ranking keys, linear film merge, radix sort for 256 or more matches, byte
/// search for the tier): the ORDERED id list of `Catalog.places(in:query:)` must equal a naive reference built here from the public
/// `Place` data and the documented ranking rules, for a spread of queries on the real catalog, in Global and Home scope, with and without
/// enabled interests and hidden base groups. The reference is `CatalogPerformanceTests.referencePlaces` (filter, then tier 1 name
/// prefix / 2 prefix of a later word / 3 inside a word / 4 region only / 5 film title only, then the rating of the place in the active
/// context (score descending, unscored last), then folded name, then id; with `featuredOnly: true` the old featured / popularity order).
struct SearchRankingEquivalenceTests {
    /// The 13 prefixes of "national park", trimmed like the search trims them (so "national" and "national " are one query), then a spread of
    /// others. Every non-empty query returns several places on the real catalog (see `everyQueryReturnsSeveralPlaces`).
    private static let queries: [String] = {
        var seen = Set<String>()
        let prefixes = (1...13).map { String(Array("national park").prefix($0)).trimmingCharacters(in: .whitespaces) }.filter { seen.insert($0).inserted }
        return prefixes + ["a", "ba", "pari", "tokyo", "star wars", "lord of", "game of thrones", "skyfall", "zürich", "île", "york", "saint", "st", "", " "]
    }()

    /// Note: `hiddenBase` does not change the ranking (the shown rule's hidden-base term never demotes a featured place and an interest-shown
    /// place stays counted), so the hidden-base case is kept as a guard that passing it changes nothing.
    /// Interest sets: none (the default), one that shows film places, one that shows the unesco collection, everything; the last with a
    /// base group hidden (hiddenBase is an input of the shown rule).
    private static let interestCases: [(name: String, interests: Set<Interest>, hidden: Set<PlaceGroup>)] = [
        ("default", [], []), ("film", [.filmLocations], []), ("unesco", [.unesco], []),
        ("all", Set(Interest.allCases), []), ("all, landmarks hidden", Set(Interest.allCases), [.landmarks])]

    /// The full list runs for the default interest set; the other sets (ranking only changes the order of non-featured places) use a short one.
    private static let shortQueries = ["a", "pari", "game of thrones"]
    private static func queries(for name: String) -> [String] { name == "default" ? queries : shortQueries }

    private func ids(_ c: Catalog, _ scope: Scope, _ home: String, _ q: String, _ i: Set<Interest>, _ h: Set<PlaceGroup>) -> [String] {
        c.places(in: scope, homeCountry: home, kind: nil, query: q, interests: i, hiddenBase: h).map(\.id)
    }

    private func reference(_ c: Catalog, _ scope: Scope, _ home: String, _ q: String, _ i: Set<Interest>, _ h: Set<PlaceGroup>) -> [String] {
        CatalogPerformanceTests.referencePlaces(c, scope: scope, home: home, kind: nil, query: q, rankInterests: i, rankHiddenBase: h).map(\.id)
    }

    @Test func globalScopeMatchesTheReferenceInEveryInterestSet() throws {
        let c = try CatalogPerformanceTests.shared()
        for (name, i, h) in Self.interestCases {
            for q in Self.queries(for: name) {
                #expect(ids(c, .global, "US", q, i, h) == reference(c, .global, "US", q, i, h), "global [\(name)] '\(q)'")
            }
        }
    }

    @Test(arguments: ["US", "FR"])
    func homeScopeMatchesTheReferenceInEveryInterestSet(_ home: String) throws {
        let c = try CatalogPerformanceTests.shared()
        for (name, i, h) in Self.interestCases where name == "default" || name == "all, landmarks hidden" {
            for q in Self.queries(for: name) {
                #expect(ids(c, .home, home, q, i, h) == reference(c, .home, home, q, i, h), "home \(home) [\(name)] '\(q)'")
            }
        }
    }

    /// A query with 0 or 1 result would compare almost nothing: most queries must return several places in every interest case.
    @Test func everyQueryReturnsSeveralPlaces() throws {
        let c = try CatalogPerformanceTests.shared()
        for (name, i, h) in Self.interestCases {
            let qs = Self.queries(for: name).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            let weak = qs.filter { reference(c, .global, "US", $0, i, h).count < 2 }
            #expect(weak.count * 5 <= qs.count && weak.isEmpty, "[\(name)] queries with fewer than 2 results: \(weak)")
        }
    }

    /// Both sort paths are really exercised: the 13 prefixes run from thousands of matches down to a handful.
    @Test func theQueriesCoverBothSizesOfResultList() throws {
        let c = try CatalogPerformanceTests.shared()
        let sizes = Self.queries.map { reference(c, .global, "US", $0, [], []).count }
        #expect(sizes.contains { $0 >= 256 }, "no query with 256 or more matches: \(sizes)")
        #expect(sizes.contains { $0 > 0 && $0 < 256 }, "no query with fewer than 256 matches: \(sizes)")
        #expect(reference(c, .global, "US", "n", [], []).count >= 1_000, "a one-letter query is a large list")
    }

    /// Ties are present and resolved by the documented tail (popularity, then folded name, then id): a large list has equal-popularity
    /// neighbours in the same tier, and the actual order keeps the reference's.
    @Test func equalPopularityTiesAreOrderedByNameThenID() throws {
        let c = try CatalogPerformanceTests.shared()
        let got = c.places(in: .global, homeCountry: "US", kind: nil, query: "a")
        try #require(got.count >= 256)
        var ties = 0
        for (x, y) in zip(got, got.dropFirst()) where x.popularity == y.popularity && x.isFeatured == y.isFeatured {
            ties += 1
            let kx = Catalog.fold(x.name), ky = Catalog.fold(y.name)
            // Same popularity and flag: either a different tier (tier decides first) or the name/id tail decides.
            if kx == ky { #expect(x.id < y.id, "equal names, ids out of order: \(x.id) \(y.id)") }
        }
        #expect(ties >= 100, "tie pairs in the 'a' list: \(ties)")
        #expect(got.map(\.id) == reference(c, .global, "US", "a", [], []))
    }

    /// A film-only match (no name or region hit) lands in tier 5, after every name or region match, listed once.
    @Test func aFilmOnlyMatchIsRankedLastAndListedOnce() throws {
        let c = try CatalogPerformanceTests.shared()
        for q in ["game of thrones", "star wars", "skyfall", "lord of"] {
            let got = ids(c, .global, "US", q, [.filmLocations], [])
            #expect(Set(got).count == got.count, "duplicates for '\(q)'")
            #expect(got == reference(c, .global, "US", q, [.filmLocations], []), "'\(q)'")
        }
        // A film-only place (no name or region hit) sits after every place that hits by name or region.
        let needle = Catalog.fold("star")
        let star = c.places(in: .global, homeCountry: "US", kind: nil, query: "star", interests: [.filmLocations])
        func nameOrRegion(_ p: Place) -> Bool { Catalog.fold(p.name).contains(needle) || p.allRegions.contains { Catalog.fold($0).contains(needle) } }
        let hits = star.indices.filter { nameOrRegion(star[$0]) }, filmOnly = star.indices.filter { !nameOrRegion(star[$0]) }
        #expect(!hits.isEmpty && !filmOnly.isEmpty, "'star' has both name hits (\(hits.count)) and film-only places (\(filmOnly.count))")
        #expect((hits.last ?? -1) < (filmOnly.first ?? 0), "film-only places come last: last name hit \(hits.last ?? -1), first film-only \(filmOnly.first ?? -1)")
        let thrones = ids(c, .global, "US", "game of thrones", [.filmLocations], [])
        #expect(thrones.count >= 10, "game of thrones places: \(thrones.count)")
    }

    /// Same-result guarantee for the group variant and featuredOnly: the filtered lists are the reference list restricted the same way.
    @Test func featuredOnlyKeepsTheReferenceOrder() throws {
        let c = try CatalogPerformanceTests.shared()
        for q in ["a", "pari", "national park", "tokyo"] {
            let got = c.places(in: .global, homeCountry: "US", kind: nil, query: q, featuredOnly: true).map(\.id)
            let want = CatalogPerformanceTests.referencePlaces(c, scope: .global, home: "US", kind: nil, query: q, featuredOnly: true).map(\.id)
            #expect(got == want, "featuredOnly '\(q)'")
        }
    }

    // MARK: Synthetic catalogs (paths the real data never reaches)

    private struct Spec {
        var id: String, name: String
        var feat = false, pop = 10
        var interests: [String] = []
        var codes = ["US"]
        var films: [String] = []
        var region: String? = nil
        var json: String {
            let cc = codes.map { "\"\($0)\"" }.joined(separator: ",")
            let ints = interests.isEmpty ? "" : ",\"interests\":[\(interests.map { "\"\($0)\"" }.joined(separator: ","))]"
            let f = films.isEmpty ? "" : ",\"films\":[\(films.map { "\"\($0)\"" }.joined(separator: ","))]"
            let r = region.map { ",\"region\":\"\($0)\"" } ?? ""
            return """
            {"id":"\(id)","name":"\(name)","countryCodes":[\(cc)],"kind":"landmark","subtype":"x","biome":"city","latitude":10,"longitude":20,\
            "pop":\(pop),"rps_featured":\(feat)\(ints)\(f)\(r)}
            """
        }
    }

    private static func catalog(_ specs: [Spec]) throws -> Catalog {
        try TestFixtures.catalog(places: specs.map(\.json), profiles: ["US", "FR"].map {
            "{\"countryCode\":\"\($0)\",\"name\":\"\($0)\",\"regionalLabel\":\"Parks\",\"hasNationalParks\":true}"
        })
    }

    /// Every (scope, interest set) combination compared with the reference, for each query.
    private func expectEquivalent(_ c: Catalog, queries: [String], label: String,
                                  sets: [(Set<Interest>, Set<PlaceGroup>)] = [([], []), ([.castles], []), ([.filmLocations, .lighthouses], [.landmarks])],
                                  homes: [String] = ["US", "FR"], sourceLocation: SourceLocation = #_sourceLocation) {
        for (i, h) in sets {
            for q in queries {
                #expect(ids(c, .global, "US", q, i, h) == reference(c, .global, "US", q, i, h), "\(label) global \(i.count)/\(h.count) '\(q)'", sourceLocation: sourceLocation)
                for home in homes {
                    #expect(ids(c, .home, home, q, i, h) == reference(c, .home, home, q, i, h), "\(label) home \(home) \(i.count)/\(h.count) '\(q)'", sourceLocation: sourceLocation)
                }
            }
        }
    }

    /// (1) More than 2,048 distinct popularity values (12 rank bits or more: three radix passes with the copy-back) over 300 or more matches,
    /// with every tier present (1 prefix, 2 later word, 3 inside a word, 4 region only, 5 film only) and non-featured places shown by an
    /// interest, so the tier / counted bits above the popularity digits really order the list. (The real catalog has only a few hundred
    /// distinct popularity values, about 276, so it never reaches three passes; this synthetic case is the only coverage of that path.)
    @Test func manyDistinctPopularitiesRankLikeTheReference() throws {
        var rng = CatalogPerformanceTests.SeededGenerator(state: 11)
        let pops = (0..<3_600).map { $0 * 7 - 400 }.shuffled(using: &rng)   // 3,600 distinct values, some negative
        let specs = pops.enumerated().map { i, p -> Spec in
            var s = Spec(id: "p\(i)", name: "", feat: i % 3 == 0, pop: p, interests: i % 5 == 0 ? ["castles"] : [], codes: i % 2 == 0 ? ["US"] : ["FR"])
            switch i % 6 {
            case 0: s.name = "Alpha \(i % 97) Place"        // tier 1
            case 1: s.name = "Big Alpha \(i % 97)"          // tier 2
            case 2: s.name = "Zalpha \(i % 97)"             // tier 3 (inside a word)
            case 3: s.name = "Gulf \(i % 97)"; s.region = "Alpha Coast"      // tier 4 (region only)
            case 4: s.name = "Reel \(i % 97)"; s.films = ["The Alpha Film"]  // tier 5 (film only)
            default: s.name = "Alpha Beta \(i % 97)"; s.interests = ["castles", "filmLocations"]
            }
            return s
        }
        #expect(Set(specs.map(\.pop)).count > 2_048 && specs.count >= 300)
        let c = try Self.catalog(specs)
        #expect(ids(c, .global, "US", "alpha", [], []).count >= 300)
        expectEquivalent(c, queries: ["alpha", "alp", "a", "place", "97 pla", "film", "coast"], label: "distinct pops",
                         sets: [([], []), ([.castles], []), ([.filmLocations, .lighthouses], [.landmarks])])
    }

    /// (2) Seeded randomised catalogs: popularity negative and heavily duplicated, featured flag, interests, name / region / film matches.
    @Test(arguments: [255, 256, 257, 3_000])
    func randomisedCatalogsRankLikeTheReference(_ n: Int) throws {
        var rng = CatalogPerformanceTests.SeededGenerator(state: UInt64(n) &* 2_654_435_761)
        let words = ["Alba", "Banat", "Karst", "Dana", "Lake", "Harbor", "Pass", "Vale", "Marsa", "Zara"]
        let tags = ["castles", "lighthouses", "filmLocations"]
        let popPool = [-9, -9, -1, 0, 0, 0, 0, 3, 3, 3, 50, 50, 1_000_000]
        let specs = (0..<n).map { i -> Spec in
            let w1 = words.randomElement(using: &rng)!, w2 = words.randomElement(using: &rng)!
            var s = Spec(id: "r\(i)", name: "\(w1) \(w2) \(i % 31)")
            s.feat = Int.random(in: 0..<10, using: &rng) < 3
            s.pop = Int.random(in: 0..<4, using: &rng) == 0 ? Int.random(in: -500...500, using: &rng) : popPool.randomElement(using: &rng)!
            s.interests = tags.filter { _ in Int.random(in: 0..<6, using: &rng) == 0 }
            s.codes = Int.random(in: 0..<3, using: &rng) == 0 ? ["FR"] : ["US"]
            if Int.random(in: 0..<8, using: &rng) == 0 { s.films = ["Zed \(words.randomElement(using: &rng)!)"] }       // film-only (name has no "zed")
            if Int.random(in: 0..<8, using: &rng) == 0 { s.region = "Reg \(words.randomElement(using: &rng)!)" }         // region match too
            return s
        }
        let c = try Self.catalog(specs)
        expectEquivalent(c, queries: ["a", "al", "ana", "zed", "reg", "ban", "e 1", "zzz"], label: "random n=\(n)")
    }

    /// (3) Film-only places outside the bucket (Home FR) sit between in-bucket film-only places in position order.
    @Test func filmOnlyPlacesOutsideTheBucketAreSkippedCorrectly() throws {
        var specs: [Spec] = []
        for i in 0..<320 {
            // Names alternate US and FR in position order; every place has the film, none has "zed" in its name or region.
            specs.append(Spec(id: "f\(i)", name: "Name \(String(format: "%03d", i))", feat: i % 4 == 0, pop: i % 7, interests: ["filmLocations"],
                              codes: [i % 2 == 0 ? "FR" : "US"], films: ["Zed Film"]))
        }
        specs.append(Spec(id: "n0", name: "Zedburg", feat: true, pop: 9, codes: ["FR"]))   // a name match among the film-only ones
        let c = try Self.catalog(specs)
        expectEquivalent(c, queries: ["zed", "zed fi", "film", "name 1"], label: "film-only skip",
                         sets: [([], []), ([.filmLocations], [])])
        let home = ids(c, .home, "FR", "zed", [], [])
        #expect(home.count == 161 && home.first == "n0", "name match first, then the 160 film-only FR places: \(home.count) \(home.first ?? "")")
    }

    /// (4) All-equal popularity with a mix of featured and interest-shown places over more than 256 matches of the same tier:
    /// only the counted flag and the position (folded name, id) order them.
    @Test func equalPopularityWithMixedFlagsIsOrderedByPositionOnly() throws {
        var rng = CatalogPerformanceTests.SeededGenerator(state: 4)
        let specs = (0..<420).map { i -> Spec in
            Spec(id: "b\(i)", name: "Beta \(Int.random(in: 0..<40, using: &rng)) \(i % 13)", feat: i % 5 == 0, pop: 5,
                 interests: i % 3 == 0 ? ["castles"] : [])
        }
        let c = try Self.catalog(specs)
        // Search no longer ranks by the featured / interest-shown flag: the interest set does not change the order (no scores here: folded name, id).
        #expect(ids(c, .global, "US", "beta", [.castles], []) == ids(c, .global, "US", "beta", [], []), "the interest set does not change the order")
        expectEquivalent(c, queries: ["beta", "bet", "b"], label: "equal pop",
                         sets: [([], []), ([.castles], []), ([.castles], [.landmarks]), ([.lighthouses], [])])
    }

    /// (5) A single distinct popularity value (zero rank bits worth of work), negative and zero, with and without flags.
    @Test(arguments: [0, -7])
    func aSingleDistinctPopularityRanksLikeTheReference(_ pop: Int) throws {
        let specs = (0..<300).map { Spec(id: "s\($0)", name: "Gamma \(($0 * 37) % 100)", feat: $0 % 4 == 0, pop: pop) }
        let c = try Self.catalog(specs)
        expectEquivalent(c, queries: ["gamma", "amma", "ga", "7"], label: "single pop \(pop)")
    }

    /// (6) Tier edge cases: a needle that occurs twice in a name where only the later occurrence starts a word (tier 2 despite the earlier
    /// inside-a-word hit), a needle equal to a whole name, a needle longer than a name; alone and amid 300 filler names.
    @Test(arguments: [0, 300])
    func tierEdgeCasesRankLikeTheReference(_ filler: Int) throws {
        var specs = [
            Spec(id: "t1", name: "Ana"),                      // needle equal to the name (tier 1)
            Spec(id: "t2", name: "Xanadu Anabel"),            // inside a word first, a word start later (tier 2)
            Spec(id: "t3", name: "Banana Island"),            // only inside words (tier 3)
            Spec(id: "t4", name: "Anabelle Park", feat: true), // prefix (tier 1), longer than "ana"
            Spec(id: "t5", name: "An"),                       // shorter than the needle: no match
            Spec(id: "t6", name: "Sana-Ana"),                 // after a hyphen (tier 2)
            Spec(id: "t7", name: "Dante's Ana Cove", pop: 99),
            Spec(id: "t8", name: "Café Ana"),                 // multi-byte before the needle, later word start (tier 2)
            Spec(id: "t9", name: "Ångström-Ana"),             // multi-byte, hyphen word start (tier 2)
            Spec(id: "t10", name: "Zürichana"),               // inside a word after a multi-byte letter (tier 3)
        ]
        specs += (0..<filler).map { Spec(id: "q\($0)", name: "Qana \($0)", pop: $0 % 11) }   // "ana" inside a word
        let c = try Self.catalog(specs)
        expectEquivalent(c, queries: ["ana", "anabelle park", "anabelle park extra", "an", "a", "ana ", " ana", "ANA", "cafe ana", "café", "ångström", "angstrom-ana", "zurich", "ürich"], label: "tier edges (\(filler))",
                         sets: [([], [])])
        // No place has a score, so inside a tier the order is the folded name, then id (neither the featured flag nor popularity decides):
        // tier 1 "ana", "anabelle park"; tier 2 "angstrom-ana", "cafe ana", "dante's ana cove", "sana-ana", "xanadu anabel"; tier 3
        // "banana island", then the "qana" fillers, then "zurichana".
        let got = ids(c, .global, "US", "ana", [], [])
        #expect(Array(got.prefix(8)) == ["t1", "t4", "t9", "t8", "t7", "t6", "t2", "t3"], "\(Array(got.prefix(10)))")
        if filler == 0 { #expect(got == ["t1", "t4", "t9", "t8", "t7", "t6", "t2", "t3", "t10"], "\(got)") }
        #expect(!got.contains("t5"), "a name shorter than the needle does not match")
    }
}
