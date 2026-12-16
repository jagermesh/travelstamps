import Testing
import Foundation
@testable import RoampassCore

// Generic art for three UNESCO-style subtypes. Core change (Roampass/Core/Climate.swift, private `subtypeCategories`):
//   "historic_town"       -> "historictown"        (was "historic", which stays a biome category)
//   "cultural_landscape"  -> "culturallandscape"   (new)
//   "industrial_heritage" -> "industrial"          (new)
// read by `GenericArtChoice.category(forSubtype:)`, `knownCategories` and `pick(for:available:)`. The synthetic checks live in
// SkyscraperArtTests (the shared subtype table); this file pins the three mappings by name, the "historic" biome staying reachable,
// and nearest-climate behaviour against the real registry Art/generic/generic.json (read only).
struct HeritageArtTests {
    private func place(_ id: String = "wd:Q1", subtype: String, biome: Biome = .historic, latitude: Double = 45) -> Place {
        Place(id: id, name: "Fixture", countryCodes: ["FR"], kind: .landmark, subtype: subtype, biome: biome, latitude: latitude, longitude: 0)
    }

    private struct RegistryEntry: Decodable { let biome: String; let climate: String; let file: String }

    private func registry() throws -> [String: [Int]] {
        let data = try Data(contentsOf: GenericArtNameTests.genericDir.appendingPathComponent("generic.json"))
        var available: [String: [Int]] = [:]
        for e in try JSONDecoder().decode([RegistryEntry].self, from: data) {
            let n = try #require(GenericArtName.parse(e.file), Comment(rawValue: "unparseable \(e.file)"))
            available["\(e.biome)_\(e.climate)", default: []].append(n.variant)
        }
        return available
    }

    // MARK: The mappings

    @Test(arguments: [("historic_town", "historictown"), ("cultural_landscape", "culturallandscape"), ("industrial_heritage", "industrial")])
    func theThreeSubtypesHaveTheirOwnCategory(_ row: (String, String)) {
        #expect(GenericArtChoice.category(forSubtype: row.0) == row.1)
        #expect(GenericArtChoice.knownCategories.contains(row.1))
    }

    @Test func historicTownNoLongerMapsToTheHistoricBiomeCategoryWhichStaysKnown() {
        #expect(GenericArtChoice.category(forSubtype: "historic_town") != "historic")
        #expect(GenericArtChoice.knownCategories.contains("historic"), "historic is still a biome category")
        #expect(GenericArtChoice.knownCategories.isSuperset(of: ["historictown", "culturallandscape", "industrial"]))
    }

    @Test(arguments: ["Historic_town", "historic-town", "historictown", "cultural landscape", "culturallandscape", "industrial", "Industrial_Heritage", "heritage", " industrial_heritage"])
    func inexactSubtypesStillHaveNoCategory(_ subtype: String) {
        #expect(GenericArtChoice.category(forSubtype: subtype) == nil, "'\(subtype)'")
    }

    // MARK: pick(for:available:)

    @Test func aHistoricTownUsesItsOwnArtWhenTheBundleHasIt() throws {
        let available = ["historictown_temperate": [2], "historic_temperate": [6]]
        let choice = try #require(GenericArtChoice.pick(for: place(subtype: "historic_town"), available: available))
        #expect(choice == GenericArtChoice(biome: "historictown", climate: .temperate, variant: 2))
    }

    @Test func withoutHistoricTownFilesTheHistoricBiomeArtStillServesTheTown() throws {
        for available in [["historic_temperate": [6]], ["historictown_temperate": [], "historic_temperate": [6]]] {
            let choice = try #require(GenericArtChoice.pick(for: place(subtype: "historic_town"), available: available))
            #expect(choice == GenericArtChoice(biome: "historic", climate: .temperate, variant: 6))
        }
    }

    @Test func otherHistoricBiomePlacesKeepTheHistoricArt() throws {
        let available = ["historictown_temperate": [2], "historic_temperate": [6]]
        let choice = try #require(GenericArtChoice.pick(for: place(subtype: "landmark"), available: available))
        #expect(choice == GenericArtChoice(biome: "historic", climate: .temperate, variant: 6))
    }

    @Test(arguments: [("cultural_landscape", "culturallandscape"), ("industrial_heritage", "industrial")])
    func aNewCategoryWinsOverTheBiomeAndFallsBackToItWhenEmpty(_ row: (String, String)) throws {
        let own = ["\(row.1)_temperate": [3], "historic_temperate": [6]]
        #expect(try #require(GenericArtChoice.pick(for: place(subtype: row.0), available: own)) == GenericArtChoice(biome: row.1, climate: .temperate, variant: 3))
        let none = ["historic_temperate": [6]]
        #expect(try #require(GenericArtChoice.pick(for: place(subtype: row.0), available: none)) == GenericArtChoice(biome: "historic", climate: .temperate, variant: 6))
    }

    // MARK: Real registry

