import Testing
import Foundation
@testable import RoampassCore

/// Places that lie in several first-level regions: `Place.regions`, `Place.allRegions`, and search over all of them.
struct CatalogMultiRegionTests {
    typealias F = TestFixtures

    /// Place JSON with optional `region` and `regions` keys.
    static func place(_ id: String, _ name: String, _ codes: [String] = ["US"], _ kind: String = "national",
                      region: String? = nil, regions: [String]? = nil) -> String {
        var extra = ""
        if let region { extra += ",\"region\":\"\(region)\"" }
        if let regions {
            extra += ",\"regions\":[" + regions.map { "\"\($0)\"" }.joined(separator: ",") + "]"
        }
        let cc = codes.map { "\"\($0)\"" }.joined(separator: ",")
        return """
        {"id":"\(id)","name":"\(name)","countryCodes":[\(cc)],"kind":"\(kind)","subtype":"x",\
        "biome":"forest","latitude":10,"longitude":20\(extra)}
        """
    }

    static func decoded(_ json: String) throws -> Place {
        try JSONDecoder().decode(Place.self, from: Data(json.utf8))
    }

    static func ids(_ ps: [Place]) -> [String] { ps.map(\.id) }

    static func search(_ c: Catalog, _ q: String, scope: Scope = .global, kind: PlaceKind? = nil) -> [Place] {
        c.places(in: scope, homeCountry: "US", kind: kind, query: q, enabled: Enabled.of())
    }

    // MARK: decoding

    @Test func decodesRegionsWhenPresent() throws {
        let p = try Self.decoded(Self.place("wd:1", "Yellowstone", region: "Wyoming",
                                            regions: ["Wyoming", "Idaho", "Montana"]))
        #expect(p.regions == ["Wyoming", "Idaho", "Montana"])
        #expect(p.region == "Wyoming")
    }

    @Test func regionsDefaultToEmptyWhenKeyAbsent() throws {
        let p = try Self.decoded(Self.place("wd:1", "Acadia", region: "Maine"))
        #expect(p.regions == [])
        #expect(p.region == "Maine")
    }

    @Test func oldCatalogWithoutRegionOrRegionsStillDecodes() throws {
        let c = try F.catalog(places: [F.place("wd:1", "A", ["US"], "national")])
        let p = try #require(c.place(id: "wd:1"))
        #expect(p.region == nil)
        #expect(p.regions == [])
        #expect(p.allRegions == [])
    }

    @Test func catalogDecodesPlacesWithAndWithoutRegionsTogether() throws {
        let c = try F.catalog(places: [
            Self.place("wd:1", "Multi", region: "Wyoming", regions: ["Wyoming", "Montana"]),
            Self.place("wd:2", "Single", region: "Maine"),
        ])
        #expect(c.place(id: "wd:1")?.regions == ["Wyoming", "Montana"])
        #expect(c.place(id: "wd:2")?.regions == [])
    }

    // MARK: round trip

