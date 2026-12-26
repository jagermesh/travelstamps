import Testing
import Foundation
@testable import RoampassCore

struct CatalogTests {
    typealias F = TestFixtures

    @Test func decodesPlacesAndDefaultsRetiredToFalse() throws {
        let c = try F.catalog(places: [F.place("wd:1", "A", ["US"], "national")])
        let p = try #require(c.place(id: "wd:1"))
        #expect(p.name == "A")
        #expect(p.retired == false)
        #expect(p.kind == .national)
        #expect(p.biome == .forest)
        #expect(p.countryCodes == ["US"])
    }

    @Test func emptyCatalogDecodesAndReturnsNothing() throws {
        let c = try F.catalog(places: [], profiles: [])
        #expect(c.place(id: "wd:1") == nil)
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()).isEmpty)
        #expect(c.groups(in: .global, homeCountry: "US").isEmpty)
    }

    @Test func malformedJSONThrowsDecodingError() {
        #expect(throws: DecodingError.self) { try Catalog.decode(from: Data("{not json".utf8)) }
        #expect(throws: DecodingError.self) { try Catalog.decode(from: Data()) }
    }

    @Test func duplicatePlaceIDsThrowDuplicateID() {
        #expect(throws: CatalogError.duplicateID("wd:1")) {
            try F.catalog(places: [F.place("wd:1", "A", ["US"], "national"), F.place("wd:1", "B", ["US"], "regional")])
        }
    }

    @Test(arguments: [91.0, -91.0, 90.0001])
    func invalidLatitudeThrows(lat: Double) {
        #expect(throws: CatalogError.invalidLatitude("wd:1")) {
            try F.catalog(places: [F.place("wd:1", "A", ["US"], "national", lat: lat)])
        }
    }

    @Test(arguments: [181.0, -181.0])
    func invalidLongitudeThrows(lon: Double) {
        #expect(throws: CatalogError.invalidLongitude("wd:1")) {
            try F.catalog(places: [F.place("wd:1", "A", ["US"], "national", lon: lon)])
        }
    }

    @Test(arguments: [(90.0, 180.0), (-90.0, -180.0), (-90.0, 180.0), (0.0, 0.0)])
    func boundaryCoordinatesAreAccepted(lat: Double, lon: Double) throws {
        let c = try F.catalog(places: [F.place("wd:1", "A", ["US"], "national", lat: lat, lon: lon)])
        #expect(c.place(id: "wd:1") != nil)
    }

    @Test(arguments: ["usa", "us", "", "U", "U1", "ÜS", "USA1"])
    func invalidPlaceCountryCodeThrows(code: String) {
        #expect(throws: CatalogError.invalidCountryCode(code)) {
            try F.catalog(places: [F.place("wd:1", "A", [code], "national")])
        }
    }

    @Test func invalidCodeInsideMultiCountryPlaceThrows() {
        #expect(throws: CatalogError.invalidCountryCode("usa")) {
            try F.catalog(places: [F.place("wd:1", "A", ["US", "usa"], "national")])
        }
    }

    @Test(arguments: ["usa", "us", "", "U1"])
    func invalidProfileCountryCodeThrows(code: String) {
        let bad = "{\"countryCode\":\"\(code)\",\"name\":\"X\",\"regionalLabel\":\"Y\",\"hasNationalParks\":true}"
        #expect(throws: CatalogError.invalidCountryCode(code)) { try F.catalog(places: [], profiles: [bad]) }
    }

    @Test func missingIDThrows() {
        let p = "{\"name\":\"A\",\"countryCodes\":[\"US\"],\"kind\":\"national\",\"biome\":\"forest\",\"latitude\":1,\"longitude\":1}"
        #expect(throws: DecodingError.self) { try F.catalog(places: [p]) }
    }

    @Test func missingCountryCodesThrows() {
        let p = "{\"id\":\"a\",\"name\":\"A\",\"kind\":\"national\",\"biome\":\"forest\",\"latitude\":1,\"longitude\":1}"
        #expect(throws: DecodingError.self) { try F.catalog(places: [p]) }
    }

    @Test func unknownKindThrows() {
        #expect(throws: DecodingError.self) { try F.catalog(places: [F.place("a", "A", ["US"], "spaceport")]) }
    }

    @Test func unknownBiomeThrows() {
        let p = F.place("a", "A", ["US"], "national").replacingOccurrences(of: "\"forest\"", with: "\"lava\"")
        #expect(throws: DecodingError.self) { try F.catalog(places: [p]) }
    }

    @Test func missingSubtypeDefaultsToEmpty() throws {
        let p = "{\"id\":\"a\",\"name\":\"A\",\"countryCodes\":[\"US\"],\"kind\":\"national\",\"biome\":\"forest\",\"latitude\":1,\"longitude\":1}"
        let c = try F.catalog(places: [p])
        #expect(c.place(id: "a")?.subtype == "")
    }

    @Test func placeLookupFindsRetiredPlaces() throws {
        let c = try F.standard()
        #expect(c.place(id: "wd:5")?.retired == true)
        #expect(c.place(id: "wd:999") == nil)
    }
}

