import Testing
import Foundation
@testable import RoampassCore

/// Region / popularity decoding, `Catalog.popular` and region search, on small in-memory catalogs.
struct CatalogRegionTests {
    typealias F = TestFixtures

    /// Place JSON with optional `region` and `pop` keys.
    static func place(_ id: String, _ name: String, _ codes: [String] = ["US"], _ kind: String = "national",
                      region: String? = nil, pop: Int? = nil, retired: Bool? = nil) -> String {
        var extra = ""
        if let region { extra += ",\"region\":\"\(region)\"" }
        if let pop { extra += ",\"pop\":\(pop)" }
        if let retired { extra += ",\"retired\":\(retired)" }
        let cc = codes.map { "\"\($0)\"" }.joined(separator: ",")
        return """
        {"id":"\(id)","name":"\(name)","countryCodes":[\(cc)],"kind":"\(kind)","subtype":"x",\
        "biome":"forest","latitude":10,"longitude":20\(extra)}
        """
    }

    static func ids(_ ps: [Place]) -> [String] { ps.map(\.id) }

    // MARK: decoding

    @Test func decodesRegionAndPopularityWhenPresent() throws {
        let c = try F.catalog(places: [Self.place("wd:1", "Acadia", region: "Maine", pop: 120)])
        let p = try #require(c.place(id: "wd:1"))
        #expect(p.region == "Maine")
        #expect(p.popularity == 120)
    }

    @Test func decodesOldCatalogWithoutRegionAndPopularity() throws {
        let c = try F.catalog(places: [F.place("wd:1", "A", ["US"], "national")])
        let p = try #require(c.place(id: "wd:1"))
        #expect(p.region == nil)
        #expect(p.popularity == 0)
        #expect(p.name == "A")
    }

    @Test func regionAndPopularityAreIndependent() throws {
        let c = try F.catalog(places: [
            Self.place("wd:1", "OnlyRegion", region: "Alberta"),
            Self.place("wd:2", "OnlyPop", pop: 7),
        ])
        #expect(c.place(id: "wd:1")?.region == "Alberta")
        #expect(c.place(id: "wd:1")?.popularity == 0)
        #expect(c.place(id: "wd:2")?.region == nil)
        #expect(c.place(id: "wd:2")?.popularity == 7)
    }

    @Test func roundTripPreservesRegionAndPopularityUnderCatalogKeys() throws {
        let c = try F.catalog(places: [Self.place("wd:1", "Banff", ["CA"], region: "Alberta", pop: 55)])
        let p = try #require(c.place(id: "wd:1"))
        let data = try JSONEncoder().encode(p)
        let obj = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(obj["region"] as? String == "Alberta")
        #expect(obj["pop"] as? Int == 55)
        let back = try JSONDecoder().decode(Place.self, from: data)
        #expect(back == p)
        #expect(back.region == "Alberta")
        #expect(back.popularity == 55)
    }

