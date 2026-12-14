import Testing
import Foundation
@testable import RoampassCore

/// `Place.regionCountries` (region -> country) and `Place.primaryRegion(home:)`.
struct PrimaryRegionTests {
    private func json(_ id: String = "wd:1", codes: [String], region: String? = nil, regions: [String] = [],
                      mapping: String? = nil) -> String {
        let c = codes.map { "\"\($0)\"" }.joined(separator: ",")
        var extra = ""
        if let region { extra += ",\"region\":\"\(region)\"" }
        if !regions.isEmpty { extra += ",\"regions\":[\(regions.map { "\"\($0)\"" }.joined(separator: ","))]" }
        if let mapping { extra += ",\"regionCountries\":\(mapping)" }
        return "{\"id\":\"\(id)\",\"name\":\"N\",\"countryCodes\":[\(c)],\"kind\":\"landmark\",\"subtype\":\"waterfall\","
            + "\"biome\":\"canyon\",\"latitude\":1,\"longitude\":1\(extra)}"
    }

    private func place(_ j: String) throws -> Place { try #require(try TestFixtures.catalog(places: [j]).places.first) }

    private func niagara(mapping: String? = "{\"New York\":\"US\",\"Ontario\":\"CA\"}") throws -> Place {
        try place(json(codes: ["US", "CA"], region: "New York", regions: ["New York", "Ontario"], mapping: mapping))
    }

    // MARK: Decoding

    @Test func missingRegionCountriesDecodesToEmpty() throws {
        #expect(try niagara(mapping: nil).regionCountries == [:])
    }

    @Test func mappingDecodesAndCodesAreUppercased() throws {
        #expect(try niagara().regionCountries == ["New York": "US", "Ontario": "CA"])
        #expect(try niagara(mapping: "{\"New York\":\"us\",\"Ontario\":\"Ca\"}").regionCountries == ["New York": "US", "Ontario": "CA"])
    }

    @Test(arguments: ["\"US\"", "[\"US\"]", "7", "null", "{\"New York\":5}", "{\"New York\":null}", "true"])
    func invalidMappingDecodesToEmptyWithoutThrowing(_ raw: String) throws {
        let p = try niagara(mapping: raw)
        #expect(p.regionCountries.isEmpty, "mapping \(raw)")
        #expect(p.id == "wd:1")
    }

    @Test func mappingRoundTripsThroughEncoding() throws {
        let p = try niagara()
        let data = try JSONEncoder().encode(p)
        let back = try JSONDecoder().decode(Place.self, from: data)
        #expect(back.regionCountries == p.regionCountries)
        #expect(back == p)
        let obj = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(obj["regionCountries"] as? [String: String] == ["New York": "US", "Ontario": "CA"])
    }

    // MARK: primaryRegion with a full mapping

    @Test func regionFollowsThePrimaryCountry() throws {
        let p = try niagara()
        #expect(p.primaryRegion(home: "US") == "New York")
        #expect(p.primaryRegion(home: "CA") == "Ontario")
        #expect(p.primaryRegion(home: "us") == "New York")
        #expect(p.primaryRegion(home: "ca") == "Ontario")
    }

    @Test func homeNotListedUsesTheFirstCountryRegion() throws {
        let p = try niagara()
        #expect(p.primaryRegion(home: "FR") == "New York")      // primary = first code US
        #expect(p.primaryRegion(home: "") == "New York")
        let reversed = try place(json(codes: ["CA", "US"], region: "New York", regions: ["New York", "Ontario"],
                                      mapping: "{\"New York\":\"US\",\"Ontario\":\"CA\"}"))
        #expect(reversed.primaryRegion(home: "FR") == "Ontario")
        #expect(reversed.primaryRegion(home: "US") == "New York")
    }

    @Test func firstMatchingRegionInRegionThenRegionsOrderWins() throws {
        let p = try place(json(codes: ["US", "CA"], region: "Quebec", regions: ["Quebec", "Ontario", "Manitoba"],
                               mapping: "{\"Quebec\":\"CA\",\"Ontario\":\"CA\",\"Manitoba\":\"CA\"}"))
        #expect(p.primaryRegion(home: "CA") == "Quebec")
        let onlyRegions = try place(json(codes: ["US", "CA"], regions: ["Maine", "Quebec"],
                                         mapping: "{\"Maine\":\"US\",\"Quebec\":\"CA\"}"))
        #expect(onlyRegions.primaryRegion(home: "CA") == "Quebec")
        #expect(onlyRegions.primaryRegion(home: "US") == "Maine")
    }

    // MARK: Partial and missing mapping

    @Test func partialMappingFallsBackToTheRegionOnlyForTheFirstCountry() throws {
        let p = try niagara(mapping: "{\"Ontario\":\"CA\"}")
        #expect(p.primaryRegion(home: "CA") == "Ontario")
        #expect(p.primaryRegion(home: "US") == "New York")      // no US mapping; primary == first code -> region
        let usOnly = try niagara(mapping: "{\"New York\":\"US\"}")
        #expect(usOnly.primaryRegion(home: "US") == "New York")
        #expect(usOnly.primaryRegion(home: "CA") == nil)        // primary CA is not the first code
    }

    @Test func missingMappingFallsBackToRegionOnlyForTheFirstCountry() throws {
        let p = try niagara(mapping: nil)
        #expect(p.primaryRegion(home: "US") == "New York")
        #expect(p.primaryRegion(home: "FR") == "New York")
        #expect(p.primaryRegion(home: "CA") == nil)
    }

    // MARK: Simple places

    @Test func singleCountryPlaceReturnsItsRegion() throws {
        let p = try place(json(codes: ["FR"], region: "Normandy", regions: ["Normandy"]))
        for home in ["FR", "US", ""] { #expect(p.primaryRegion(home: home) == "Normandy", "home '\(home)'") }
    }

    @Test func placeWithoutRegionGivesNil() throws {
        let single = try place(json(codes: ["FR"]))
        #expect(single.primaryRegion(home: "FR") == nil)
        let multi = try place(json(codes: ["US", "CA"], mapping: "{\"Ontario\":\"CA\"}"))
        #expect(multi.primaryRegion(home: "US") == nil)
        #expect(multi.primaryRegion(home: "CA") == nil)
    }

    // MARK: Real catalog

    @Test func realCatalogMapsRegionsToCountriesForMostMultiCountryPlaces() throws {
        let c = try CatalogDataTests.load()
        let multi = c.places.filter { !$0.retired && $0.countryCodes.count > 1 && !($0.regions.isEmpty && $0.region == nil) }
        try #require(multi.count >= 50, "multi-country places with regions: \(multi.count)")
        // Allowlist: places whose regions the data source could not assign to a country may stay unmapped, up to 20%.
        let unmapped = multi.filter { $0.regionCountries.isEmpty }
        #expect(unmapped.count * 5 <= multi.count, "unmapped \(unmapped.count) of \(multi.count): \(unmapped.prefix(10).map(\.id))")
        for p in multi where !p.regionCountries.isEmpty {
            let bad = p.regionCountries.filter { !p.countryCodes.contains($0.value) }
            #expect(bad.isEmpty, "\(p.id) maps regions to countries it does not list: \(bad)")
        }
    }

    @Test func niagaraFallsRegionFollowsHome() throws {
        let c = try CatalogDataTests.load()
        let p = try #require(c.place(id: "wd:Q34221"))
        #expect(p.primaryRegion(home: "US") == "New York")
        #expect(p.primaryRegion(home: "CA") == "Ontario")
    }
}