struct ScopeFilterTests {
    typealias F = TestFixtures
    func ids(_ ps: [Place]) -> [String] { ps.map(\.id) }

    @Test func homeScopeKeepsOnlyHomeCountryPlaces() throws {
        let c = try F.standard()
        let r = c.places(in: .home, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())
        #expect(Set(ids(r)) == ["wd:1", "wd:2", "wd:3", "wd:4"])
    }

    @Test func homeScopeMatchesPlaceSpanningTwoCountriesFromEitherSide() throws {
        let c = try F.standard()
        #expect(ids(c.places(in: .home, homeCountry: "FR", kind: nil, query: "", enabled: Enabled.of())) == ["wd:6"])
        #expect(Set(ids(c.places(in: .home, homeCountry: "CH", kind: nil, query: "", enabled: Enabled.of()))) == ["wd:6", "wd:7"])
    }

    @Test func globalScopeKeepsAllNonRetired() throws {
        let c = try F.standard()
        let r = c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())
        #expect(r.count == 7)
        #expect(!ids(r).contains("wd:5"))
    }

    @Test func retiredNeverReturnedEvenWhenQueriedByName() throws {
        let c = try F.standard()
        #expect(c.places(in: .global, homeCountry: "US", kind: .national, query: "Old Gone", enabled: Enabled.of()).isEmpty)
        #expect(!ids(c.places(in: .home, homeCountry: "US", kind: .national, query: "", enabled: Enabled.of())).contains("wd:5"))
    }

    @Test func kindFilterRestrictsResults() throws {
        let c = try F.standard()
        let r = c.places(in: .global, homeCountry: "US", kind: .landmark, query: "", enabled: Enabled.of())
        #expect(Set(ids(r)) == ["wd:6", "wd:7"])
    }

    @Test func kindAndScopeCombine() throws {
        let c = try F.standard()
        #expect(ids(c.places(in: .home, homeCountry: "US", kind: .regional, query: "", enabled: Enabled.of())) == ["wd:3"])
        #expect(c.places(in: .home, homeCountry: "US", kind: .landmark, query: "", enabled: Enabled.of()).isEmpty)
    }

    @Test func queryIsDiacriticInsensitive() throws {
        let c = try F.standard()
        #expect(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "zurich", enabled: Enabled.of())) == ["wd:7"])
        #expect(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "ZÜRICH", enabled: Enabled.of())) == ["wd:7"])
    }

    @Test func queryIsCaseInsensitiveSubstring() throws {
        let c = try F.standard()
        #expect(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "osemi", enabled: Enabled.of())) == ["wd:1"])
        #expect(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "ARCHES", enabled: Enabled.of())) == ["wd:2"])
    }

    @Test func queryWithNoMatchReturnsEmpty() throws {
        let c = try F.standard()
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "qqqq", enabled: Enabled.of()).isEmpty)
    }

    @Test func emptyQueryDoesNotFilterText() throws {
        let c = try F.standard()
        #expect(c.places(in: .home, homeCountry: "US", kind: .national, query: "", enabled: Enabled.of()).count == 2)
    }

    @Test func resultsAreSortedByNameIgnoringCaseAndDiacritics() throws {
        let c = try F.catalog(places: [
            F.place("a", "zebra Reef", ["US"], "national"),
            F.place("b", "Ålesund", ["US"], "national"),
            F.place("c", "apple Grove", ["US"], "national"),
            F.place("d", "Banff", ["US"], "national"),
        ])
        let names = c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()).map(\.name)
        #expect(names == ["Ålesund", "apple Grove", "Banff", "zebra Reef"])
    }

    @Test func groupsAreInFixedOrderAndOmitEmpty() throws {
        let c = try F.standard()
        #expect(c.groups(in: .global, homeCountry: "US") == [.national, .regional, .protected, .landmark])
        #expect(c.groups(in: .home, homeCountry: "CH") == [.landmark])
    }

    @Test func countryWithNoNationalParksHasNoNationalGroup() throws {
        let c = try F.standard()
        #expect(c.groups(in: .home, homeCountry: "AQ") == [.protected])
    }

    @Test func groupsIgnoreRetiredPlaces() throws {
        let c = try F.catalog(places: [F.place("x", "Gone", ["US"], "national", retired: true),
                                       F.place("y", "Here", ["US"], "landmark")])
        #expect(c.groups(in: .home, homeCountry: "US") == [.landmark])
    }

    @Test func insertionOrderDoesNotAffectGroupOrder() throws {
        let c = try F.catalog(places: [
            F.place("l", "L", ["US"], "landmark"), F.place("p", "P", ["US"], "protected"),
            F.place("r", "R", ["US"], "regional"), F.place("n", "N", ["US"], "national"),
        ])
        #expect(c.groups(in: .home, homeCountry: "US") == [.national, .regional, .protected, .landmark])
    }

    @Test func sameNamePlacesSortById() throws {
        let c = try F.catalog(places: [F.place("wd:9", "Twin", ["US"], "national"), F.place("wd:2", "Twin", ["US"], "national"),
                                       F.place("wd:5", "Twin", ["US"], "national")])
        #expect(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())) == ["wd:2", "wd:5", "wd:9"])
    }

    @Test func homeScopeResultsAreSortedByName() throws {
        let c = try F.standard()
        #expect(c.places(in: .home, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()).map(\.name)
                == ["Arches", "Big Sur State Park", "Tongass Forest", "Yosemite"])
    }

    @Test(arguments: ["   ", "\n\t "])
    func whitespaceOnlyQueryBehavesLikeEmpty(q: String) throws {
        let c = try F.standard()
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: q, enabled: Enabled.of()).count == 7)
    }
}

