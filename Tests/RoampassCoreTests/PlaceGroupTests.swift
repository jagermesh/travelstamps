import Testing
import Foundation
@testable import RoampassCore

enum GroupFixture {
    static func place(_ id: String, _ name: String, _ codes: [String], _ kind: String, _ subtype: String,
                      feat: Bool = true, retired: Bool = false) -> String {
        let c = codes.map { "\"\($0)\"" }.joined(separator: ",")
        let extra = (feat ? "" : ",\"rps_featured\":false") + (retired ? ",\"retired\":true" : "")
        return "{\"id\":\"\(id)\",\"name\":\"\(name)\",\"countryCodes\":[\(c)],\"kind\":\"\(kind)\","
            + "\"subtype\":\"\(subtype)\",\"biome\":\"forest\",\"latitude\":10,\"longitude\":20\(extra)}"
    }

    static func single(_ kind: String, _ subtype: String) throws -> Place {
        let c = try TestFixtures.catalog(places: [place("wd:1", "X", ["US"], kind, subtype)])
        return try #require(c.places.first)
    }

    /// US: n1 national, n2 national (not featured), r1 regional "castle", p1 protected, wh1 world heritage,
    /// h1 castle, h2 gate (not featured), l1 tower, gone lighthouse (retired). CH/FR: mb with a leftover world_heritage subtype (a Landmark).
    /// CH: c1 mosque.
    static func mixed() throws -> Catalog {
        try TestFixtures.catalog(places: [
            place("n1", "Alpha National", ["US"], "national", "national_park"),
            place("n2", "Beta National", ["US"], "national", "national_park", feat: false),
            place("r1", "Castle State Park", ["US"], "regional", "castle"),
            place("p1", "Reserve", ["US"], "protected", "nature_reserve"),
            place("wh1", "Heritage One", ["US"], "landmark", "world_heritage"),
            place("h1", "Old Castle", ["US"], "landmark", "castle"),
            place("h2", "Old Gate", ["US"], "landmark", "gate", feat: false),
            place("l1", "Tall Tower", ["US"], "landmark", "tower"),
            place("gone", "Gone Lighthouse", ["US"], "landmark", "lighthouse", retired: true),
            place("mb", "Mont Blanc", ["CH", "FR"], "landmark", "world_heritage"),
            place("c1", "Blue Mosque", ["CH"], "landmark", "mosque"),
        ])
    }

    static func visit(_ id: String) -> Visit {
        Visit(id: UUID(), placeID: id, visitedAt: nil, note: "", inscription: "", stampSeed: 1,
              createdAt: Date(timeIntervalSince1970: 0), updatedAt: Date(timeIntervalSince1970: 0))
    }

    static func ids(_ ps: [Place]) -> [String] { ps.map(\.id) }
}

