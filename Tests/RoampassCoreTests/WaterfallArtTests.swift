import Testing
@testable import RoampassCore

// Generic waterfall art (Art/generic/waterfall_<climate>_NN.png). Behaviour from the owner/designer task:
//  - subtype "waterfall" selects the art category "waterfall", picked like lakes (exact climate, else nearest, FNV by place id);
//  - the biome string "waterfall" (no subtype) also maps to category "waterfall" (it used to map to canyon);
//  - rivers and other canyon-type places keep "canyon";
//  - "waterfall" is a known category (the registry test everyRegistryCategoryAndClimateIsKnownToCore needs it).
// Assumed Core API: no new names. GenericArtChoice.category(forSubtype: "waterfall") == "waterfall",
// GenericArtChoice.knownCategories contains "waterfall", pick(for:available:) and pick(biome:"waterfall",...) return biome "waterfall".
struct WaterfallArtTests {
    private func place(_ id: String = "wd:Q1", subtype: String = "waterfall", biome: Biome = .canyon, latitude: Double = 40) -> Place {
        Place(id: id, name: "Fixture", countryCodes: ["US"], kind: .landmark, subtype: subtype, biome: biome, latitude: latitude, longitude: 0)
    }
    private func avail(_ category: String, _ climates: [Climate], variants: [Int] = [1, 2, 3]) -> [String: [Int]] {
        Dictionary(uniqueKeysWithValues: climates.map { ("\(category)_\($0.rawValue)", variants) })
    }

    @Test func waterfallIsAKnownCategoryAndTheSubtypeSelectsIt() {
        #expect(GenericArtChoice.category(forSubtype: "waterfall") == "waterfall")
        #expect(GenericArtChoice.knownCategories.contains("waterfall"))
        #expect(GenericArtChoice.category(forSubtype: "Waterfall") == nil, "exact, case-sensitive like the other subtypes")
    }

    // Latitudes inside each climate band (boreal 60, polar 80, subtropical 30, temperate 45, tropical 5; mirrored in the south).
    @Test(arguments: [(Climate.polar, 80.0), (.boreal, 60.0), (.temperate, 45.0), (.subtropical, 30.0), (.tropical, 5.0), (.temperate, -45.0), (.tropical, -5.0)])
    func aWaterfallPlaceResolvesToTheWaterfallCategoryInItsOwnClimate(_ row: (Climate, Double)) throws {
        let p = place(latitude: row.1)
        try #require(p.climate == row.0, "fixture latitude \(row.1) is \(p.climate)")
        let a = avail("waterfall", Climate.allCases).merging(avail("canyon", Climate.allCases)) { $1 }
        let choice = try #require(GenericArtChoice.pick(for: p, available: a))
        #expect(choice.biome == "waterfall" && choice.climate == row.0, "\(choice)")
    }

    @Test func aWaterfallPlaceFallsBackToTheNearestWaterfallClimateLikeLakes() throws {
        // Only temperate and tropical waterfall art exist: polar/boreal go to temperate, subtropical is not asserted here.
        let a = avail("waterfall", [.temperate, .tropical]).merging(avail("canyon", Climate.allCases)) { $1 }
        for (lat, expected) in [(80.0, Climate.temperate), (60.0, .temperate), (5.0, .tropical)] {
            let choice = try #require(GenericArtChoice.pick(for: place(latitude: lat), available: a))
            #expect(choice.biome == "waterfall" && choice.climate == expected, "lat \(lat): \(choice)")
        }
        // The same fallback a lake gets with the same availability.
        let lakeA = avail("lake", [.temperate, .tropical])
        for lat in [80.0, 60.0, 30.0, 5.0] {
            let w = try #require(GenericArtChoice.pick(for: place(latitude: lat), available: a))
            let l = try #require(GenericArtChoice.pick(for: place(subtype: "lake", biome: .lake, latitude: lat), available: lakeA))
            #expect(w.climate == l.climate && w.variant == l.variant, "lat \(lat): waterfall \(w) vs lake \(l)")
        }
    }

    @Test func theVariantIsStableByPlaceIDLikeOtherCategories() throws {
        let a = ["waterfall_temperate": Array(1...8)]
        let first = try #require(GenericArtChoice.pick(for: place("wd:Q1"), available: a))
        #expect(first == GenericArtChoice(biome: "waterfall", climate: .temperate, variant: 3), "golden wd:Q1 over eight variants is index 2")
        #expect(try #require(GenericArtChoice.pick(for: place("wd:Q1"), available: a)) == first)
    }

    @Test func theBiomeWaterfallWithoutTheSubtypeMapsToWaterfallToo() throws {
        let r = try #require(GenericArtChoice.pick(biome: "waterfall", climate: .temperate, placeID: "wd:Q1", available: avail("waterfall", [.temperate])))
        #expect(r.biome == "waterfall")
        // And it no longer reaches canyon art.
        #expect(GenericArtChoice.pick(biome: "waterfall", climate: .temperate, placeID: "wd:Q1", available: avail("canyon", [.temperate])) == nil)
    }

    @Test(arguments: ["river", "canyon", "gorge", "valley"])
    func riversAndCanyonTypePlacesKeepCanyon(_ subtype: String) throws {
        let a = avail("waterfall", Climate.allCases).merging(avail("canyon", Climate.allCases)) { $1 }
        let choice = try #require(GenericArtChoice.pick(for: place(subtype: subtype, biome: .canyon), available: a))
        #expect(choice.biome == "canyon", "\(subtype): \(choice)")
        let viaBiome = try #require(GenericArtChoice.pick(biome: "river", climate: .temperate, placeID: "wd:Q1", available: a))
        #expect(viaBiome.biome == "canyon")
    }

    @Test func aWaterfallWithNoWaterfallArtFallsBackToItsBiomeArt() throws {
        let choice = try #require(GenericArtChoice.pick(for: place(), available: avail("canyon", [.temperate])))
        #expect(choice.biome == "canyon")
    }
}