struct LabelTests {
    typealias F = TestFixtures

    @Test func fixedLabels() throws {
        let c = try F.standard()
        #expect(c.label(for: .national, homeCountry: "US", scope: .home) == "National Parks")
        #expect(c.label(for: .protected, homeCountry: "US", scope: .global) == "Nature & Protected Areas")
        #expect(c.label(for: .landmark, homeCountry: "US", scope: .home) == "Landmarks")
    }

    @Test func regionalUsesProfileLabelInHomeScope() throws {
        let c = try F.standard()
        #expect(c.label(for: .regional, homeCountry: "US", scope: .home) == "State Parks")
        #expect(c.label(for: .regional, homeCountry: "CH", scope: .home) == "Cantonal Parks")
    }

    @Test func regionalIsGenericInGlobalScope() throws {
        let c = try F.standard()
        #expect(c.label(for: .regional, homeCountry: "US", scope: .global) == "Regional Parks")
    }

    @Test func regionalIsGenericWhenProfileMissing() throws {
        let c = try F.standard()
        #expect(c.label(for: .regional, homeCountry: "ZZ", scope: .home) == "Regional Parks")
    }
}

struct HomeCountryTests {
    typealias F = TestFixtures

    @Test func usesUppercasedRegionWhenProfileExists() throws {
        let c = try F.standard()
        #expect(HomeCountry.defaultCode(regionIdentifier: "ch", catalog: c) == "CH")
        #expect(HomeCountry.defaultCode(regionIdentifier: "FR", catalog: c) == "FR")
    }

    @Test func unknownRegionFallsBackToUS() throws {
        let c = try F.standard()
        #expect(HomeCountry.defaultCode(regionIdentifier: "ZZ", catalog: c) == "US")
        #expect(HomeCountry.defaultCode(regionIdentifier: nil, catalog: c) == "US")
    }

    @Test func fallsBackToFirstProfileWhenNoUS() throws {
        let c = try F.catalog(places: [], profiles: [F.chProfile, F.frProfile])
        #expect(HomeCountry.defaultCode(regionIdentifier: "ZZ", catalog: c) == "CH")
        #expect(HomeCountry.defaultCode(regionIdentifier: nil, catalog: c) == "CH")
    }

    @Test func emptyCatalogYieldsUS() throws {
        let c = try F.catalog(places: [], profiles: [])
        #expect(HomeCountry.defaultCode(regionIdentifier: "CH", catalog: c) == "US")
        #expect(HomeCountry.defaultCode(regionIdentifier: nil, catalog: c) == "US")
    }
}
