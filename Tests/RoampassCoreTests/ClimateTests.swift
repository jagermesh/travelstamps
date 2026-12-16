import Testing
import Foundation
@testable import RoampassCore

// MARK: - Climate

struct ClimateTests {
    @Test func rawValuesAreExactlyTheFiveNames() {
        #expect(Climate.allCases.map(\.rawValue).sorted()
                == ["boreal", "polar", "subtropical", "temperate", "tropical"])
        #expect(Climate(rawValue: "polar") == .polar)
        #expect(Climate(rawValue: "tropical") == .tropical)
    }

    @Test(arguments: [
        (0.0, Climate.tropical), (22.999, .tropical),
        (23.0, .subtropical), (34.999, .subtropical),
        (35.0, .temperate), (49.999, .temperate), (50.0, .temperate), (50.09, .temperate), (54.999, .temperate),
        (55.0, .boreal), (65.999, .boreal), (66.0, .boreal),
        (66.001, .polar), (90.0, .polar),
    ])
    func boundaryLatitudesNorth(latitude: Double, expected: Climate) {
        #expect(Climate.climate(latitude: latitude) == expected)
    }

    @Test(arguments: [
        (-0.0, Climate.tropical), (-22.999, .tropical),
        (-23.0, .subtropical), (-34.999, .subtropical),
        (-35.0, .temperate), (-49.999, .temperate), (-50.0, .temperate), (-54.999, .temperate),
        (-55.0, .boreal), (-65.999, .boreal), (-66.0, .boreal),
        (-66.001, .polar), (-90.0, .polar),
    ])
    func southernHemisphereMirrorsNorth(latitude: Double, expected: Climate) {
        #expect(Climate.climate(latitude: latitude) == expected)
        #expect(Climate.climate(latitude: latitude) == Climate.climate(latitude: -latitude))
    }

    @Test func outOfRangeLatitudeIsClampedToPole() {
        #expect(Climate.climate(latitude: 100) == .polar)
        #expect(Climate.climate(latitude: -100) == .polar)
        #expect(Climate.climate(latitude: 1000) == .polar)
        #expect(Climate.climate(latitude: .infinity) == .polar)
        #expect(Climate.climate(latitude: -.infinity) == .polar)
    }

    @Test func nanLatitudeIsTemperate() {
        #expect(Climate.climate(latitude: .nan) == .temperate)
    }

    @Test func placeClimateUsesThePlaceLatitude() {
        func place(_ lat: Double) -> Place {
            Place(id: "wd:Q1", name: "X", countryCodes: ["US"], kind: .national, subtype: "x",
                  biome: .forest, latitude: lat, longitude: 0)
        }
        #expect(place(64.8).climate == .boreal)
        #expect(place(51.5).climate == .temperate, "London latitude")
        #expect(place(55.75).climate == .boreal, "Moscow latitude")
        #expect(place(-41.3).climate == .temperate)
        #expect(place(-0.5).climate == .tropical)
        #expect(place(78).climate == .polar)
        #expect(place(30).climate == .subtropical)
    }
}

// MARK: - GenericArtChoice

struct GenericArtChoiceTests {
    static let eight = Array(1...8)

    /// Fallback fixture helper: only the given climates exist for forest.
    static func forest(_ climates: [Climate]) -> [String: [Int]] {
        Dictionary(uniqueKeysWithValues: climates.map { ("forest_\($0.rawValue)", [1, 2, 3]) })
    }