struct PlaceGroupMappingTests {
    @Test func casesAndRawValuesAreStable() {
        #expect(Category.allCases.map(\.rawValue)
                == ["nationalParks", "stateAndRegionalParks", "natureReserves", "historicSites", "landmarks",
                    "lighthouses", "castles", "mountains", "diveSites", "caves", "capitals", "cities",
                    "beaches", "skiResorts", "sacredPlaces", "airports", "entertainmentParks", "zoosAndGardens", "museums", "lakes", "waterfalls", "unesco", "filmLocations", "regionalCities"])
        #expect(Category.kindDerived.map(\.rawValue)
                == ["nationalParks", "stateAndRegionalParks", "natureReserves", "historicSites", "landmarks"])
        // World Heritage is no base group any more: UNESCO is a collection (the unesco interest group).
        #expect(Category(rawValue: "worldHeritage") == nil && Category(rawValue: "unesco") == .unesco)
        #expect(Category(rawValue: "WorldHeritage") == nil)
        let data = try? JSONEncoder().encode(Category.historicSites)
        #expect(data.flatMap { String(data: $0, encoding: .utf8) } == "\"historicSites\"")
    }

    @Test func caseOrderIsFixed() {
        #expect(Category.allCases == [.nationalParks, .stateAndRegionalParks, .natureReserves,
                                        .historicSites, .landmarks, .lighthouses, .castles, .mountains, .diveSites, .caves, .capitals, .cities,
                                        .beaches, .skiResorts, .sacredPlaces, .airports, .entertainmentParks, .zoosAndGardens, .museums, .lakes, .waterfalls, .unesco, .filmLocations, .regionalCities])
        #expect(Category.allCases.prefix(5).elementsEqual(Category.kindDerived))
    }

    @Test(arguments: ["archaeological_site", "castle", "temple", "mosque", "cathedral", "basilica", "gate", "historic_town"])
    func historicLandmarkSubtypesMapToHistoricSites(_ subtype: String) throws {
        #expect(try GroupFixture.single("landmark", subtype).kindCategory == .historicSites)
    }

    @Test(arguments: ["monument", "bridge", "landmark", "tower", "skyscraper", "lighthouse", "waterfall",
                      "tourist_attraction", "", "something_new", "Castle", "castle ", "world-heritage", "world_heritage",
                      "cultural_landscape", "industrial_heritage", "Historic_town"])
    func otherLandmarkSubtypesMapToLandmarks(_ subtype: String) throws {
        #expect(try GroupFixture.single("landmark", subtype).kindCategory == .landmarks, "subtype '\(subtype)'")
    }

    @Test func aLeftoverWorldHeritageSubtypeFallsIntoLandmarks() throws {
        #expect(try GroupFixture.single("landmark", "world_heritage").kindCategory == .landmarks)
    }

    @Test(arguments: ["national_park", "", "castle", "world_heritage", "lighthouse", "unknown"])
    func nationalKindIsAlwaysNationalParks(_ subtype: String) throws {
        #expect(try GroupFixture.single("national", subtype).kindCategory == .nationalParks)
    }

    @Test(arguments: ["state_park", "", "castle", "world_heritage", "gate", "tower", "unknown"])
    func regionalKindWinsOverLandmarkLookingSubtypes(_ subtype: String) throws {
        #expect(try GroupFixture.single("regional", subtype).kindCategory == .stateAndRegionalParks)
    }

    @Test(arguments: ["nature_reserve", "", "castle", "world_heritage", "mosque", "unknown"])
    func protectedKindIsAlwaysNatureReserves(_ subtype: String) throws {
        #expect(try GroupFixture.single("protected", subtype).kindCategory == .natureReserves)
    }
}

struct PlaceGroupQueryTests {
    typealias G = GroupFixture

    @Test func homeScopeKeepsOnlyHomeCountryPlacesOfTheGroup() throws {
        let c = try G.mixed()
        #expect(Set(G.ids(c.places(in: .home, homeCountry: "US", group: .nationalParks, query: "", enabled: Enabled.of()))) == ["n1", "n2"])
        #expect(G.ids(c.places(in: .home, homeCountry: "US", group: .stateAndRegionalParks, query: "", enabled: Enabled.of())) == ["r1"])
        #expect(G.ids(c.places(in: .home, homeCountry: "US", group: .natureReserves, query: "", enabled: Enabled.of())) == ["p1"])
        #expect(Set(G.ids(c.places(in: .home, homeCountry: "US", group: .landmarks, query: "", enabled: Enabled.of()))) == ["wh1", "l1"], "a leftover world_heritage subtype is a Landmark")
        #expect(Set(G.ids(c.places(in: .home, homeCountry: "US", group: .historicSites, query: "", enabled: Enabled.of()))) == ["h1", "h2"])
        // Multi-country place follows scope for each of its countries.
        #expect(Set(G.ids(c.places(in: .home, homeCountry: "CH", group: .landmarks, query: "", enabled: Enabled.of()))) == ["mb"])
        #expect(Set(G.ids(c.places(in: .home, homeCountry: "FR", group: .landmarks, query: "", enabled: Enabled.of()))) == ["mb"])
        #expect(c.places(in: .home, homeCountry: "AQ", group: .landmarks, query: "", enabled: Enabled.of()).isEmpty)
    }

    @Test func worldwideScopeIncludesAllCountries() throws {
        let c = try G.mixed()
        #expect(Set(G.ids(c.places(in: .global, homeCountry: "AQ", group: .landmarks, query: "", enabled: Enabled.of()))) == ["wh1", "mb", "l1"])
        #expect(Set(G.ids(c.places(in: .global, homeCountry: "AQ", group: .historicSites, query: "", enabled: Enabled.of()))) == ["h1", "h2", "c1"])
    }