    private func climates(_ category: String, in available: [String: [Int]]) -> Set<Climate> {
        Set(Climate.allCases.filter { !(available["\(category)_\($0.rawValue)"] ?? []).isEmpty })
    }

    private func imageCount(_ category: String, in available: [String: [Int]]) -> Int {
        available.filter { $0.key.hasPrefix("\(category)_") }.values.reduce(0) { $0 + $1.count }
    }

    @Test func theRealRegistryHoldsTheDeliveredArt() throws {
        let available = try registry()
        // Delivered sets (facts at the time of writing: 9 images each; none of the three has polar or tropical art).
        #expect(climates("historictown", in: available) == [.boreal, .temperate, .subtropical])
        #expect(climates("culturallandscape", in: available) == [.boreal, .temperate, .subtropical])
        #expect(climates("industrial", in: available) == [.boreal, .temperate, .subtropical])
        for category in ["historictown", "culturallandscape", "industrial"] {
            #expect(imageCount(category, in: available) >= 9, "\(category): \(imageCount(category, in: available)) images")
            #expect(climates(category, in: available).isDisjoint(with: [.polar, .tropical]), "\(category) has no polar or tropical art")
        }
        #expect(available.keys.contains { $0.hasPrefix("historic_") }, "the historic biome art stays")
    }

    /// Independent nearest-climate rule: the climate with files closest on the polar..tropical scale; on a tie the one closer to
    /// temperate; on a full tie the colder one.
    private func nearest(_ wanted: Climate, among have: Set<Climate>) -> Climate? {
        let order = Climate.allCases
        func idx(_ c: Climate) -> Int { order.firstIndex(of: c)! }
        return order.filter(have.contains).min { a, b in
            let da = abs(idx(a) - idx(wanted)), db = abs(idx(b) - idx(wanted))
            if da != db { return da < db }
            let ta = abs(idx(a) - idx(.temperate)), tb = abs(idx(b) - idx(.temperate))
            if ta != tb { return ta < tb }
            return idx(a) < idx(b)
        }
    }

    @Test(arguments: [("industrial_heritage", "industrial"), ("cultural_landscape", "culturallandscape"), ("historic_town", "historictown")])
    func aMissingClimateFallsBackToTheNearestOneDerivedFromTheRealRegistry(_ row: (String, String)) throws {
        let available = try registry()
        let have = climates(row.1, in: available)
        try #require(!have.isEmpty)
        for latitude in stride(from: -85.0, through: 85.0, by: 2.5) {
            let climate = Climate.climate(latitude: latitude)
            let want = try #require(nearest(climate, among: have))
            for id in ["wd:Q1", "wd:Q2", "wd:Q999"] {
                let choice = try #require(GenericArtChoice.pick(for: place(id, subtype: row.0, latitude: latitude), available: available))
                #expect(choice.biome == row.1 && choice.climate == want, "\(row.0) at \(latitude) (\(climate)): \(choice), want \(want)")
                #expect(available["\(row.1)_\(choice.climate.rawValue)"]?.contains(choice.variant) == true, "variant \(choice.variant) is a real file")
            }
        }
    }

    @Test(arguments: [
        // Facts from the design agent (explicit cases on top of the derived rule above).
        ("industrial_heritage", 45.0, Climate.temperate), ("industrial_heritage", 80.0, .boreal), ("industrial_heritage", 5.0, .subtropical),
        ("industrial_heritage", 30.0, .subtropical), ("industrial_heritage", 60.0, .boreal),
        ("cultural_landscape", 80.0, .boreal), ("cultural_landscape", 5.0, .subtropical), ("cultural_landscape", 45.0, .temperate),
        ("historic_town", 80.0, .boreal), ("historic_town", 5.0, .subtropical), ("historic_town", 45.0, .temperate),
    ])
    func theNamedNearestClimateCasesInTheRealRegistry(_ row: (String, Double, Climate)) throws {
        let available = try registry()
        let category = try #require(GenericArtChoice.category(forSubtype: row.0))
        let choice = try #require(GenericArtChoice.pick(for: place("wd:Q1", subtype: row.0, latitude: row.1), available: available))
        #expect(choice.biome == category && choice.climate == row.2, "\(row.0) at \(row.1): \(choice)")
    }

    @Test func everyRealPlaceOfTheThreeSubtypesGetsItsCategoryArt() throws {
        let catalog = try CatalogDataTests.load()
        let available = try registry()
        for (subtype, category) in [("historic_town", "historictown"), ("cultural_landscape", "culturallandscape"), ("industrial_heritage", "industrial")] {
            let places = catalog.places.filter { !$0.retired && $0.subtype == subtype }
            #expect(places.count >= 40, "\(subtype): \(places.count) places")   // measured 177 / 77 / 44
            let bad = places.filter { GenericArtChoice.pick(for: $0, available: available)?.biome != category }.map(\.id)
            #expect(bad.isEmpty, "\(subtype) -> \(category): \(bad.prefix(5)) (\(bad.count) of \(places.count))")
        }
    }
}