    @Test func encodingOmitsRegionsKeyWhenEmpty() throws {
        let p = try Self.decoded(Self.place("wd:1", "Acadia", region: "Maine"))
        let obj = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(p)) as? [String: Any])
        #expect(obj["regions"] == nil)
        #expect(obj["region"] as? String == "Maine")
    }

    @Test func encodingWritesRegionsKeyWhenTwoOrMore() throws {
        let p = try Self.decoded(Self.place("wd:1", "Yellowstone", region: "Wyoming",
                                            regions: ["Wyoming", "Idaho", "Montana"]))
        let obj = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(p)) as? [String: Any])
        #expect(obj["regions"] as? [String] == ["Wyoming", "Idaho", "Montana"])
        #expect(obj["region"] as? String == "Wyoming")
    }

    @Test func roundTripPreservesRegions() throws {
        let p = try Self.decoded(Self.place("wd:1", "Yellowstone", region: "Wyoming",
                                            regions: ["Wyoming", "Idaho", "Montana"]))
        let back = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(p))
        #expect(back == p)
        #expect(back.regions == ["Wyoming", "Idaho", "Montana"])
    }

    @Test func roundTripOfSingleRegionPlaceKeepsRegionsEmpty() throws {
        let p = try Self.decoded(Self.place("wd:1", "Acadia", region: "Maine"))
        let back = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(p))
        #expect(back == p)
        #expect(back.regions == [])
    }

    // MARK: allRegions

    @Test func allRegionsIsRegionsWhenPresent() throws {
        let p = try Self.decoded(Self.place("wd:1", "Y", region: "Wyoming", regions: ["Wyoming", "Idaho", "Montana"]))
        #expect(p.allRegions == ["Wyoming", "Idaho", "Montana"])
    }

    @Test func allRegionsFallsBackToSingleRegion() throws {
        let p = try Self.decoded(Self.place("wd:1", "Acadia", region: "Maine"))
        #expect(p.allRegions == ["Maine"])
    }

    @Test func allRegionsIsEmptyWithoutAnyRegion() throws {
        let p = try Self.decoded(Self.place("wd:1", "Nowhere"))
        #expect(p.allRegions == [])
    }

    @Test func allRegionsIgnoresRegionWhenRegionsPresent() throws {
        // `regions` wins as a whole; `region` is not appended or reordered.
        let p = try Self.decoded(Self.place("wd:1", "Y", region: "Wyoming", regions: ["Wyoming", "Montana"]))
        #expect(p.allRegions == ["Wyoming", "Montana"])
    }

    // MARK: search

    static func searchCatalog() throws -> Catalog {
        try F.catalog(places: [
            place("wd:y", "Yellowstone", region: "Wyoming", regions: ["Wyoming", "Idaho", "Montana"]),
            place("wd:g", "Glacier", region: "Montana"),
            place("wd:a", "Acadia", region: "Maine"),
            place("wd:s", "Great Smoky", region: "Tennessee", regions: ["Tennessee", "North Carolina"]),
            place("wd:z", "Zürich Gate", ["CH"], "landmark", region: "Zürich", regions: ["Zürich", "Thurgau"]),
            place("wd:n", "NoRegion"),
        ])
    }

    @Test func searchFindsPlaceBySecondRegion() throws {
        let c = try Self.searchCatalog()
        #expect(Self.ids(Self.search(c, "idaho")) == ["wd:y"])
    }

    @Test func searchFindsPlaceByThirdRegion() throws {
        let c = try Self.searchCatalog()
        // Glacier (primary Montana) and Yellowstone (third region Montana), sorted by folded name.
        #expect(Self.ids(Self.search(c, "montana")) == ["wd:g", "wd:y"])
    }

    @Test func searchByPrimaryRegionStillWorks() throws {
        let c = try Self.searchCatalog()
        #expect(Self.ids(Self.search(c, "wyoming")) == ["wd:y"])
    }

    @Test func searchByRegionIsCaseInsensitive() throws {
        let c = try Self.searchCatalog()
        #expect(Self.ids(Self.search(c, "IDAHO")) == ["wd:y"])
        #expect(Self.ids(Self.search(c, "North CAROLINA")) == ["wd:s"])
    }

    @Test func searchByRegionIsDiacriticInsensitive() throws {
        let c = try Self.searchCatalog()
        // Second region with a diacritic-free query, and a diacritic query on an ASCII second region.
        #expect(Self.ids(Self.search(c, "thurgau")) == ["wd:z"])
        #expect(Self.ids(Self.search(c, "zurich")).contains("wd:z"))
        let d = try F.catalog(places: [
            Self.place("wd:q", "Border Park", region: "Alpha", regions: ["Alpha", "Québec"]),
        ])
        #expect(Self.ids(Self.search(d, "quebec")) == ["wd:q"])
        #expect(Self.ids(Self.search(d, "québec")) == ["wd:q"])
    }

    @Test func searchMatchesPartOfASecondRegionName() throws {
        let c = try Self.searchCatalog()
        #expect(Self.ids(Self.search(c, "carol")) == ["wd:s"])
    }

    @Test func placeWithRegionsDoesNotMatchRegionItDoesNotHave() throws {
        let c = try Self.searchCatalog()
        #expect(Self.search(c, "maine").map(\.id) == ["wd:a"])
        #expect(!Self.ids(Self.search(c, "tennessee")).contains("wd:y"))
        #expect(!Self.ids(Self.search(c, "wyoming")).contains("wd:s"))
        #expect(Self.search(c, "utah").isEmpty)
    }

    @Test func searchStillMatchesName() throws {
        let c = try Self.searchCatalog()
        #expect(Self.ids(Self.search(c, "yellow")) == ["wd:y"])
    }

    @Test func nameOrAnyRegionMatchIsNotDuplicated() throws {
        // Query hits the name and two regions of the same place: it appears once.
        let c = try F.catalog(places: [
            Self.place("wd:1", "Dakota Park", region: "North Dakota", regions: ["North Dakota", "South Dakota"]),
        ])
        #expect(Self.ids(Self.search(c, "dakota")) == ["wd:1"])
    }

    @Test func regionSearchRespectsScopeKindAndRetired() throws {
        let c = try F.catalog(places: [
            Self.place("wd:us", "US Multi", ["US"], "national", region: "Alpha", regions: ["Alpha", "Beta"]),
            Self.place("wd:ca", "CA Multi", ["CA"], "national", region: "Alpha", regions: ["Alpha", "Beta"]),
            Self.place("wd:rg", "US Regional", ["US"], "regional", region: "Alpha", regions: ["Alpha", "Beta"]),
            F.place("wd:rt", "Retired Multi", ["US"], "national", retired: true),
        ])
        #expect(Self.ids(Self.search(c, "beta", scope: .home)) == ["wd:us", "wd:rg"])
        #expect(Self.ids(Self.search(c, "beta", scope: .global)) == ["wd:ca", "wd:us", "wd:rg"])
        #expect(Self.ids(Self.search(c, "beta", scope: .home, kind: .national)) == ["wd:us"])
        let retired = try F.catalog(places: [
            Self.place("wd:r", "Gone", region: "Alpha", regions: ["Alpha", "Beta"])
                .replacingOccurrences(of: "\"latitude\"", with: "\"retired\":true,\"latitude\""),
        ])
        #expect(Self.search(retired, "beta").isEmpty)
    }

    // MARK: ordering and unrelated behavior

    @Test func searchOrderIsFoldedNameThenIDRegardlessOfMatchedRegion() throws {
        let c = try F.catalog(places: [
            Self.place("wd:3", "Bravo", region: "Zed", regions: ["Zed", "Shared"]),
            Self.place("wd:2", "alpha", region: "Shared"),
            Self.place("wd:5", "Same", region: "Other", regions: ["Other", "Shared"]),
            Self.place("wd:4", "Same", region: "Shared"),
            Self.place("wd:1", "Charlie", region: "Shared", regions: ["Shared", "Zed"]),
        ])
        #expect(Self.ids(Self.search(c, "shared")) == ["wd:2", "wd:3", "wd:1", "wd:4", "wd:5"])
    }

    @Test func emptyQueryReturnsAllInScopeUnchangedByRegions() throws {
        let c = try Self.searchCatalog()
        #expect(Self.ids(Self.search(c, "")) == ["wd:a", "wd:g", "wd:s", "wd:n", "wd:y", "wd:z"])
    }

    @Test func popularIgnoresRegionsAndPopularity() throws {
        let c = try F.catalog(places: [
            Self.place("wd:1", "Multi", region: "Alpha", regions: ["Alpha", "Beta"])
                .replacingOccurrences(of: "\"latitude\"", with: "\"pop\":5,\"latitude\""),
            Self.place("wd:2", "Single", region: "Alpha")
                .replacingOccurrences(of: "\"latitude\"", with: "\"pop\":9,\"latitude\""),
        ])
        let got = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of())
        #expect(Self.ids(got) == ["wd:1", "wd:2"], "nothing is rated: folded name (Multi, Single); the higher popularity of Single does not rank")
    }
}

