import Testing
import Foundation
@testable import RoampassCore

struct ContinentTests {
    @Test func caseOrderAndRawValuesAreStable() {
        #expect(Continent.allCases.map(\.rawValue)
                == ["africa", "antarctica", "asia", "europe", "northAmerica", "oceania", "southAmerica"])
    }

    static let table: [(String, Continent)] = [
        ("US", .northAmerica), ("CA", .northAmerica), ("MX", .northAmerica), ("GL", .northAmerica),
        ("CU", .northAmerica), ("JM", .northAmerica), ("PA", .northAmerica), ("CR", .northAmerica), ("GT", .northAmerica),
        ("BR", .southAmerica), ("AR", .southAmerica), ("CL", .southAmerica), ("CO", .southAmerica), ("PE", .southAmerica),
        ("AU", .oceania), ("NZ", .oceania), ("FJ", .oceania), ("PG", .oceania),
        ("FR", .europe), ("DE", .europe), ("RU", .europe), ("CY", .europe), ("IS", .europe),
        ("JP", .asia), ("CN", .asia), ("IN", .asia), ("TR", .asia), ("GE", .asia), ("AM", .asia), ("AZ", .asia), ("KZ", .asia),
        ("EG", .africa), ("ZA", .africa), ("KE", .africa), ("MA", .africa),
        ("AQ", .antarctica),
    ]

    @Test(arguments: table)
    func conventionalAssignments(_ pair: (String, Continent)) {
        #expect(Continent.of(countryCode: pair.0) == pair.1, "\(pair.0)")
    }

    @Test func lookupIsCaseInsensitive() {
        #expect(Continent.of(countryCode: "us") == .northAmerica)
        #expect(Continent.of(countryCode: "Fr") == .europe)
        #expect(Continent.of(countryCode: "aq") == .antarctica)
    }

    @Test(arguments: ["ZZ", "XX", "", "USA", "U", "1A", " US"])
    func unknownCodesGiveNil(_ code: String) {
        #expect(Continent.of(countryCode: code) == nil, "'\(code)'")
    }

    @Test func everyCountryCodeInTheRealCatalogHasAContinent() throws {
        let catalog = try CatalogDataTests.load()
        let codes = Set(catalog.places.flatMap(\.countryCodes))
        try #require(codes.count > 100, "country codes: \(codes.count)")
        let missing = codes.filter { Continent.of(countryCode: $0) == nil }.sorted()
        #expect(missing.isEmpty, "no continent for: \(missing)")
    }

    @Test func everyContinentExceptAntarcticaHasAtLeastOneCatalogCountry() throws {
        let catalog = try CatalogDataTests.load()
        let used = Set(catalog.places.flatMap(\.countryCodes).compactMap { Continent.of(countryCode: $0) })
        // The catalog has no Antarctic place, so Antarctica has no award.
        for c in Continent.allCases where c != .antarctica { #expect(used.contains(c), "\(c)") }
    }
}