    @Test func retiredPlacesAreNeverReturned() throws {
        let c = try G.mixed()
        #expect(Set(c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", enabled: Enabled.of()).map(\.id)) == ["wh1", "mb", "l1"])
        #expect(c.places(in: .global, homeCountry: "US", group: .landmarks, query: "gone", enabled: Enabled.of()).isEmpty)
    }

    @Test func featuredOnlyDropsNonFeatured() throws {
        let c = try G.mixed()
        #expect(G.ids(c.places(in: .global, homeCountry: "US", group: .nationalParks, query: "", featuredOnly: true, enabled: Enabled.of())) == ["n1"])
        // Ordered by folded name: "Blue Mosque" (c1) before "Old Castle" (h1).
        #expect(G.ids(c.places(in: .global, homeCountry: "US", group: .historicSites, query: "", featuredOnly: true, enabled: Enabled.of())) == ["c1", "h1"])
        #expect(Set(G.ids(c.places(in: .global, homeCountry: "US", group: .nationalParks, query: "", featuredOnly: false, enabled: Enabled.of()))) == ["n1", "n2"])
    }

    @Test func queryAndOrderingMatchTheKindVariant() throws {
        let c = try G.mixed()
        for q in ["", "old", "ALPHA", "castle", "zzz"] {
            for scope in [Scope.home, .global] {
                let viaKind = c.places(in: scope, homeCountry: "US", kind: .landmark, query: q, enabled: Enabled.of()).filter { $0.kindCategory == .historicSites }
                let viaGroup = c.places(in: scope, homeCountry: "US", group: .historicSites, query: q, enabled: Enabled.of())
                #expect(viaGroup == viaKind, "q='\(q)' scope=\(scope)")
            }
        }
        #expect(G.ids(c.places(in: .global, homeCountry: "US", group: .historicSites, query: "old", enabled: Enabled.of())) == ["h1", "h2"])
        #expect(c.places(in: .global, homeCountry: "US", group: .historicSites, query: "zzz", enabled: Enabled.of()).isEmpty)
    }

    @Test func groupsPartitionEveryPlaceExactlyOnce() throws {
        let c = try G.mixed()
        for scope in [Scope.home, .global] {
            let all = c.places(in: scope, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()).map(\.id).sorted()
            let split = Category.allCases.flatMap { c.places(in: scope, homeCountry: "US", group: $0, query: "", enabled: Enabled.of()).map(\.id) }.sorted()
            #expect(split == all, "scope=\(scope)")
        }
    }

    @Test func chipCountEqualsTheGroupListCount() throws {   // D3: the count is what the chip lists, rated or not
        let c = try G.mixed()
        for scope in [Scope.home, .global] {
            for home in ["US", "CH", "FR", "AQ"] {
                for g in Category.allCases {
                    #expect(c.chipCount(in: scope, homeCountry: home, group: g, enabled: Enabled.of())
                            == c.places(in: scope, homeCountry: home, group: g, query: "", featuredOnly: false, enabled: Enabled.of()).count,
                            "\(scope) \(home) \(g)")
                }
            }
        }
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .historicSites, enabled: Enabled.of()) == 3, "h1, h2, c1")
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .nationalParks, enabled: Enabled.of()) == 2, "n1, n2")
    }

    @Test func emptyCatalogGivesNothing() throws {
        let c = try TestFixtures.catalog(places: [])
        for g in Category.allCases {
            #expect(c.places(in: .global, homeCountry: "US", group: g, query: "", enabled: Enabled.of()).isEmpty)
            #expect(c.chipCount(in: .home, homeCountry: "US", group: g, enabled: Enabled.of()) == 0)
        }
    }
}

struct PlaceGroupProgressTests {
    typealias G = GroupFixture

    private func summary(_ c: Catalog, _ ids: [String], _ scope: Scope, _ home: String = "US") -> ProgressSummary {
        Progress.summary(catalog: c, visits: ids.map(G.visit), scope: scope, homeCountry: home, enabled: Enabled.of())
    }