    @Test func exactKeyIsUsed() throws {
        let avail = ["forest_boreal": Self.eight, "forest_temperate": [1, 2]]
        let r = try #require(GenericArtChoice.pick(biome: "forest", climate: .boreal,
                                                   placeID: "wd:Q85", available: avail))
        #expect(r.biome == "forest")
        #expect(r.climate == .boreal)
        #expect(Self.eight.contains(r.variant))
    }

    @Test func variantComesFromTheChosenKeyOnly() throws {
        let avail = ["forest_boreal": [41, 42], "forest_temperate": [7]]
        for i in 0..<50 {
            let r = try #require(GenericArtChoice.pick(biome: "forest", climate: .boreal,
                                                       placeID: "wd:Q\(i)", available: avail))
            #expect([41, 42].contains(r.variant))
        }
    }

    @Test func fallsBackToNearestWarmerClimate() throws {
        let r = try #require(GenericArtChoice.pick(biome: "forest", climate: .polar, placeID: "a",
                                                   available: Self.forest([.temperate, .tropical])))
        #expect(r.climate == .temperate)
    }

    @Test func fallsBackToNearestColderClimate() throws {
        let r = try #require(GenericArtChoice.pick(biome: "forest", climate: .tropical, placeID: "a",
                                                   available: Self.forest([.polar, .boreal])))
        #expect(r.climate == .boreal)
    }

    @Test func nearestWinsOverFartherOnTheOtherSide() throws {
        // wanted subtropical: tropical is 1 away, boreal is 2 away.
        let r = try #require(GenericArtChoice.pick(biome: "forest", climate: .subtropical, placeID: "a",
                                                   available: Self.forest([.boreal, .tropical])))
        #expect(r.climate == .tropical)
    }

    @Test func tieBetweenBorealNeighboursPrefersTemperate() throws {
        // wanted boreal: polar and temperate are both 1 away; the one nearer to temperate wins.
        let r = try #require(GenericArtChoice.pick(biome: "forest", climate: .boreal, placeID: "a",
                                                   available: Self.forest([.polar, .temperate])))
        #expect(r.climate == .temperate)
    }

    @Test func tieBetweenSubtropicalNeighboursPrefersTemperate() throws {
        // wanted subtropical: temperate and tropical are both 1 away.
        let r = try #require(GenericArtChoice.pick(biome: "forest", climate: .subtropical, placeID: "a",
                                                   available: Self.forest([.temperate, .tropical])))
        #expect(r.climate == .temperate)
    }

    @Test func missingBiomeReturnsNil() {
        let avail = ["forest_boreal": Self.eight]
        #expect(GenericArtChoice.pick(biome: "desert", climate: .boreal, placeID: "a", available: avail) == nil)
        #expect(GenericArtChoice.pick(biome: "forest", climate: .boreal, placeID: "a", available: [:]) == nil)
    }

    @Test func emptyVariantListCountsAsNoEntry() {
        #expect(GenericArtChoice.pick(biome: "forest", climate: .boreal, placeID: "a",
                                      available: ["forest_boreal": []]) == nil)
    }

    @Test func similarBiomeNamesDoNotLeakIntoEachOther() {
        // "forest" must not match keys of another biome.
        let avail = ["mountain_boreal": Self.eight, "lake_temperate": Self.eight]
        #expect(GenericArtChoice.pick(biome: "forest", climate: .boreal, placeID: "a", available: avail) == nil)
    }

    @Test(arguments: [
        ("canyon", "canyon"), ("river", "canyon"), ("waterfall", "waterfall"),
        ("wetland", "wetland"), ("lake", "lake"),
        ("plains", "plains"), ("grassland", "plains"), ("savanna", "plains"),
        ("coast", "coast"), ("island", "coast"), ("beach", "coast"),
        ("forest", "forest"), ("mountain", "mountain"), ("desert", "desert"),
        ("glacier", "glacier"), ("volcano", "volcano"), ("city", "city"),
        ("cave", "cave"), ("historic", "historic"), ("monument", "monument"),
    ])
    func aliasesMapToArtCategory(biome: String, category: String) throws {
        let avail = ["\(category)_temperate": Self.eight]
        let r = try #require(GenericArtChoice.pick(biome: biome, climate: .temperate,
                                                   placeID: "wd:Q1", available: avail))
        #expect(r.biome == category)
        #expect(r.climate == .temperate)
    }

    @Test func unmappedBiomesReturnNil() {
        let avail = ["forest_temperate": Self.eight, "coast_temperate": Self.eight, "city_temperate": Self.eight,
                     "cave_temperate": Self.eight, "historic_temperate": Self.eight]
        for b in ["unknown", ""] {
            #expect(GenericArtChoice.pick(biome: b, climate: .temperate, placeID: "a", available: avail) == nil,
                    "biome \(b)")
        }
    }

    @Test func sameInputGivesSameOutputAcross1000IDs() {
        let avail = ["forest_boreal": Self.eight, "forest_temperate": Self.eight]
        for i in 0..<1000 {
            let id = "wd:Q\(i * 7 + 3)"
            let a = GenericArtChoice.pick(biome: "forest", climate: .boreal, placeID: id, available: avail)
            let b = GenericArtChoice.pick(biome: "forest", climate: .boreal, placeID: id, available: avail)
            #expect(a?.variant == b?.variant)
            #expect(a?.climate == b?.climate)
            #expect(a?.biome == b?.biome)
        }
    }

    @Test func variantsAreEvenlyDistributed() {
        var counts: [Int: Int] = [:]
        let avail = ["forest_boreal": Self.eight]
        for i in 0..<2000 {
            if let r = GenericArtChoice.pick(biome: "forest", climate: .boreal,
                                             placeID: "wd:Q\(i)", available: avail) {
                counts[r.variant, default: 0] += 1
            }
        }
        for v in Self.eight { #expect((counts[v] ?? 0) >= 150, "variant \(v): \(counts[v] ?? 0)") }
        #expect(Set(counts.keys) == Set(Self.eight))
    }

    // Golden values: FNV-1a 64-bit over UTF-8 bytes, index = hash % count. A place must always show the
    // same picture, so these must never change. (hash("wd:Q1") = 3854892320712130586,
    // hash("tsp:yellowstone") = 11929575434388055003, hash("") = 14695981039346656037.)
    @Test func goldenWd1With8Variants() throws {
        let r = try #require(GenericArtChoice.pick(biome: "forest", climate: .boreal, placeID: "wd:Q1",
                                                   available: ["forest_boreal": Array(1...8)]))
        #expect(r.variant == 3)  // index 2
    }

    @Test func goldenYellowstoneWith3Variants() throws {
        let r = try #require(GenericArtChoice.pick(biome: "forest", climate: .boreal, placeID: "tsp:yellowstone",
                                                   available: ["forest_boreal": [10, 20, 30]]))
        #expect(r.variant == 20)  // index 1
    }

    @Test func goldenEmptyIDUsesFNVOffsetBasis() throws {
        let r = try #require(GenericArtChoice.pick(biome: "forest", climate: .boreal, placeID: "",
                                                   available: ["forest_boreal": [1, 2, 3, 4, 5]]))
        #expect(r.variant == 3)  // 14695981039346656037 % 5 == 2
    }

    @Test func goldenUsesListValuesNotNumbersOfIndex() throws {
        let r = try #require(GenericArtChoice.pick(biome: "forest", climate: .boreal, placeID: "wd:Q85",
                                                   available: ["forest_boreal": [5, 6, 7, 8, 9, 10, 11, 12]]))
        #expect(r.variant == 5)  // hash("wd:Q85") % 8 == 0
    }

    @Test func caveWithTemperateAvailableMapsToItself() throws {
        let r = try #require(GenericArtChoice.pick(biome: "cave", climate: .temperate, placeID: "wd:Q1",
                                                   available: ["cave_temperate": [1, 2, 3]]))
        #expect(r.biome == "cave"); #expect(r.climate == .temperate)
        #expect([1, 2, 3].contains(r.variant))
    }

    @Test func caveFallsBackToTemperateFromAnyClimate() throws {
        for c in Climate.allCases {
            let r = try #require(GenericArtChoice.pick(biome: "cave", climate: c, placeID: "wd:Q1",
                                                       available: ["cave_temperate": [1, 2, 3]]))
            #expect(r.climate == .temperate)
        }
    }

    @Test func historicBorealPlaceFallsBackToNearestTemperate() throws {
        let avail = ["historic_temperate": [1, 2, 3], "historic_subtropical": [1, 2, 3], "historic_tropical": [1, 2, 3]]
        let r = try #require(GenericArtChoice.pick(biome: "historic", climate: .boreal, placeID: "wd:Q1",
                                                   available: avail))
        #expect(r.biome == "historic"); #expect(r.climate == .temperate)
    }

    @Test func historicPolarPlaceFallsBackToTemperate() throws {
        let avail = ["historic_temperate": [1, 2, 3], "historic_subtropical": [1, 2, 3], "historic_tropical": [1, 2, 3]]
        #expect(GenericArtChoice.pick(biome: "historic", climate: .polar, placeID: "wd:Q1", available: avail)?.climate == .temperate)
    }

    @Test func monumentExactAndFallback() throws {
        let avail = ["monument_temperate": [1, 2, 3]]
        let a = try #require(GenericArtChoice.pick(biome: "monument", climate: .temperate, placeID: "x", available: avail))
        #expect(a.biome == "monument"); #expect(a.climate == .temperate)
        #expect(GenericArtChoice.pick(biome: "monument", climate: .tropical, placeID: "x", available: avail)?.climate == .temperate)
    }

    @Test func realCatalogBiomesMapOrReturnNil() throws {
        let catalog = try CatalogDataTests.load()
        let biomes = Set(catalog.places.map { $0.biome.rawValue })
        #expect(!biomes.isEmpty)
        let categories = ["forest", "mountain", "desert", "glacier", "volcano", "city",
                          "canyon", "wetland", "lake", "plains", "coast", "cave", "historic", "monument"]
        var avail: [String: [Int]] = [:]
        for c in categories { for cl in Climate.allCases { avail["\(c)_\(cl.rawValue)"] = [1, 2, 3] } }
        for b in biomes.sorted() {
            let r = GenericArtChoice.pick(biome: b, climate: .temperate, placeID: "wd:Q1", available: avail)
            #expect(r != nil, "catalog biome \(b) should map to an art category")
            if let r { #expect(categories.contains(r.biome), "\(b) -> \(r.biome)") }
        }
    }
}

