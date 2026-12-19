import Testing
import Foundation
@testable import RoampassCore

// Expected new Core API (does not exist yet):
//   Place.city: String?                                   (JSON key `city`; trimmed, nil when absent/blank/non-string)
//   Place.init(..., city: String? = nil, ...)             (new defaulted parameter)
//   Place.locationLine(in catalog: Catalog, home: String) -> String   (moved from UI/Theme.swift into Core)

/// The optional `city` field and the one-line location "City, Region, Country".
struct PlaceCityTests {
    private func json(name: String = "Art Institute of Chicago", subtype: String = "museum", codes: [String] = ["US"],
                      region: String? = "Illinois", city: String?? = .some("Chicago"),
                      regions: [String] = [], mapping: String? = nil) -> String {
        var extra = ""
        if let region { extra += ",\"region\":\"\(region)\"" }
        if !regions.isEmpty { extra += ",\"regions\":[\(regions.map { "\"\($0)\"" }.joined(separator: ","))]" }
        if let mapping { extra += ",\"regionCountries\":\(mapping)" }
        if let outer = city { extra += outer.map { ",\"city\":\"\($0)\"" } ?? ",\"city\":null" }
        let c = codes.map { "\"\($0)\"" }.joined(separator: ",")
        return "{\"id\":\"wd:1\",\"name\":\"\(name)\",\"countryCodes\":[\(c)],\"kind\":\"landmark\",\"subtype\":\"\(subtype)\","
            + "\"biome\":\"city\",\"latitude\":1,\"longitude\":1\(extra)}"
    }

    private let profiles = [
        TestFixtures.usProfile, TestFixtures.frProfile, TestFixtures.chProfile,
        "{\"countryCode\":\"SG\",\"name\":\"Singapore\",\"regionalLabel\":\"Parks\",\"hasNationalParks\":false}",
    ]

    private func line(_ j: String, home: String = "US") throws -> String {
        let cat = try TestFixtures.catalog(places: [j], profiles: profiles)
        return try #require(cat.places.first).locationLine(in: cat, home: home)
    }

    private func place(_ j: String) throws -> Place { try #require(try TestFixtures.catalog(places: [j], profiles: profiles).places.first) }

    // MARK: Decoding

    @Test func cityDecodesWhenPresent() throws {
        #expect(try place(json()).city == "Chicago")
    }

    @Test func oldCatalogWithoutCityStillLoads() throws {
        let p = try place(json(city: nil))
        #expect(p.city == nil)
        #expect(p.id == "wd:1")
    }

    @Test func cityRoundTripsThroughEncoding() throws {
        let p = try place(json())
        let back = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(p))
        #expect(back.city == "Chicago")
        let none = try place(json(city: nil))
        #expect(try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(none)).city == nil)
    }

    @Test(arguments: ["", "   ", "\\t\\n"])
    func blankCityDecodesToNil(_ raw: String) throws {
        #expect(try place(json(city: .some(raw))).city == nil)
    }

    @Test func nullCityDecodesToNil() throws {
        #expect(try place(json(city: .some(nil))).city == nil)
    }

    @Test func cityIsTrimmed() throws {
        #expect(try place(json(city: .some("  Chicago "))).city == "Chicago")
    }

    @Test func memberwiseInitKeepsCityAndDropsBlank() {
        func make(_ c: String?) -> Place {
            Place(id: "wd:1", name: "N", countryCodes: ["US"], kind: .landmark, subtype: "museum", biome: .city,
                  latitude: 1, longitude: 1, city: c)
        }
        #expect(make("Chicago").city == "Chicago")
        #expect(make("  ").city == nil)
        #expect(make(nil).city == nil)
    }

    // MARK: Location line

    @Test func cityComesFirstWhenKnown() throws {
        #expect(try line(json()) == "Chicago, Illinois, United States")
    }

    @Test func withoutCityTheLineIsRegionAndCountry() throws {
        #expect(try line(json(city: nil)) == "Illinois, United States")
    }

    @Test func noRegionGivesCityAndCountry() throws {
        #expect(try line(json(name: "Louvre", codes: ["FR"], region: nil, city: .some("Paris"))) == "Paris, France")
    }

    @Test func noRegionNoCityGivesCountryOnly() throws {
        #expect(try line(json(codes: ["FR"], region: nil, city: nil)) == "France")
    }

    @Test func regionEqualToCountryIsStillCollapsedWithoutCity() throws {
        #expect(try line(json(codes: ["SG"], region: "Singapore", city: nil)) == "Singapore")
    }

    @Test func multiRegionPlaceUsesCityWithItsPrimaryRegion() throws {
        let j = json(name: "Falls View", subtype: "waterfall", codes: ["US", "CA"], region: "New York",
                     city: .some("Niagara Falls"), regions: ["New York", "Ontario"],
                     mapping: "{\"New York\":\"US\",\"Ontario\":\"CA\"}")
        let cat = try TestFixtures.catalog(places: [j], profiles: profiles)
        let p = try #require(cat.places.first)
        #expect(p.locationLine(in: cat, home: "US") == "Niagara Falls, New York, United States")
    }

    @Test func secondaryCountryWithoutRegionMappingGetsCityAndCountryOnly() throws {
        let j = json(name: "Mont Blanc Museum", codes: ["CH", "FR"], region: "Valais", city: .some("Chamonix"))
        let cat = try TestFixtures.catalog(places: [j], profiles: profiles)
        let p = try #require(cat.places.first)
        // Same behaviour as before for the region part: with home FR the region built for CH is not shown.
        #expect(p.locationLine(in: cat, home: "FR") == "Chamonix, France")
        #expect(p.locationLine(in: cat, home: "CH") == "Chamonix, Valais, Switzerland")
    }

    // MARK: No duplicates

    @Test func cityEqualToRegionIsOmitted() throws {
        #expect(try line(json(name: "Louvre", codes: ["FR"], region: "Paris", city: .some("Paris"))) == "Paris, France")
    }

    @Test func cityEqualToRegionIgnoresCaseAndDiacritics() throws {
        #expect(try line(json(name: "Museum", codes: ["CH"], region: "ZÜRICH", city: .some("zurich"))) == "ZÜRICH, Switzerland")
        #expect(try line(json(name: "Museum", codes: ["CH"], region: "Zurich", city: .some("Zürich"))) == "Zurich, Switzerland")
    }

    @Test func cityEqualToPlaceNameIsOmitted() throws {
        #expect(try line(json(name: "Chicago", subtype: "museum", city: .some("chicago"))) == "Illinois, United States")
        #expect(try line(json(name: "Zürich", subtype: "museum", codes: ["CH"], region: "Zurich", city: .some("ZURICH"))) == "Zurich, Switzerland")
    }

    @Test func cityEqualToCountryIsNotRepeated() throws {
        #expect(try line(json(name: "Gardens by the Bay", codes: ["SG"], region: nil, city: .some("Singapore"))) == "Singapore")
        #expect(try line(json(name: "Gardens by the Bay", codes: ["SG"], region: "Singapore", city: .some("Singapore"))) == "Singapore")
    }

    // MARK: Cities, capitals, and places without a city

    @Test(arguments: ["city", "capital"])
    func cityAndCapitalPlacesNeverShowACity(_ subtype: String) throws {
        #expect(try line(json(name: "Chicago Loop", subtype: subtype, city: .some("Chicago"))) == "Illinois, United States")
    }

    @Test(arguments: ["national_park", "lake", "wilderness", "nature_reserve"])
    func placesWithoutACityKeepTheOldLine(_ subtype: String) throws {
        #expect(try line(json(name: "Some Place", subtype: subtype, city: nil)) == "Illinois, United States")
    }

    @Test func blankCityLeavesTheOldLine() throws {
        #expect(try line(json(city: .some("   "))) == "Illinois, United States")
    }

    @Test func countryOnlyPlaceKeepsItsLine() throws {
        let j = "{\"id\":\"wd:9\",\"name\":\"Kremlin Museum\",\"countryCodes\":[\"US\"],\"kind\":\"landmark\",\"subtype\":\"museum\","
            + "\"biome\":\"city\",\"latitude\":1,\"longitude\":1,\"countryOnly\":true,\"region\":\"Illinois\"}"
        #expect(try line(j) == "Illinois, United States")
    }
}