    private func entry(_ s: ProgressSummary, _ g: Category) -> GroupProgress? { s.groups.first { $0.group == g } }

    @Test func totalsPerGroupInHomeScopeAndOrder() throws {
        let c = try G.mixed()
        let s = summary(c, [], .home)
        #expect(s.groups.map(\.group) == Category.kindDerived)
        #expect(s.groups.map(\.total) == [1, 1, 1, 1, 2], "landmarks: wh1 (a leftover world_heritage subtype) and l1")
        #expect(s.groups.allSatisfy { $0.visited == 0 })
        #expect(s.total == 6)
    }

    @Test func groupsWithNoFeaturedPlacesInScopeAreOmitted() throws {
        let c = try G.mixed()
        let ch = summary(c, [], .home, "CH")
        #expect(ch.groups.map(\.group) == [.historicSites, .landmarks])
        #expect(summary(c, [], .home, "AQ").groups.isEmpty)
        let global = summary(c, [], .global)
        #expect(global.groups.map(\.total) == [1, 1, 1, 2, 3])
    }

    @Test func visitsCountOncePerPlaceAndNonFeaturedVisitsCountOnBothSides() throws {
        let c = try G.mixed()
        let s = summary(c, ["n1", "n1", "n2", "h2", "gone", "wd:unknown", "mb"], .home)
        #expect(entry(s, .nationalParks) == GroupProgress(group: .nationalParks, visited: 2, total: 2))   // n1 and the non-featured n2
        #expect(entry(s, .historicSites)?.visited == 1)       // h2 (not featured, visited) counts; h1 does not
        #expect(entry(s, .landmarks)?.visited == 0)      // mb is not in US scope
        #expect(s.extraVisited == 0)                          // n2 and h2 count, they are not extra any more
        #expect(s.visited == 3)
    }

    @Test func multiCountryPlaceCountsInEachOfItsHomeScopes() throws {
        let c = try G.mixed()
        for home in ["CH", "FR"] {
            let s = summary(c, ["mb", "mb"], .home, "\(home)")
            #expect(entry(s, .landmarks)?.visited == 1, "\(home)")
            #expect(entry(s, .landmarks)?.total == 1, "\(home)")
        }
        let global = summary(c, ["mb"], .global)
        #expect(entry(global, .landmarks)?.visited == 1)
        #expect(entry(global, .landmarks)?.total == 3)
    }

    @Test func kindsAreUnchangedNextToGroups() throws {
        let c = try G.mixed()
        let s = summary(c, ["n1", "r1", "h1"], .global)
        #expect(s.kinds.map(\.kind) == [.national, .regional, .protected, .landmark])
        #expect(s.kinds.first { $0.kind == .landmark }?.visited == 1)
        #expect(s.kinds.first { $0.kind == .landmark }?.total == 5)
        #expect(entry(s, .stateAndRegionalParks)?.visited == 1)
    }

    @Test func groupSumsEqualOverallTotalsForEveryScopeAndHome() throws {
        let c = try G.mixed()
        let all = ["n1", "n2", "r1", "p1", "wh1", "h1", "h2", "l1", "gone", "mb", "c1", "nope"]
        for visits in [[], ["n1"], all] {
            for scope in [Scope.home, .global] {
                for home in ["US", "CH", "FR", "AQ", "ZZ"] {
                    let s = summary(c, visits, scope, "\(home)")
                    #expect(s.groups.reduce(0) { $0 + $1.visited } == s.visited, "\(scope) \(home) \(visits.count)")
                    #expect(s.groups.reduce(0) { $0 + $1.total } == s.total, "\(scope) \(home) \(visits.count)")
                    #expect(s.groups.allSatisfy { $0.total > 0 })
                }
            }
        }
    }

    @Test func emptyCatalogHasNoGroups() throws {
        let c = try TestFixtures.catalog(places: [])
        let s = summary(c, ["x"], .global)
        #expect(s.groups.isEmpty)
        #expect(s.visited == 0 && s.total == 0 && s.extraVisited == 0)
    }

    @Test func emptyVisitsGiveZeroVisitedInEveryGroup() throws {
        let c = try G.mixed()
        #expect(summary(c, [], .global).groups.allSatisfy { $0.visited == 0 })
    }
}