// MARK: - GenericArtName

struct GenericArtNameTests {
    @Test func parsesPNGAndHEIC() throws {
        let a = try #require(GenericArtName.parse("forest_boreal_03.png"))
        #expect(a.biome == "forest"); #expect(a.climate == .boreal); #expect(a.variant == 3)
        let b = try #require(GenericArtName.parse("forest_boreal_03.heic"))
        #expect(b.biome == "forest"); #expect(b.climate == .boreal); #expect(b.variant == 3)
    }

    @Test func extensionIsCaseInsensitive() throws {
        #expect(GenericArtName.parse("coast_tropical_08.PNG")?.variant == 8)
        #expect(GenericArtName.parse("coast_tropical_08.HeIc")?.climate == .tropical)
    }

    @Test func variantAcceptsOneOrTwoDigits() {
        #expect(GenericArtName.parse("lake_temperate_1.png")?.variant == 1)
        #expect(GenericArtName.parse("lake_temperate_01.png")?.variant == 1)
        #expect(GenericArtName.parse("lake_temperate_12.png")?.variant == 12)
        #expect(GenericArtName.parse("lake_temperate_99.png")?.variant == 99)
    }

    @Test func parsesEveryClimate() {
        for c in Climate.allCases {
            #expect(GenericArtName.parse("desert_\(c.rawValue)_02.png")?.climate == c)
        }
    }

