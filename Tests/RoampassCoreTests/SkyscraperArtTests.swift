import Testing
import Foundation
@testable import RoampassCore

/// `GenericArtChoice.pick(for:available:)`: skyscrapers get the "skyscraper" art category, everything else
/// keeps using its biome. Catalog subtypes are lowercase snake case, so matching is exact.
struct SkyscraperArtTests {
    private func place(_ id: String, subtype: String = "skyscraper", biome: String = "city",
                       lat: Double = 40) throws -> Place {
        let json = "{\"id\":\"\(id)\",\"name\":\"N \(id)\",\"countryCodes\":[\"US\"],\"kind\":\"landmark\","
            + "\"subtype\":\"\(subtype)\",\"biome\":\"\(biome)\",\"latitude\":\(lat),\"longitude\":0}"
        return try #require(try TestFixtures.catalog(places: [json]).places.first)
    }

    private func sky(_ climates: [Climate], variants: [Int] = [1, 2, 3]) -> [String: [Int]] {
        Dictionary(uniqueKeysWithValues: climates.map { ("skyscraper_\($0.rawValue)", variants) })
    }

    private static let lat: [Climate: Double] = [.polar: 80, .boreal: 55, .temperate: 40, .subtropical: 30, .tropical: 10]

    @Test(arguments: [Climate.boreal, .temperate, .subtropical, .tropical, .polar])
    func skyscraperPicksSkyscraperCategoryWithExactClimate(_ c: Climate) throws {
        let p = try place("wd:Q1", lat: Self.lat[c]!)
        #expect(p.climate == c)
        var avail = sky(Climate.allCases, variants: [4, 5])
        avail["city_\(c.rawValue)"] = [9]
        let r = try #require(GenericArtChoice.pick(for: p, available: avail))
        #expect(r.biome == "skyscraper")
        #expect(r.climate == c)
        #expect([4, 5].contains(r.variant))
    }

    @Test func southernHemisphereLatitudeUsesAbsoluteValue() throws {
        let p = try place("wd:Q2", lat: -33.9)
        let r = try #require(GenericArtChoice.pick(for: p, available: sky(Climate.allCases)))
        #expect(r.climate == .subtropical)
    }

    @Test func polarSkyscraperFallsBackToNearestClimate() throws {
        let p = try place("wd:Q3", lat: 80)
        // Real art has no polar skyscrapers: boreal is nearest.
        #expect(GenericArtChoice.pick(for: p, available: sky([.boreal, .temperate, .subtropical, .tropical]))?.climate == .boreal)
        #expect(GenericArtChoice.pick(for: p, available: sky([.temperate, .tropical]))?.climate == .temperate)
        #expect(GenericArtChoice.pick(for: p, available: sky([.tropical]))?.climate == .tropical)
    }

    @Test func equidistantFallbackGoesToTheClimateNearerTemperate() throws {
        // Wanted boreal; polar and temperate are both one step away: temperate is nearer temperate.
        let boreal = try place("wd:Q4", lat: 55)
        #expect(GenericArtChoice.pick(for: boreal, available: sky([.polar, .temperate]))?.climate == .temperate)
        // Wanted subtropical; temperate and tropical: temperate.
        let subtropical = try place("wd:Q5", lat: 30)
        #expect(GenericArtChoice.pick(for: subtropical, available: sky([.temperate, .tropical]))?.climate == .temperate)
    }

    @Test func temperateWithOnlyTheTwoEquidistantNeighboursPicksTheColderOne() throws {
        let p = try place("wd:Q6", lat: 40)
        #expect(GenericArtChoice.pick(for: p, available: sky([.boreal, .subtropical]))?.climate == .boreal)
    }

    @Test func variantIsDeterministicPerIdAndComesFromTheList() throws {
        let avail = sky([.temperate], variants: [3, 7, 11, 12])
        let first = try #require(GenericArtChoice.pick(for: try place("wd:Q7"), available: avail))
        let again = try #require(GenericArtChoice.pick(for: try place("wd:Q7"), available: avail))
        #expect(first == again)
        var seen = Set<Int>()
        for i in 0..<60 {
            let r = try #require(GenericArtChoice.pick(for: try place("wd:Q\(i)"), available: avail))
            #expect([3, 7, 11, 12].contains(r.variant))
            seen.insert(r.variant)
        }
        #expect(seen.count > 1)
    }

