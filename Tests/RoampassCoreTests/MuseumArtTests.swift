import Testing
@testable import RoampassCore

struct MuseumArtTests {
    private func place(_ id: String = "wd:Q1", subtype: String = "museum",
                       biome: Biome = .city, latitude: Double = 40) -> Place {
        Place(id: id, name: "Fixture", countryCodes: ["US"], kind: .landmark,
              subtype: subtype, biome: biome, latitude: latitude, longitude: 0)
    }

    @Test func museumUsesItsOwnArtInsteadOfTheBiome() throws {
        let available = ["museum_temperate": [3], "city_temperate": [7], "historic_temperate": [8]]
        for biome in [Biome.city, .historic] {
            let choice = try #require(GenericArtChoice.pick(for: place(biome: biome), available: available))
            #expect(choice == GenericArtChoice(biome: "museum", climate: .temperate, variant: 3))
        }
        #expect(GenericArtChoice.knownCategories.contains("museum"))
    }

    @Test func museumUsesNearestAvailableMuseumClimateBeforeBiome() throws {
        let available = ["museum_temperate": [4], "museum_tropical": [5], "city_boreal": [7]]
        let choice = try #require(GenericArtChoice.pick(for: place(latitude: -60), available: available))
        #expect(choice == GenericArtChoice(biome: "museum", climate: .temperate, variant: 4))
    }

    @Test func museumVariantsRemainStableByPlaceID() throws {
        let available = ["museum_temperate": Array(1...8)]
        let fixture = place("wd:Q1")
        let first = try #require(GenericArtChoice.pick(for: fixture, available: available))
        let again = try #require(GenericArtChoice.pick(for: fixture, available: available))
        // Existing stable FNV-1a golden fixture wd:Q1 picks index 2 from eight variants.
        #expect(first == GenericArtChoice(biome: "museum", climate: .temperate, variant: 3))
        #expect(again == first)
    }

    @Test func absentOrEmptyMuseumArtFallsBackToExistingBiome() throws {
        let fixture = place(biome: .historic, latitude: 60)
        for available in [["historic_temperate": [6]], ["museum_boreal": [], "historic_temperate": [6]]] {
            let choice = try #require(GenericArtChoice.pick(for: fixture, available: available))
            #expect(choice == GenericArtChoice(biome: "historic", climate: .temperate, variant: 6))
        }
        #expect(GenericArtChoice.pick(for: fixture, available: [:]) == nil)
    }

    @Test func museumArtDoesNotChangeLakeOrUnmappedSubtypeChoices() throws {
        let available = ["museum_temperate": [3], "lake_temperate": [5], "city_temperate": [7]]
        let lake = try #require(GenericArtChoice.pick(for: place(subtype: "lake", biome: .lake), available: available))
        let other = try #require(GenericArtChoice.pick(for: place(subtype: "landmark"), available: available))
        #expect(lake == GenericArtChoice(biome: "lake", climate: .temperate, variant: 5))
        #expect(other == GenericArtChoice(biome: "city", climate: .temperate, variant: 7))
    }
}