    @Test(arguments: [
        "forest_arctic_01.png",      // unknown climate
        "forest_01.png",             // missing climate
        "forest_boreal.png",         // missing variant
        "_boreal_01.png",            // missing biome
        "forest__01.png",            // empty climate
        "forest_boreal_.png",        // empty variant
        "forest_boreal_01_extra.png",// extra part
        "a_forest_boreal_01.png",    // extra part
        "forest_boreal_ab.png",      // non-numeric
        "forest_boreal_1a.png",      // non-numeric
        "forest_boreal_-1.png",      // negative
        "forest_boreal_00.png",      // below 1
        "forest_boreal_100.png",     // three digits
        "forest_boreal_001.png",     // three digits
        "forest_boreal_03.jpg",      // unsupported extension
        "forest_boreal_03",          // no extension
        "forest_boreal_03.png.png",  // double extension
        "",
        ".png",
    ])
    func rejectsMalformedNames(name: String) {
        #expect(GenericArtName.parse(name) == nil, "\(name)")
    }

    @Test func climateNameIsCaseSensitiveLowercase() {
        // Catalog names are lowercase; an uppercase climate is not one of the known raw values.
        #expect(GenericArtName.parse("forest_Boreal_01.png") == nil)
    }

    static let genericDir = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Art/generic")