    @Test func roundTripOfPlaceWithoutRegionKeepsItNil() throws {
        let c = try F.catalog(places: [F.place("wd:1", "A", ["US"], "national")])
        let p = try #require(c.place(id: "wd:1"))
        let back = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(p))
        #expect(back == p)
        #expect(back.region == nil)
        #expect(back.popularity == 0)
    }

    // MARK: popular

    /// US: A(50) B(50) C(10) D(0 absent) E(retired, 999); regional R(80); CH landmark L(70); AQ protected Q(60).
    static func popularCatalog() throws -> Catalog {
        try F.catalog(places: [
            place("wd:c", "Cedar", pop: 10),
            place("wd:b", "Birch", pop: 50),
            place("wd:a", "Alder", pop: 50),
            place("wd:d", "Dune"),
            place("wd:e", "Elm", pop: 999, retired: true),
            place("wd:r", "Redwood State Park", ["US"], "regional", pop: 80),
            place("wd:l", "Lake Zürich", ["CH"], "landmark", pop: 70),
            place("wd:q", "Ice Reserve", ["AQ"], "protected", pop: 60),
        ])
    }

    @Test func popularOrdersByFoldedNameWhenNothingIsRatedGlobal() throws {
        let c = try Self.popularCatalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 100, excluding: [], enabled: Enabled.of())
        #expect(Self.ids(r) == ["wd:a", "wd:b", "wd:c", "wd:d", "wd:q", "wd:l", "wd:r"], "folded names: Alder, Birch, Cedar, Dune, Ice, Lake, Redwood; popularity does not rank")
    }

    @Test func popularTieBreaksByFoldedNameThenID() throws {
        let c = try F.catalog(places: [
            Self.place("wd:3", "Zeta", pop: 5),
            Self.place("wd:2", "émile", pop: 5),
            Self.place("wd:1", "Emile", pop: 5),
            Self.place("wd:0", "Alpha", pop: 5),
        ])
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of())
        // "Alpha" < "emile" == "Emile" (tie broken by id) < "Zeta"
        #expect(Self.ids(r) == ["wd:0", "wd:1", "wd:2", "wd:3"])
    }

    @Test func popularPlacesWithoutARatingAreSortedByNameWhateverTheirPopularity() throws {
        let c = try F.catalog(places: [
            Self.place("wd:1", "Zed"),
            Self.place("wd:2", "Abe"),
            Self.place("wd:3", "Mid", pop: 1),
        ])
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of())
        #expect(Self.ids(r) == ["wd:2", "wd:3", "wd:1"], "Abe, Mid, Zed")
    }

    @Test func popularLimitZeroIsEmpty() throws {
        let c = try Self.popularCatalog()
        #expect(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 0, excluding: [], enabled: Enabled.of()).isEmpty)
    }

    @Test func popularLimitOneReturnsTheFirstOfTheOrder() throws {
        let c = try Self.popularCatalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 1, excluding: [], enabled: Enabled.of())
        #expect(Self.ids(r) == ["wd:a"])
    }

    @Test func popularLimitIsAPrefixOfTheFullOrder() throws {
        let c = try Self.popularCatalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 3, excluding: [], enabled: Enabled.of())
        #expect(Self.ids(r) == ["wd:a", "wd:b", "wd:c"])
    }

    @Test func popularLimitOverCountReturnsAllNonRetired() throws {
        let c = try Self.popularCatalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10_000, excluding: [], enabled: Enabled.of())
        #expect(r.count == 7)
    }

    @Test func popularExcludesRetiredPlaces() throws {
        let c = try Self.popularCatalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 100, excluding: [], enabled: Enabled.of())
        #expect(!Self.ids(r).contains("wd:e"))
    }

    @Test func popularSkipsExcludedIDsAndStillFillsTheLimit() throws {
        let c = try Self.popularCatalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 3, excluding: ["wd:r", "wd:q"], enabled: Enabled.of())
        #expect(Self.ids(r) == ["wd:a", "wd:b", "wd:c"])
    }

    @Test func popularExcludingEverythingIsEmpty() throws {
        let c = try Self.popularCatalog()
        let all = Set(c.places.map(\.id))
        #expect(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: all, enabled: Enabled.of()).isEmpty)
    }

    @Test func popularExcludingUnknownIDsChangesNothing() throws {
        let c = try Self.popularCatalog()
        let a = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 100, excluding: [], enabled: Enabled.of())
        let b = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 100, excluding: ["wd:nope"], enabled: Enabled.of())
        #expect(a == b)
    }

    @Test func popularHomeScopeKeepsOnlyHomeCountry() throws {
        let c = try Self.popularCatalog()
        let r = c.popular(in: .home, homeCountry: "US", kind: nil, limit: 100, excluding: [], enabled: Enabled.of())
        #expect(Self.ids(r) == ["wd:a", "wd:b", "wd:c", "wd:d", "wd:r"])
        let ch = c.popular(in: .home, homeCountry: "CH", kind: nil, limit: 100, excluding: [], enabled: Enabled.of())
        #expect(Self.ids(ch) == ["wd:l"])
    }

    @Test func popularHomeScopeMatchesSharedCountryPlaces() throws {
        let c = try F.catalog(places: [Self.place("wd:1", "Mont Blanc", ["CH", "FR"], "landmark", pop: 9)])
        #expect(Self.ids(c.popular(in: .home, homeCountry: "FR", kind: nil, limit: 5, excluding: [], enabled: Enabled.of())) == ["wd:1"])
        #expect(Self.ids(c.popular(in: .home, homeCountry: "CH", kind: nil, limit: 5, excluding: [], enabled: Enabled.of())) == ["wd:1"])
        #expect(c.popular(in: .home, homeCountry: "US", kind: nil, limit: 5, excluding: [], enabled: Enabled.of()).isEmpty)
    }

    @Test func popularKindFilterRestrictsKind() throws {
        let c = try Self.popularCatalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: .national, limit: 100, excluding: [], enabled: Enabled.of())
        #expect(Self.ids(r) == ["wd:a", "wd:b", "wd:c", "wd:d"])
        let l = c.popular(in: .global, homeCountry: "US", kind: .landmark, limit: 100, excluding: [], enabled: Enabled.of())
        #expect(Self.ids(l) == ["wd:l"])
    }

    @Test func popularHomeAndKindCombine() throws {
        let c = try Self.popularCatalog()
        let r = c.popular(in: .home, homeCountry: "US", kind: .regional, limit: 100, excluding: [], enabled: Enabled.of())
        #expect(Self.ids(r) == ["wd:r"])
        #expect(c.popular(in: .home, homeCountry: "US", kind: .landmark, limit: 100, excluding: [], enabled: Enabled.of()).isEmpty)
    }

    @Test func popularOnEmptyCatalogIsEmpty() throws {
        let c = try F.catalog(places: [], profiles: [])
        #expect(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 5, excluding: [], enabled: Enabled.of()).isEmpty)
    }

    // MARK: search by region

    static func regionCatalog() throws -> Catalog {
        try F.catalog(places: [
            place("wd:1", "Zion", region: "Utah", pop: 1),
            place("wd:2", "Acadia", region: "Maine"),
            place("wd:3", "Baxter State Park", ["US"], "regional", region: "Maine"),
            place("wd:4", "Maine Coast Heritage", ["US"], "protected", region: "Massachusetts"),
            place("wd:5", "Zürich Old Town", ["CH"], "landmark", region: "Canton of Zürich"),
            place("wd:6", "Uetliberg", ["CH"], "landmark", region: "Zürich"),
            place("wd:7", "Old Maine", ["US"], "national", region: "Maine", retired: true),
            place("wd:8", "Banff", ["CA"], "national", region: "Alberta"),
        ])
    }

    @Test func queryMatchesRegion() throws {
        let c = try Self.regionCatalog()
        let r = c.places(in: .global, homeCountry: "US", kind: nil, query: "Alberta", enabled: Enabled.of())
        #expect(Self.ids(r) == ["wd:8"])
    }

    @Test func queryRegionIsCaseInsensitive() throws {
        let c = try Self.regionCatalog()
        for q in ["maine", "MAINE", "MaInE", "  maine  "] {
            let r = c.places(in: .global, homeCountry: "US", kind: nil, query: q, enabled: Enabled.of())
            // wd:4 matches by name (ranked first); wd:2 and wd:3 only by region (then by popularity and name).
            #expect(Self.ids(r) == ["wd:4", "wd:2", "wd:3"], "query \(q)")
        }
    }

    @Test func queryRegionIsDiacriticInsensitive() throws {
        let c = try Self.regionCatalog()
        let r = c.places(in: .global, homeCountry: "US", kind: nil, query: "zurich", enabled: Enabled.of())
        #expect(Self.ids(r) == ["wd:5", "wd:6"]) // name match (Zürich Old Town) before the region-only match (Uetliberg)
        let r2 = c.places(in: .global, homeCountry: "US", kind: nil, query: "zürich", enabled: Enabled.of())
        #expect(Self.ids(r2) == ["wd:5", "wd:6"])
    }

    @Test func queryMatchesRegionOfPlaceWhoseNameDoesNotMatch() throws {
        let c = try Self.regionCatalog()
        let r = c.places(in: .global, homeCountry: "US", kind: nil, query: "utah", enabled: Enabled.of())
        #expect(Self.ids(r) == ["wd:1"])
    }

    @Test func queryNameOnlyMatchStillWorksWithoutRegion() throws {
        let c = try F.catalog(places: [
            Self.place("wd:1", "Yosemite"),
            Self.place("wd:2", "Arches", region: "Utah"),
        ])
        #expect(Self.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "yose", enabled: Enabled.of())) == ["wd:1"])
        #expect(Self.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "arch", enabled: Enabled.of())) == ["wd:2"])
    }

    @Test func queryMatchesNameOrRegionAndResultsStaySortedByName() throws {
        let c = try Self.regionCatalog()
        // name matches wd:4 ("Maine Coast Heritage") and wd:7 retired; region matches wd:2, wd:3, wd:4.
        let r = c.places(in: .global, homeCountry: "US", kind: nil, query: "maine", enabled: Enabled.of())
        // Name match first (Maine Coast Heritage), then the region-only matches by popularity, then name.
        #expect(Self.ids(r) == ["wd:4", "wd:2", "wd:3"])
        #expect(r.dropFirst().map(\.name) == r.dropFirst().map(\.name).sorted { Catalog.fold($0) < Catalog.fold($1) })
    }

    @Test func queryRegionDoesNotReturnRetiredPlaces() throws {
        let c = try Self.regionCatalog()
        let r = c.places(in: .global, homeCountry: "US", kind: nil, query: "maine", enabled: Enabled.of())
        #expect(!Self.ids(r).contains("wd:7"))
    }

    @Test func queryRegionHonorsScopeAndKind() throws {
        let c = try Self.regionCatalog()
        let home = c.places(in: .home, homeCountry: "CH", kind: nil, query: "zurich", enabled: Enabled.of())
        #expect(Self.ids(home) == ["wd:5", "wd:6"])
        let us = c.places(in: .home, homeCountry: "US", kind: nil, query: "zurich", enabled: Enabled.of())
        #expect(us.isEmpty)
        let kind = c.places(in: .global, homeCountry: "US", kind: .regional, query: "maine", enabled: Enabled.of())
        #expect(Self.ids(kind) == ["wd:3"])
    }

    @Test func queryNotMatchingNameOrRegionReturnsNothing() throws {
        let c = try Self.regionCatalog()
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "atlantis", enabled: Enabled.of()).isEmpty)
    }

    @Test func emptyQueryStillReturnsAllNonRetiredSortedByNameWithRegions() throws {
        let c = try Self.regionCatalog()
        let r = c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())
        #expect(r.count == 7)
        #expect(r.map(\.name) == r.map(\.name).sorted { Catalog.fold($0) < Catalog.fold($1) })
    }

    @Test func regionIsNotMatchedAsPartOfOtherFields() throws {
        // "forest" is the biome and "x" the subtype of every fixture place; neither may match.
        let c = try Self.regionCatalog()
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "forest", enabled: Enabled.of()).isEmpty)
    }
}