    @Test func variantMatchesTheBiomeBasedPickForTheSameId() throws {
        let avail = sky([.temperate], variants: [1, 2, 3, 4, 5])
        let p = try place("tsp:abc")
        let viaPlace = try #require(GenericArtChoice.pick(for: p, available: avail))
        let viaBiome = try #require(GenericArtChoice.pick(biome: "city", climate: .temperate, placeID: "tsp:abc",
                                                          available: ["city_temperate": [1, 2, 3, 4, 5]]))
        #expect(viaPlace.variant == viaBiome.variant)
    }

    @Test(arguments: ["tower", "landmark", "cathedral"])
    func nonSkyscraperCityPlacesStillUseTheCityCategory(_ subtype: String) throws {
        let p = try place("wd:Q8", subtype: subtype, biome: "city")
        let avail = sky(Climate.allCases).merging(["city_temperate": [2]]) { a, _ in a }
        let r = try #require(GenericArtChoice.pick(for: p, available: avail))
        #expect(r.biome == "city")
        #expect(r.climate == .temperate)
        #expect(r.variant == 2)
    }

    @Test(arguments: ["forest", "mountain", "coast", "desert", "canyon"])
    func otherBiomesAreUnaffected(_ biome: String) throws {
        let p = try place("wd:Q9", subtype: "national_park", biome: biome)
        let expected = GenericArtChoice.pick(biome: biome, climate: .temperate, placeID: "wd:Q9",
                                             available: ["\(biome)_temperate": [1, 2, 3]])
        let avail = sky(Climate.allCases).merging(["\(biome)_temperate": [1, 2, 3]]) { a, _ in a }
        #expect(GenericArtChoice.pick(for: p, available: avail) == expected)
        #expect(expected != nil)
    }

    @Test func biomeAliasStillWorksThroughTheBiomePick() {
        // "river" is only an alias in the category table, not a catalog Biome.
        let r = GenericArtChoice.pick(biome: "river", climate: .temperate, placeID: "x", available: ["canyon_temperate": [1]])
        #expect(r?.biome == "canyon")
    }

    @Test(arguments: ["skyscrapers", "Skyscraper", "SKYSCRAPER", "sky_scraper", "skyscraper ", " skyscraper", "skyscraper_tower"])
    func subtypeMatchingIsExact(_ subtype: String) throws {
        let p = try place("wd:Q10", subtype: subtype, biome: "city")
        let avail = sky(Climate.allCases).merging(["city_temperate": [6]]) { a, _ in a }
        let r = try #require(GenericArtChoice.pick(for: p, available: avail))
        #expect(r.biome == "city", "subtype '\(subtype)'")
    }

    @Test func skyscraperWithoutSkyscraperFilesFallsBackToCity() throws {
        let p = try place("wd:Q11", lat: 10)
        let avail = ["city_tropical": [1, 2], "forest_tropical": [1]]
        let r = try #require(GenericArtChoice.pick(for: p, available: avail))
        #expect(r.biome == "city")
        #expect(r.climate == .tropical)
        // City fallback also uses nearest climate.
        let far = try #require(GenericArtChoice.pick(for: p, available: ["city_temperate": [4]]))
        #expect(far.biome == "city")
        #expect(far.climate == .temperate)
        #expect(far.variant == 4)
    }

    @Test func emptySkyscraperListsCountAsNoFiles() throws {
        let p = try place("wd:Q12", lat: 40)
        let r = try #require(GenericArtChoice.pick(for: p, available: ["skyscraper_temperate": [], "city_temperate": [1]]))
        #expect(r.biome == "city")
    }

    @Test func skyscraperFilesInAnyClimateBeatCityFilesInTheExactClimate() throws {
        let p = try place("wd:Q13", lat: 40)
        let r = try #require(GenericArtChoice.pick(for: p, available: ["skyscraper_tropical": [1], "city_temperate": [1]]))
        #expect(r.biome == "skyscraper")
        #expect(r.climate == .tropical)
    }

    @Test func noArtForEitherCategoryGivesNil() throws {
        let p = try place("wd:Q14")
        #expect(GenericArtChoice.pick(for: p, available: ["forest_temperate": [1], "cave_temperate": [1]]) == nil)
    }

    @Test func emptyAvailableGivesNil() throws {
        #expect(GenericArtChoice.pick(for: try place("wd:Q15"), available: [:]) == nil)
        #expect(GenericArtChoice.pick(for: try place("wd:Q16", subtype: "tower"), available: [:]) == nil)
        #expect(GenericArtChoice.pick(for: try place("wd:Q17", subtype: "x", biome: "forest"), available: [:]) == nil)
    }

    @Test func aTowerWithOnlySkyscraperArtAvailableGivesNil() throws {
        let p = try place("wd:Q18", subtype: "tower", biome: "city")
        #expect(GenericArtChoice.pick(for: p, available: sky(Climate.allCases)) == nil)
    }

    // MARK: Real catalog and registry

    @Test func everyBundledSkyscraperResolvesToSkyscraperArt() throws {
        let catalog = try CatalogDataTests.load()
        let json = GenericArtNameTests.genericDir.appendingPathComponent("generic.json")
        let data = try Data(contentsOf: json)
        struct Entry: Decodable { let biome: String; let climate: String; let file: String }
        var available: [String: [Int]] = [:]
        for e in try JSONDecoder().decode([Entry].self, from: data) {
            let n = try #require(GenericArtName.parse(e.file), Comment(rawValue: "unparseable \(e.file)"))
            available["\(e.biome)_\(e.climate)", default: []].append(n.variant)
        }
        try #require(available.keys.contains { $0.hasPrefix("skyscraper_") }, "no skyscraper art registered")
        let skyscrapers = catalog.places.filter { !$0.retired && $0.subtype == "skyscraper" }
        #expect(skyscrapers.count >= 40, "only \(skyscrapers.count) skyscrapers")
        let bad = skyscrapers.filter { GenericArtChoice.pick(for: $0, available: available)?.biome != "skyscraper" }.map(\.id)
        #expect(bad.isEmpty, "not resolved to skyscraper art: \(bad.prefix(10)) (\(bad.count))")
    }

    // MARK: Subtype art categories (all mapped subtypes, not only skyscrapers)
    // Assumed Core API next to `pick(for:available:)`:
    //   GenericArtChoice.category(forSubtype: String) -> String?     // exact, case-sensitive; nil = no art-only category
    //   GenericArtChoice.knownCategories: Set<String>                // every category the app can select (biomes + subtype ones)
    // `pick(for:available:)` uses the subtype category when `available` has at least one non-empty entry in it,
    // otherwise the biome path as before. A named place-ID artwork and the sticker / postcard choice live in the
    // UI layer (BundledPlaceArt) and go through this same function; they are not testable from Core.

    static let subtypeCategories: [(String, String)] = [
        ("beach", "beach"), ("ski_resort", "ski"), ("sacred_site", "sacred"), ("airport", "airport"),
        ("theme_park", "themepark"), ("zoo", "zoo"), ("garden", "garden"), ("dive_site", "divesite"),
        ("capital", "capital"), ("city", "metropolis"), ("cave", "cavern"), ("mountain", "peak"),
        ("state_park", "statepark"), ("provincial_park", "statepark"), ("regional_park", "statepark"),
        ("skyscraper", "skyscraper"),
        // Round 4: landmark subtypes with their own art.
        ("lighthouse", "lighthouse"), ("castle", "castle"), ("bridge", "bridge"), ("archaeological_site", "ruins"),
        ("tower", "tower"), ("temple", "temple"), ("cathedral", "cathedral"), ("basilica", "basilica"),
        ("mosque", "mosque"), ("gate", "gate"),
        // Protected-area subtypes with their own art (the artist delivered one category per subtype): used whatever the biome.
        ("national_recreation_area", "nationalrecreationarea"), ("marine_protected_area", "marineprotectedarea"), ("national_forest", "nationalforest"),
        ("national_monument", "nationalmonument"), ("national_preserve", "nationalpreserve"), ("national_seashore", "nationalseashore"),
        ("nature_park", "naturepark"), ("nature_reserve", "naturereserve"), ("wilderness", "wilderness"), ("wildlife_refuge", "wildliferefuge"),
        ("museum", "museum"), ("national_park", "nationalpark"),
        ("waterfall", "waterfall"),
        // Heritage art: historic_town used to map to the "historic" biome art; it has its own category now (HeritageArtTests).
        ("historic_town", "historictown"), ("cultural_landscape", "culturallandscape"), ("industrial_heritage", "industrial"),
    ]

    /// Subtypes without an art-only category (they keep the biome art).
    static let unmappedSubtypes = ["monument", "landmark", "world_heritage", "", "x"]

    /// The nine categories delivered in round 4. The real registry must hold at least 3 images for each (no fixed totals: art is added over time).
    static let round4Categories = ["lighthouse", "castle", "bridge", "ruins", "temple", "tower", "cathedral", "mosque", "gate"]

    private func avail(_ category: String, _ climates: [Climate], variants: [Int] = [1, 2, 3]) -> [String: [Int]] {
        Dictionary(uniqueKeysWithValues: climates.map { ("\(category)_\($0.rawValue)", variants) })
    }

    @Test(arguments: subtypeCategories)
    func theMappingTableMatchesTheOwnersList(_ c: (String, String)) {
        #expect(GenericArtChoice.category(forSubtype: c.0) == c.1)
        #expect(GenericArtChoice.knownCategories.contains(c.1))
    }

    @Test(arguments: unmappedSubtypes + ["Beach", "BEACH", "beach ", " zoo", "ski", "ski_resorts", "themepark", "national park"])
    func unmappedOrInexactSubtypesHaveNoCategory(_ subtype: String) {
        #expect(GenericArtChoice.category(forSubtype: subtype) == nil, "'\(subtype)'")
    }

    @Test(arguments: subtypeCategories)
    func aMappedSubtypePicksItsCategoryWithTheExactClimate(_ c: (String, String)) throws {
        for climate in Climate.allCases {
            let p = try place("wd:Q1", subtype: c.0, biome: "forest", lat: Self.lat[climate]!)
            var available = avail(c.1, Climate.allCases, variants: [4, 5])
            available["forest_\(climate.rawValue)"] = [9]
            let r = try #require(GenericArtChoice.pick(for: p, available: available))
            #expect(r.biome == c.1 && r.climate == climate && [4, 5].contains(r.variant), "\(c.0) \(climate)")
        }
    }

    @Test(arguments: subtypeCategories)
    func aMappedSubtypeFallsBackToTheClosestClimateInsideItsCategory(_ c: (String, String)) throws {
        // Polar place, art only in boreal and tropical: boreal is closest. Biome art exists in the exact climate.
        let polar = try place("wd:Q2", subtype: c.0, biome: "forest", lat: 80)
        var available = avail(c.1, [.boreal, .tropical])
        available["forest_polar"] = [9]
        let r = try #require(GenericArtChoice.pick(for: polar, available: available))
        #expect(r.biome == c.1 && r.climate == .boreal, "\(c.0)")
        // Tropical place with only temperate art in the category: temperate, not the biome's exact tropical file.
        let tropical = try place("wd:Q3", subtype: c.0, biome: "forest", lat: 5)
        var onlyTemperate = avail(c.1, [.temperate])
        onlyTemperate["forest_tropical"] = [9]
        let t = try #require(GenericArtChoice.pick(for: tropical, available: onlyTemperate))
        #expect(t.biome == c.1 && t.climate == .temperate, "\(c.0)")
    }

    @Test(arguments: subtypeCategories)
    func theVariantIsDeterministicPerPlaceIdAndComesFromTheCategoryList(_ c: (String, String)) throws {
        let available = avail(c.1, [.temperate], variants: [3, 7, 11, 12])
        var seen = Set<Int>()
        for i in 0..<60 {
            let p = try place("wd:Q\(i)", subtype: c.0, biome: "forest", lat: 40)
            let r = try #require(GenericArtChoice.pick(for: p, available: available))
            #expect(r == GenericArtChoice.pick(for: p, available: available))
            #expect([3, 7, 11, 12].contains(r.variant))
            seen.insert(r.variant)
        }
        #expect(seen.count > 1)
    }

    @Test(arguments: subtypeCategories)
    func aCategoryWithoutArtFallsBackToTheBiomeExactlyAsBefore(_ c: (String, String)) throws {
        let p = try place("tsp:abc", subtype: c.0, biome: "forest", lat: 40)
        let biomeOnly = ["forest_temperate": [1, 2, 3], "forest_tropical": [4]]
        let expected = GenericArtChoice.pick(biome: "forest", climate: .temperate, placeID: "tsp:abc", available: biomeOnly)
        #expect(expected != nil)
        #expect(GenericArtChoice.pick(for: p, available: biomeOnly) == expected, "\(c.0)")
        // Empty lists in the category count as no art; other categories do not help either.
        var emptyCategory = biomeOnly
        for climate in Climate.allCases { emptyCategory["\(c.1)_\(climate.rawValue)"] = [] }
        emptyCategory["zoo_temperate"] = c.1 == "zoo" ? [] : [1]
        #expect(GenericArtChoice.pick(for: p, available: emptyCategory) == expected, "\(c.0) empty lists")
        #expect(GenericArtChoice.pick(for: p, available: [:]) == nil)
    }

    @Test(arguments: unmappedSubtypes)
    func unmappedSubtypesKeepTheBiomeEvenWhenEveryCategoryHasArt(_ subtype: String) throws {
        var available: [String: [Int]] = [:]
        for (_, category) in Self.subtypeCategories { for c in Climate.allCases { available["\(category)_\(c.rawValue)"] = [1, 2] } }
        available["forest_temperate"] = [7]
        let p = try place("wd:Q9", subtype: subtype, biome: "forest", lat: 40)
        let r = try #require(GenericArtChoice.pick(for: p, available: available))
        #expect(r.biome == "forest" && r.variant == 7, "'\(subtype)'")
    }

    @Test func theSameChoiceForTheSamePlaceEveryTime() throws {
        // Stickers and postcards both call pick(for:available:): equal inputs give equal outputs.
        let p = try place("wd:Q77", subtype: "beach", biome: "coast", lat: 20)
        let available = avail("beach", Climate.allCases, variants: [1, 2, 3, 4, 5])
        let all = (0..<5).map { _ in GenericArtChoice.pick(for: p, available: available) }
        #expect(Set(all.map { $0?.variant }).count == 1 && all[0] != nil)
    }

    // MARK: Real registry

    private struct RegistryEntry: Decodable { let biome: String; let climate: String; let file: String }

    /// File names of every entry in Art/generic/generic.json.
    private func registryFiles() throws -> [String] {
        let data = try Data(contentsOf: GenericArtNameTests.genericDir.appendingPathComponent("generic.json"))
        return try JSONDecoder().decode([RegistryEntry].self, from: data).map(\.file)
    }

    private func registry() throws -> [String: [Int]] {
        let data = try Data(contentsOf: GenericArtNameTests.genericDir.appendingPathComponent("generic.json"))
        var available: [String: [Int]] = [:]
        for e in try JSONDecoder().decode([RegistryEntry].self, from: data) {
            let n = try #require(GenericArtName.parse(e.file), Comment(rawValue: "unparseable \(e.file)"))
            available["\(e.biome)_\(e.climate)", default: []].append(n.variant)
        }
        return available
    }

    @Test func everyMappedCategoryHasEntriesInTheRealRegistry() throws {
        let available = try registry()
        for category in Set(Self.subtypeCategories.map(\.1)) {
            #expect(available.keys.contains { $0.hasPrefix("\(category)_") && !(available[$0] ?? []).isEmpty }, "no art for \(category)")
        }
    }

    @Test func everyRegistryCategoryAndClimateIsKnownToCore() throws {
        let available = try registry()
        let climates = Set(Climate.allCases.map(\.rawValue))
        // Reachable categories: what each catalog biome selects, plus the subtype categories.
        var reachable = Set(Self.subtypeCategories.map(\.1)).union(GenericArtChoice.cityRegionCategories.keys)   // cities choose their region category by country
        var everything = available
        for b in Biome.allCases { for c in Climate.allCases { everything["\(b.rawValue)_\(c.rawValue)"] = [1] } }
        for b in Biome.allCases {
            if let r = GenericArtChoice.pick(biome: b.rawValue, climate: .temperate, placeID: "x", available: everything) { reachable.insert(r.biome) }
        }
        for key in available.keys {
            let parts = key.split(separator: "_").map(String.init)
            #expect(parts.count == 2 && climates.contains(parts[1]), "bad registry key \(key)")
            #expect(reachable.contains(parts[0]), "orphan category '\(parts[0])': the app can never select it")
            #expect(GenericArtChoice.knownCategories.contains(parts[0]), "unknown category '\(parts[0])'")
        }
        #expect(GenericArtChoice.knownCategories.isSuperset(of: reachable))
    }

    @Test func everyRealPlaceOfAMappedSubtypeGetsItsCategoryArt() throws {
        let catalog = try CatalogDataTests.load()
        let available = try registry()
        // "city" is chosen by the country's style region (CityRegionArtTests), so it is not checked against one fixed category here.
        for (subtype, category) in Self.subtypeCategories where subtype != "city" {
            let places = catalog.places.filter { !$0.retired && $0.subtype == subtype }
            #expect(!places.isEmpty, "no real place of subtype \(subtype): the check would be vacuous")
            let bad = places.filter { GenericArtChoice.pick(for: $0, available: available)?.biome != category }.map(\.id)
            #expect(bad.isEmpty, "\(subtype) -> \(category): \(bad.prefix(5)) (\(bad.count) of \(places.count))")
        }
        // Places of unmapped subtypes keep their biome category.
        let unmapped = catalog.places.filter { !$0.retired && GenericArtChoice.category(forSubtype: $0.subtype) == nil }
        let wrong = unmapped.filter { p in
            guard let r = GenericArtChoice.pick(for: p, available: available) else { return false }
            return r.biome != GenericArtChoice.pick(biome: p.biome.rawValue, climate: p.climate, placeID: p.id, available: available)?.biome
        }
        #expect(wrong.isEmpty, "unmapped subtype places not on their biome art: \(wrong.prefix(5).map { $0.id })")
    }

    @Test func theNineRound4CategoriesHaveTheirImagesInTheRealRegistry() throws {
        let available = try registry()
        for category in Self.round4Categories {
            let count = available.filter { $0.key.hasPrefix("\(category)_") }.values.reduce(0) { $0 + $1.count }
            #expect(count >= 3, "\(category): \(count) images")
            #expect(GenericArtChoice.knownCategories.contains(category))
        }
        #expect(Set(Self.subtypeCategories.map(\.1)).isSuperset(of: Set(Self.round4Categories)))
    }

    @Test func everyNewSubtypeHasRealCatalogPlacesAndTheyAllPickTheirCategory() throws {
        let catalog = try CatalogDataTests.load()
        let available = try registry()
        let newSubtypes = ["lighthouse", "castle", "bridge", "archaeological_site", "tower", "temple", "cathedral", "basilica", "mosque", "gate"]
        var counts: [String: Int] = [:]
        for subtype in newSubtypes {
            let places = catalog.places.filter { !$0.retired && $0.subtype == subtype }.sorted { $0.id < $1.id }
            counts[subtype] = places.count
            #expect(!places.isEmpty, "no catalog place with subtype \(subtype)")
            let category = try #require(GenericArtChoice.category(forSubtype: subtype), "unmapped: \(subtype)")
            for p in places {
                let r = try #require(GenericArtChoice.pick(for: p, available: available), "no art for \(p.id)")
                #expect(r.biome == category, "\(p.id) (\(subtype)) got \(r.biome), want \(category)")
                let again = GenericArtChoice.pick(for: p, available: available)
                #expect(r == again, "deterministic for \(p.id)")
            }
        }
        // Reference counts of the current catalog (non-retired): a drop means places lost their subtype.
        #expect((counts["lighthouse"] ?? 0) >= 40 && (counts["castle"] ?? 0) >= 150 && (counts["bridge"] ?? 0) >= 100)
        #expect((counts["archaeological_site"] ?? 0) >= 120 && (counts["tower"] ?? 0) >= 30 && (counts["temple"] ?? 0) >= 30)
        #expect((counts["cathedral"] ?? 0) >= 6 && (counts["basilica"] ?? 0) >= 1 && (counts["mosque"] ?? 0) >= 10 && (counts["gate"] ?? 0) >= 10)
    }

    @Test func olderMappingsStillBehaveWithTheNewCategoriesPresent() throws {
        let available = try registry()
        func pick(_ subtype: String, biome: String = "city", lat: Double = 40) throws -> GenericArtChoice? {
            GenericArtChoice.pick(for: try place("wd:Q42", subtype: subtype, biome: biome, lat: lat), available: available)
        }
        #expect(try pick("beach", biome: "coast")?.biome == "beach")
        #expect(try pick("capital")?.biome == "capital")
        // A city whose country is in no region group (the fixture place is in the US) still falls back to metropolis; with the real region files in the
        // registry the US fixture gets its region category. Both cases are pinned in CityRegionArtTests.
        let usCity = try pick("city")
        #expect(usCity?.biome == "citynamerica" && GenericArtChoice.cityCategory(forCountry: "US") == "citynamerica", "\(String(describing: usCity))")
        #expect(try pick("mountain", biome: "mountain")?.biome == "peak")
        #expect(try pick("skyscraper")?.biome == "skyscraper")
        #expect(try pick("cave", biome: "cave")?.biome == "cavern")
        #expect(try pick("state_park", biome: "forest")?.biome == "statepark")
        // National parks have their own category now; unmapped subtypes keep their biome.
        #expect(try pick("national_park", biome: "forest")?.biome == "nationalpark")
        #expect(try pick("monument", biome: "forest")?.biome == "forest")
    }

    // MARK: national recreation areas

    @Test(arguments: ["forest", "desert", "coast", "mountain", "canyon", "city", "cave", "wetland"], Climate.allCases)
    func aNationalRecreationAreaGetsParkSceneryInEveryBiomeAndClimate(biome: String, climate: Climate) throws {
        let p = try place("wd:Q1456206", subtype: "national_recreation_area", biome: biome, lat: Self.lat[climate]!)
        var available = avail("nationalrecreationarea", Climate.allCases, variants: [1, 2])
        for b in ["forest", "desert", "coast", "mountain", "canyon", "city", "cave", "wetland"] {
            for c in Climate.allCases { available["\(b)_\(c.rawValue)"] = [7] }
        }
        let r = try #require(GenericArtChoice.pick(for: p, available: available))
        #expect(r.biome == "nationalrecreationarea" && r.climate == climate, "\(biome) \(climate)")
    }

    @Test(arguments: ["monument", "world_heritage"])
    func otherNationalSubtypesStillFallBackToTheBiome(_ subtype: String) throws {
        var available = avail("statepark", Climate.allCases)
        for c in Climate.allCases { available["forest_\(c.rawValue)"] = [3] }
        let p = try place("wd:Q9", subtype: subtype, biome: "forest")
        let r = try #require(GenericArtChoice.pick(for: p, available: available))
        #expect(r.biome == "forest")
        #expect(GenericArtChoice.category(forSubtype: subtype) == nil)
    }

    @Test func recreationAreaMappingIsAKnownGenericCategory() throws {
        #expect(GenericArtChoice.category(forSubtype: "national_recreation_area") == "nationalrecreationarea")
        #expect(GenericArtChoice.knownCategories.contains("nationalrecreationarea"))
    }

    @Test func ownArtForRecreationAreasResolvesInTheRealRegistry() throws {
        let available = try registry()
        let p = try place("wd:Q1456206", subtype: "national_recreation_area", biome: "forest", lat: 37.8)
        let r = try #require(GenericArtChoice.pick(for: p, available: available))
        #expect(r.biome == "nationalrecreationarea")
        #expect(available["nationalrecreationarea_\(r.climate.rawValue)"]?.contains(r.variant) == true)
    }

    @Test func nationalForestUsesItsOwnArtInTheRealRegistry() throws {
        let available = try registry()
        let p = try place("wd:Q5", subtype: "national_forest", biome: "forest", lat: 45)
        let r = try #require(GenericArtChoice.pick(for: p, available: available))
        #expect(r.biome == "nationalforest" && available["nationalforest_\(r.climate.rawValue)"]?.contains(r.variant) == true)
    }

    @Test func everyRealRecreationAreaGetsParkArt() throws {
        let catalog = try CatalogDataTests.load()
        let available = try registry()
        let places = catalog.places.filter { !$0.retired && $0.subtype == "national_recreation_area" }
        #expect(places.count >= 40)
        let bad = places.filter { GenericArtChoice.pick(for: $0, available: available)?.biome != "nationalrecreationarea" }.map(\.id)
        #expect(bad.isEmpty, "\(bad.prefix(5)) (\(bad.count) of \(places.count))")
        let golden = try #require(catalog.place(id: "wd:Q1456206"))
        #expect(GenericArtChoice.pick(for: golden, available: available)?.biome == "nationalrecreationarea")
    }

    // MARK: The eleven protected-area and basilica categories

    /// The artist's categories and what the real registry holds for each (verified against Art/generic/generic.json): climate groups present.
    /// basilica has only temperate and nationalseashore only subtropical + temperate; marineprotectedarea, naturepark and naturereserve have all five climates (553 images).
    private static let elevenCategories: [(subtype: String, category: String, climates: Set<Climate>)] = [
        ("basilica", "basilica", [.temperate]),
        ("marine_protected_area", "marineprotectedarea", [.polar, .boreal, .subtropical, .temperate, .tropical]),
        ("national_forest", "nationalforest", [.boreal, .subtropical, .temperate]),
        ("national_monument", "nationalmonument", [.boreal, .subtropical, .temperate, .tropical]),
        ("national_preserve", "nationalpreserve", [.boreal, .subtropical, .temperate]),
        ("national_recreation_area", "nationalrecreationarea", [.boreal, .subtropical, .temperate]),
        ("national_seashore", "nationalseashore", [.subtropical, .temperate]),
        ("nature_park", "naturepark", [.polar, .boreal, .subtropical, .temperate, .tropical]),
        ("nature_reserve", "naturereserve", [.polar, .boreal, .subtropical, .temperate, .tropical]),
        ("wilderness", "wilderness", [.polar, .boreal, .subtropical, .temperate]),
        ("wildlife_refuge", "wildliferefuge", [.boreal, .subtropical, .temperate, .tropical]),
        // National parks have their own art as well (whole generic registry): the twelfth row of the table.
        ("national_park", "nationalpark", [.polar, .boreal, .subtropical, .temperate, .tropical]),
    ]

    /// Climates for which the national park, state park and museum categories must have art (verified against Art/generic/generic.json).
    /// No per-climate counts: images are added over time, only the presence of each delivered group is pinned.
    private static let parkAndMuseumClimates: [String: Set<Climate>] = [
        "nationalpark": [.boreal, .polar, .subtropical, .temperate, .tropical],
        "statepark": [.boreal, .subtropical, .temperate, .tropical],
        "museum": [.boreal, .polar, .subtropical, .temperate, .tropical],
    ]

    @Test func theRegistryHoldsTheDeliveredNationalParkStateParkAndMuseumGroups() throws {
        let available = try registry()
        for (category, climates) in Self.parkAndMuseumClimates {
            let present = Set(Climate.allCases.filter { !(available["\(category)_\($0.rawValue)"] ?? []).isEmpty })
            #expect(present.isSuperset(of: climates), "\(category): missing \(climates.subtracting(present).map(\.rawValue).sorted())")
        }
    }

    @Test func theRegistryIsStructurallySound() throws {
        let entries = try registryFiles()
        #expect(!entries.isEmpty)
        #expect(Set(entries).count == entries.count, "no duplicate registry files")
        for file in entries { #expect(GenericArtName.parse(file) != nil, "unparseable registry file \(file)") }
        let data = try Data(contentsOf: GenericArtNameTests.genericDir.appendingPathComponent("generic.json"))
        for e in try JSONDecoder().decode([RegistryEntry].self, from: data) {
            let n = try #require(GenericArtName.parse(e.file))
            #expect(n.biome == e.biome && n.climate.rawValue == e.climate, "entry \(e.file) disagrees with its biome/climate fields")
        }
        let available = try registry()
        #expect(available.values.reduce(0) { $0 + $1.count } == entries.count, "every entry lands in exactly one group")
        for (key, variants) in available {
            #expect(Set(variants).count == variants.count, "\(key): duplicate variants \(variants.sorted())")
            #expect(variants == variants.sorted(), "\(key): variants not in ascending order \(variants)")
            #expect(variants.allSatisfy { (1...99).contains($0) }, "\(key): variant out of range")
        }
    }

    @Test func theBundledGenericFolderHoldsEveryRegistryImage() throws {
        let bundled = GenericArtNameTests.genericDir.deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Roampass/Resources/PlaceArt/generic")
        let names = try FileManager.default.contentsOfDirectory(atPath: bundled.path).filter { $0.hasSuffix(".heic") }
        let expected = Set(try registryFiles().map { ($0 as NSString).deletingPathExtension })
        let got = Set(names.map { ($0 as NSString).deletingPathExtension })
        #expect(names.count == expected.count, "bundled generic HEIC files: \(names.count), registry: \(expected.count)")
        #expect(expected.subtracting(got).isEmpty, "registry images without a bundled file: \(expected.subtracting(got).sorted())")
        #expect(got.subtracting(expected).isEmpty, "bundled files missing from the registry: \(got.subtracting(expected).sorted())")
    }

    @Test(arguments: elevenCategories.map(\.subtype))
    func theMappingAndTheKnownCategoriesIncludeTheEleven(_ subtype: String) throws {
        let row = try #require(Self.elevenCategories.first { $0.subtype == subtype })
        #expect(GenericArtChoice.category(forSubtype: subtype) == row.category)
        #expect(GenericArtChoice.knownCategories.contains(row.category))
        #expect(GenericArtChoice.category(forSubtype: subtype.uppercased()) == nil, "exact, case-sensitive")
    }

    @Test func theRealRegistryHoldsTheDocumentedClimateGroupsOfTheEleven() throws {
        let available = try registry()
        for row in Self.elevenCategories {
            let present = Set(Climate.allCases.filter { !(available["\(row.category)_\($0.rawValue)"] ?? []).isEmpty })
            #expect(present == row.climates, "\(row.category): registry groups \(present.map(\.rawValue).sorted()), documented \(row.climates.map(\.rawValue).sorted())")
        }
    }

    /// Every real place of each of the eleven subtypes gets art of ITS category: the place's own climate group when it exists, otherwise the nearest
    /// existing group of that category (nearest climate; a tie goes to the one closer to temperate, then the colder one), never the biome art, because
    /// every one of the eleven categories has at least one group. The variant is one that exists in that group.
    @Test(arguments: elevenCategories.map(\.subtype))
    func everyRealPlaceOfTheSubtypeResolvesToAnExistingImageOfItsCategory(_ subtype: String) throws {
        let row = try #require(Self.elevenCategories.first { $0.subtype == subtype })
        let catalog = try CatalogDataTests.load()
        let available = try registry()
        let places = catalog.places.filter { !$0.retired && $0.subtype == subtype }
        #expect(!places.isEmpty, "no real place of subtype \(subtype)")
        let order = { (c: Climate) in Climate.allCases.firstIndex(of: c) ?? 2 }
        let temperate = order(.temperate)
        var bad: [String] = []
        for p in places {
            guard let r = GenericArtChoice.pick(for: p, available: available) else { bad.append("\(p.id): no art"); continue }
            // Independent nearest-group rule.
            let want = row.climates.sorted { a, b in
                let (da, db) = (abs(order(a) - order(p.climate)), abs(order(b) - order(p.climate)))
                if da != db { return da < db }
                let (ta, tb) = (abs(order(a) - temperate), abs(order(b) - temperate))
                return ta != tb ? ta < tb : order(a) < order(b)
            }[0]
            if r.biome != row.category || r.climate != want || available["\(row.category)_\(r.climate.rawValue)"]?.contains(r.variant) != true {
                bad.append("\(p.id) (\(p.climate.rawValue)): got \(r.biome)_\(r.climate.rawValue)_\(r.variant), want \(row.category)_\(want.rawValue)")
            }
            if row.climates.contains(p.climate) && r.climate != p.climate { bad.append("\(p.id): own climate group exists but \(r.climate.rawValue) was used") }
        }
        #expect(bad.isEmpty, "\(subtype): \(bad.count) of \(places.count): \(bad.prefix(4))")
    }

    /// When a (category, climate) group is missing the picker moves to the nearest group of the same category; when the whole category has no art the
    /// biome art decides, as for any unmapped subtype.
    @Test(arguments: Self.elevenCategories.map(\.subtype))
    func aCategoryWithoutAnyArtFallsBackToTheBiome(_ subtype: String) throws {
        var available: [String: [Int]] = [:]
        for c in Climate.allCases { available["forest_\(c.rawValue)"] = [3] }
        let p = try place("wd:Q9", subtype: subtype, biome: "forest")
        #expect(try #require(GenericArtChoice.pick(for: p, available: available)).biome == "forest")
    }

    @Test func basilicaFarFromTemperateStillUsesTheOnlyBasilicaGroup() throws {
        let available = try registry()
        for lat in [0.0, 28, 40, 60, 80] {
            let p = try place("wd:Q9", subtype: "basilica", biome: "city", lat: lat)
            let r = try #require(GenericArtChoice.pick(for: p, available: available))
            #expect(r.biome == "basilica" && r.climate == .temperate, "lat \(lat): \(r)")
        }
    }
}