    static func imageFiles() -> [String]? {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: genericDir.path) else { return nil }
        return names.filter {
            let e = ($0 as NSString).pathExtension.lowercased()
            return !$0.hasPrefix(".") && (e == "png" || e == "heic")
        }
    }

    @Test func allFilesInArtGenericParse() throws {
        guard let files = Self.imageFiles() else { return }
        let unparsed = files.filter { GenericArtName.parse($0) == nil }.sorted()
        #expect(unparsed.isEmpty, "names that do not parse: \(unparsed)")
        var byKey: [String: [Int]] = [:]
        for f in files { if let p = GenericArtName.parse(f) { byKey["\(p.biome)_\(p.climate.rawValue)", default: []].append(p.variant) } }
        for (k, v) in byKey { #expect(v.sorted() == Array(1...v.count), "gap in \(k): \(v.sorted())") }
    }

    @Test func genericJSONRegistryMatchesFolder() throws {
        let json = Self.genericDir.appendingPathComponent("generic.json")
        guard let data = try? Data(contentsOf: json), let files = Self.imageFiles() else { return }
        struct Entry: Decodable { let biome: String; let climate: String; let file: String }
        let entries = try JSONDecoder().decode([Entry].self, from: data)
        var problems: [String] = []
        for e in entries {
            if !files.contains(e.file) { problems.append("missing file: \(e.file)"); continue }
            guard let p = GenericArtName.parse(e.file) else { problems.append("unparseable: \(e.file)"); continue }
            if p.biome != e.biome || p.climate.rawValue != e.climate {
                problems.append("\(e.file): registry \(e.biome)/\(e.climate) vs name \(p.biome)/\(p.climate.rawValue)")
            }
        }
        let registered = Set(entries.map(\.file))
        for f in files where !registered.contains(f) { problems.append("not in registry: \(f)") }
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test(arguments: [("wd:Q4315066", "Sloboda National Nature Park", Climate.temperate), ("wd:Q84", "London", .temperate),
                      ("wd:Q64", "Berlin", .temperate), ("wd:Q1899", "Kyiv", .temperate), ("wd:Q1085", "Prague", .temperate),
                      ("wd:Q649", "Moscow", .boreal), ("wd:Q656", "Saint Petersburg", .boreal)])
    func knownPlacesAreInTheExpectedClimateBand(_ c: (String, String, Climate)) throws {
        let catalog = try CatalogDataTests.load()
        let place = try #require(catalog.place(id: c.0), "\(c.1) (\(c.0)) missing")
        #expect(place.climate == c.2, "\(c.1) at \(place.latitude)")
    }

    @Test func aBorealPlaceOfTheNewBandFallsBackToTheNearestClimateWhenBorealArtIsMissing() {
        func forest(_ cs: [Climate]) -> [String: [Int]] { Dictionary(uniqueKeysWithValues: cs.map { ("forest_\($0.rawValue)", [1, 2, 3]) }) }
        // 56 N is boreal; with no boreal art the closest band (temperate, then polar) is used.
        #expect(Climate.climate(latitude: 56) == .boreal)
        #expect(GenericArtChoice.pick(biome: "forest", climate: .boreal, placeID: "a", available: forest([.temperate, .tropical]))?.climate == .temperate)
        // 52 N is temperate now: a place there uses temperate art when it exists.
        #expect(Climate.climate(latitude: 52) == .temperate)
        #expect(GenericArtChoice.pick(biome: "forest", climate: Climate.climate(latitude: 52), placeID: "a",
                                      available: forest([.boreal, .temperate]))?.climate == .temperate)
        // ...and the nearest band when temperate art is missing.
        #expect(GenericArtChoice.pick(biome: "forest", climate: Climate.climate(latitude: 52), placeID: "a",
                                      available: forest([.boreal, .tropical]))?.climate == .boreal)
    }
}