/// Validates `regions` in the BUNDLED catalog.json. Red until the catalog is regenerated.
struct CatalogMultiRegionDataTests {
    static func load() throws -> Catalog { try CatalogDataTests.load() }

    static func named(_ c: Catalog, _ name: String) throws -> Place {
        try #require(c.places.first { $0.name == name && !$0.retired && $0.countryCodes.contains("US") })
    }

    static func isQID(_ s: String) -> Bool {
        s.range(of: "^Q[0-9]+$", options: .regularExpression) != nil
    }

    @Test func yellowstoneListsWyomingMontanaAndIdaho() throws {
        let p = try Self.named(try Self.load(), "Yellowstone National Park")
        #expect(Set(p.regions) == ["Wyoming", "Montana", "Idaho"], "regions: \(p.regions)")
        #expect(p.regions.count == 3)
        #expect(p.regions.first == p.region, "region \(String(describing: p.region)) vs regions \(p.regions)")
    }

    @Test func greatSmokyMountainsListsTennesseeAndNorthCarolina() throws {
        let p = try Self.named(try Self.load(), "Great Smoky Mountains National Park")
        #expect(p.regions.contains("Tennessee"), "regions: \(p.regions)")
        #expect(p.regions.contains("North Carolina"), "regions: \(p.regions)")
        #expect(p.regions.first == p.region)
    }

    @Test func atLeastFortyPlacesHaveRegions() throws {
        let c = try Self.load()
        let n = c.places.filter { !$0.regions.isEmpty }.count
        #expect(n >= 40, "places with regions: \(n)")
    }

    @Test func everyRegionsArrayFollowsTheRules() throws {
        let c = try Self.load()
        var problems: [String] = []
        for p in c.places where !p.regions.isEmpty {
            let r = p.regions
            // Owner decision 2026-12-23 (catalog-final-20261223): Mount Kazbek is Georgian only, its single region is
            // Mtskheta-Mtianeti. The 2...6 count rule stays for every other place.
            if p.id == "wd:Q207680" {
                if r != ["Mtskheta-Mtianeti"] || p.region != "Mtskheta-Mtianeti" { problems.append("\(p.id) regions \(r), region \(p.region ?? "nil")") }
                continue
            }
            if !(2...6).contains(r.count) { problems.append("\(p.id) count \(r.count)") }
            if r.first != p.region { problems.append("\(p.id) first \(r.first ?? "-") != region \(p.region ?? "nil")") }
            if Set(r).count != r.count { problems.append("\(p.id) duplicates \(r)") }
            let rest = Array(r.dropFirst())
            if rest != rest.sorted(by: { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }) &&
                rest != rest.sorted() {
                problems.append("\(p.id) rest not sorted \(rest)")
            }
            for s in r {
                if s != s.trimmingCharacters(in: .whitespacesAndNewlines) { problems.append("\(p.id) untrimmed '\(s)'") }
                if s.isEmpty { problems.append("\(p.id) empty entry") }
                if s.count > 60 { problems.append("\(p.id) too long '\(s)'") }
                if Self.isQID(s) { problems.append("\(p.id) Q-id '\(s)'") }
            }
        }
        #expect(problems.isEmpty, "\(problems.prefix(20))")
    }

    @Test func primaryRegionStaysFirstEntryOfRegions() throws {
        let c = try Self.load()
        let bad = c.places.filter { !$0.regions.isEmpty && $0.regions[0] != $0.region }.map(\.id)
        #expect(bad.isEmpty, "\(bad.prefix(20))")
    }

    @Test func singleRegionPlacesKeepAllRegionsEqualToRegion() throws {
        let c = try Self.load()
        let single = c.places.filter { $0.regions.isEmpty }
        let bad = single.filter { p in p.allRegions != (p.region.map { [$0] } ?? []) }.map(\.id)
        #expect(bad.isEmpty, "\(bad.prefix(20))")
        #expect(single.count > 1000)
    }

    @Test func searchingMontanaGloballyFindsYellowstone() throws {
        let c = try Self.load()
        let hits = c.places(in: .global, homeCountry: "US", kind: nil, query: "montana", enabled: Enabled.of())
        #expect(hits.contains { $0.name == "Yellowstone National Park" })
    }

    @Test func searchingIdahoAndWyomingFindsYellowstone() throws {
        let c = try Self.load()
        for q in ["idaho", "wyoming", "IDAHO"] {
            let hits = c.places(in: .global, homeCountry: "US", kind: nil, query: q, enabled: Enabled.of())
            #expect(hits.contains { $0.name == "Yellowstone National Park" }, "query \(q)")
        }
    }
}
