import Testing
import Foundation
@testable import RoampassCore

// Generic art for places with subtype "city" is chosen by the style region of the place's FIRST country code, not only by climate (owner: typical city
// scenery depends on the country). Ten region categories: citywesteurope, cityeasteurope, citynamerica, citylatam, cityeastasia, citysoutheastasia,
// citysouthasia, citymena, cityafrica, cityoceania. Files are named `<category>_<climate>_<NN>` like all generic art, so the climate rule is unchanged.
//
// Core API assumed (in Roampass/Core/Climate.swift, on GenericArtChoice):
//
//   /// category -> ISO 3166 alpha-2 codes (upper case, like the catalog). Exactly the ten categories above; each code is in exactly one group.
//   static let cityRegionCategories: [String: Set<String>]
//   /// The region category of a country code, or nil when it is in no group (case-sensitive: "us" and "Us" are nil).
//   static func cityCategory(forCountry code: String) -> String?
//
// `pick(for:available:)` for a place with subtype "city": the region category of `countryCodes.first` is used when `available` holds at least one non-empty
// entry in it (the climate is then chosen exactly as for every other category); otherwise, and when the country is in no group or the list is empty,
// the result is EXACTLY what it is today (the `metropolis` category, then the biome fallback). Other subtypes are unchanged.
// `knownCategories` includes the ten.
struct CityRegionArtTests {
    private static let categories = ["citywesteurope", "cityeasteurope", "citynamerica", "citylatam", "cityeastasia", "citysoutheastasia", "citysouthasia",
                                     "citymena", "cityafrica", "cityoceania"]

    private func place(_ id: String, subtype: String = "city", countries: [String], biome: String = "city", lat: Double = 40) throws -> Place {
        let cc = countries.map { "\"\($0)\"" }.joined(separator: ",")
        let json = "{\"id\":\"\(id)\",\"name\":\"N \(id)\",\"countryCodes\":[\(cc)],\"kind\":\"landmark\","
            + "\"subtype\":\"\(subtype)\",\"biome\":\"\(biome)\",\"latitude\":\(lat),\"longitude\":0}"
        return try #require(try TestFixtures.catalog(places: [json]).places.first)
    }

    private func avail(_ category: String, _ climates: [Climate] = Climate.allCases, variants: [Int] = [1, 2, 3]) -> [String: [Int]] {
        Dictionary(uniqueKeysWithValues: climates.map { ("\(category)_\($0.rawValue)", variants) })
    }

    /// Today's behaviour for a city: the metropolis category (with every climate) and a biome fallback.
    private func today() -> [String: [Int]] {
        var a = avail("metropolis", variants: [1, 2])
        for c in Climate.allCases { a["city_\(c.rawValue)"] = [5] }
        return a
    }

    // MARK: The table

    @Test func theTableHasExactlyTheTenCategoriesAndKnownCategoriesIncludesThem() {
        #expect(Set(GenericArtChoice.cityRegionCategories.keys) == Set(Self.categories))
        #expect(GenericArtChoice.cityRegionCategories.values.allSatisfy { !$0.isEmpty })
        #expect(GenericArtChoice.knownCategories.isSuperset(of: Self.categories))
        #expect(GenericArtChoice.knownCategories.contains("metropolis"), "metropolis stays the fallback category")
    }

    @Test func noCodeIsInTwoGroupsAndEveryCodeIsTwoUpperCaseLetters() {
        var seen: [String: String] = [:]
        for (category, codes) in GenericArtChoice.cityRegionCategories {
            for code in codes {
                #expect(code.count == 2 && code.allSatisfy { $0.isASCII && $0.isUppercase }, "\(category): bad code '\(code)'")
                if let other = seen[code] { Issue.record("\(code) is in both \(other) and \(category)") }
                seen[code] = category
            }
        }
    }

    @Test(arguments: [("US", "citynamerica"), ("CA", "citynamerica"),
                      ("FR", "citywesteurope"), ("DE", "citywesteurope"), ("IT", "citywesteurope"), ("ES", "citywesteurope"), ("GB", "citywesteurope"),
                      ("SE", "citywesteurope"), ("GR", "citywesteurope"),
                      ("PL", "cityeasteurope"), ("RU", "cityeasteurope"), ("UA", "cityeasteurope"), ("LT", "cityeasteurope"), ("GE", "cityeasteurope"), ("RS", "cityeasteurope"),
                      ("MX", "citylatam"), ("BR", "citylatam"), ("AR", "citylatam"), ("CU", "citylatam"),
                      ("CN", "cityeastasia"), ("JP", "cityeastasia"), ("KR", "cityeastasia"),
                      ("TH", "citysoutheastasia"), ("VN", "citysoutheastasia"), ("ID", "citysoutheastasia"), ("PH", "citysoutheastasia"),
                      ("IN", "citysouthasia"), ("PK", "citysouthasia"), ("LK", "citysouthasia"),
                      ("EG", "citymena"), ("MA", "citymena"), ("TR", "citymena"), ("IR", "citymena"), ("KZ", "citymena"), ("SA", "citymena"),
                      ("NG", "cityafrica"), ("ZA", "cityafrica"), ("KE", "cityafrica"), ("CD", "cityafrica"),
                      ("AU", "cityoceania"), ("NZ", "cityoceania"), ("FJ", "cityoceania")])
    func sampleCountriesLandInTheirGroup(_ code: String, _ category: String) {
        #expect(GenericArtChoice.cityCategory(forCountry: code) == category, "\(code)")
    }

    @Test func theGroupBoundariesFromTheOwnersDescription() {
        // North America is only US and CA; Mexico and the Caribbean are Latin America.
        #expect(GenericArtChoice.cityRegionCategories["citynamerica"] == ["US", "CA"])
        // East Asia, South Asia and Central Asia as listed.
        #expect(GenericArtChoice.cityRegionCategories["cityeastasia"]?.isSuperset(of: ["CN", "JP", "KR", "KP", "TW", "HK", "MO", "MN"]) == true)
        #expect(GenericArtChoice.cityRegionCategories["citysouthasia"]?.isSuperset(of: ["IN", "PK", "BD", "LK", "NP", "BT", "MV"]) == true)
        #expect(GenericArtChoice.cityRegionCategories["citymena"]?.isSuperset(of: ["KZ", "UZ", "TM", "KG", "TJ", "AF", "TR", "IR"]) == true)
        // East Europe: Baltics, Caucasus, Russia, Ukraine, Belarus, Moldova, the Balkans east of Croatia.
        #expect(GenericArtChoice.cityRegionCategories["cityeasteurope"]?.isSuperset(of: ["EE", "LV", "LT", "GE", "AM", "AZ", "RU", "UA", "BY", "MD", "RS", "BG", "RO"]) == true)
        // Turkey is NOT west Europe; Croatia is.
        #expect(GenericArtChoice.cityCategory(forCountry: "TR") == "citymena" && GenericArtChoice.cityCategory(forCountry: "HR") == "citywesteurope")
        #expect(GenericArtChoice.cityCategory(forCountry: "MX") == "citylatam" && GenericArtChoice.cityCategory(forCountry: "AU") == "cityoceania")
    }

    @Test(arguments: ["us", "Us", "uS", "ZZ", "", " US", "US ", "USA", "XX", "AQ"])
    func unknownOrBadlyWrittenCodesAreInNoGroup(_ code: String) {
        #expect(GenericArtChoice.cityCategory(forCountry: code) == nil, "'\(code)'")
    }

    /// Every country code a real city place carries must be in a group (an unmapped code would silently use the fallback art).
    @Test func everyCountryCodeOfARealCityPlaceMapsToAGroup() throws {
        let catalog = try CatalogDataTests.load()
        var unmapped: [String: Int] = [:]
        for p in catalog.places where !p.retired && p.subtype == "city" {
            for code in p.countryCodes where GenericArtChoice.cityCategory(forCountry: code) == nil { unmapped[code, default: 0] += 1 }
        }
        #expect(unmapped.isEmpty, "country codes of city places that are in no group: \(unmapped.sorted { $0.key < $1.key }.map { "\($0.key)×\($0.value)" })")
    }

    // MARK: Picking

    @Test(arguments: [("FR", "citywesteurope"), ("US", "citynamerica"), ("PL", "cityeasteurope"), ("BR", "citylatam"), ("JP", "cityeastasia"),
                      ("TH", "citysoutheastasia"), ("IN", "citysouthasia"), ("EG", "citymena"), ("NG", "cityafrica"), ("NZ", "cityoceania")])
    func aCityUsesTheRegionCategoryWhenTheBundleHasFilesForIt(_ code: String, _ category: String) throws {
        var available = today()
        available.merge(avail(category, variants: [4, 5, 6])) { a, _ in a }
        let r = try #require(GenericArtChoice.pick(for: try place("wd:Q1", countries: [code]), available: available))
        #expect(r.biome == category && r.climate == .temperate && [4, 5, 6].contains(r.variant), "\(code): \(r)")
    }

    @Test func theFirstCountryDecides() throws {
        var available = today()
        available.merge(avail("citynamerica")) { a, _ in a }
        available.merge(avail("citywesteurope")) { a, _ in a }
        #expect(try #require(GenericArtChoice.pick(for: try place("wd:Q1", countries: ["US", "FR"]), available: available)).biome == "citynamerica")
        #expect(try #require(GenericArtChoice.pick(for: try place("wd:Q1", countries: ["FR", "US"]), available: available)).biome == "citywesteurope")
    }

    @Test func theClimateRuleIsUnchangedInsideTheRegionCategory() throws {
        // Exact climate when the group exists.
        var available = avail("citywesteurope", [.boreal, .temperate, .tropical])
        for (lat, want) in [(60.0, Climate.boreal), (40, .temperate), (10, .tropical)] {
            let r = try #require(GenericArtChoice.pick(for: try place("wd:Q1", countries: ["FR"], lat: lat), available: available))
            #expect(r.biome == "citywesteurope" && r.climate == want, "lat \(lat): \(r)")
        }
        // Missing group: the nearest existing one (subtropical lat 30 -> temperate 1 step beats tropical 1 step: tie goes to the one closer to temperate).
        let sub = try #require(GenericArtChoice.pick(for: try place("wd:Q1", countries: ["FR"], lat: 30), available: available))
        #expect(sub.biome == "citywesteurope" && sub.climate == .temperate, "\(sub)")
        // Only one group: every climate uses it.
        available = avail("citywesteurope", [.temperate])
        for lat in [0.0, 30, 60, 80] {
            let r = try #require(GenericArtChoice.pick(for: try place("wd:Q1", countries: ["FR"], lat: lat), available: available))
            #expect(r.biome == "citywesteurope" && r.climate == .temperate, "lat \(lat)")
        }
    }

    @Test func theVariantIsStablePerPlaceIdAndComesFromTheGroupList() throws {
        let available = avail("citylatam", variants: [1, 2, 3, 4, 5])
        for id in ["wd:Q1", "wd:Q2", "wd:Q99999", "tsp:abc"] {
            let p = try place(id, countries: ["MX"])
            let r = try #require(GenericArtChoice.pick(for: p, available: available))
            #expect(r == GenericArtChoice.pick(for: p, available: available), "deterministic")
            #expect(r.variant == [1, 2, 3, 4, 5][Int(GenericArtChoice.fnv1a(id) % 5)], "\(id): the variant follows the place id like every other category")
        }
        let ids = (1...40).map { "wd:Q\($0)" }
        let variants = Set(try ids.map { try #require(GenericArtChoice.pick(for: try place($0, countries: ["MX"]), available: available)).variant })
        #expect(variants.count > 1, "the ids spread over the variants: \(variants)")
    }

    // MARK: Fallbacks (exactly today's result)

    @Test func aCountryInNoGroupGetsTodaysArt() throws {
        let t = today()
        for code in ["ZZ", "XX", "AQ"] {
            let p = try place("wd:Q1", countries: [code])
            var withRegions = t
            for c in Self.categories { withRegions.merge(avail(c)) { a, _ in a } }
            #expect(GenericArtChoice.pick(for: p, available: withRegions) == GenericArtChoice.pick(for: p, available: t), "'\(code)'")
            #expect(try #require(GenericArtChoice.pick(for: p, available: withRegions)).biome == "metropolis")
        }
    }

    @Test func anEmptyCountryListGetsTodaysArt() throws {
        var withRegions = today()
        for c in Self.categories { withRegions.merge(avail(c)) { a, _ in a } }
        let p = try place("wd:Q1", countries: [])
        #expect(GenericArtChoice.pick(for: p, available: withRegions) == GenericArtChoice.pick(for: p, available: today()))
        #expect(try #require(GenericArtChoice.pick(for: p, available: withRegions)).biome == "metropolis")
    }

    @Test func aRegionWithoutAnyFileGetsTodaysArt() throws {
        let t = today()
        // Files exist for OTHER regions only, or the entries are empty: the place's region has none.
        var others = t
        others.merge(avail("citynamerica")) { a, _ in a }
        others.merge(avail("citywesteurope", variants: [])) { a, _ in a }
        for code in ["FR", "JP", "BR"] {
            let p = try place("wd:Q1", countries: [code])
            #expect(GenericArtChoice.pick(for: p, available: others) == GenericArtChoice.pick(for: p, available: t), "\(code)")
            #expect(try #require(GenericArtChoice.pick(for: p, available: others)).biome == "metropolis")
        }
        // No metropolis either: the biome fallback, as before.
        var biomeOnly: [String: [Int]] = [:]
        for c in Climate.allCases { biomeOnly["city_\(c.rawValue)"] = [5] }
        let p = try place("wd:Q1", countries: ["FR"])
        #expect(try #require(GenericArtChoice.pick(for: p, available: biomeOnly)).biome == "city")
    }

    @Test func otherSubtypesAreUnchangedWhateverTheRegionFiles() throws {
        var available = today()
        for c in Self.categories { available.merge(avail(c)) { a, _ in a } }
        available.merge(avail("capital")) { a, _ in a }
        available.merge(avail("historictown")) { a, _ in a }
        for (subtype, want) in [("capital", "capital"), ("historic_town", "historictown"), ("landmark", "city"), ("tower", "city")] {
            let p = try place("wd:Q1", subtype: subtype, countries: ["FR"])
            var without = available
            for c in Self.categories { for climate in Climate.allCases { without["\(c)_\(climate.rawValue)"] = nil } }
            #expect(GenericArtChoice.pick(for: p, available: available) == GenericArtChoice.pick(for: p, available: without), "\(subtype)")
            #expect(try #require(GenericArtChoice.pick(for: p, available: available)).biome == want, "\(subtype)")
        }
    }

    // MARK: Real registry

    private struct RegistryEntry: Decodable { let biome: String; let climate: String; let file: String }

    private func registry() throws -> [String: [Int]] {
        let data = try Data(contentsOf: GenericArtNameTests.genericDir.appendingPathComponent("generic.json"))
        var available: [String: [Int]] = [:]
        for e in try JSONDecoder().decode([RegistryEntry].self, from: data) {
            let n = try #require(GenericArtName.parse(e.file))
            available["\(e.biome)_\(e.climate)", default: []].append(n.variant)
        }
        return available
    }

    /// The region files the artist delivered (verified against Art/generic/generic.json, 721 entries): images per climate for each category.
    private static let deliveredRegionFiles: [String: [Climate: Int]] = [
        "cityafrica": [.subtropical: 2, .tropical: 6], "cityeastasia": [.subtropical: 3, .temperate: 5], "cityeasteurope": [.boreal: 3, .temperate: 5],
        "citylatam": [.subtropical: 2, .temperate: 2, .tropical: 4], "citymena": [.subtropical: 6, .temperate: 2], "citynamerica": [.temperate: 3],
        "cityoceania": [.temperate: 2, .tropical: 1], "citysouthasia": [.subtropical: 3, .tropical: 2], "citysoutheastasia": [.tropical: 6],
        "citywesteurope": [.boreal: 1, .subtropical: 1, .temperate: 6],
    ]

    @Test func theRegistryHoldsTheDeliveredRegionFilesAndTheFallbackCategory() throws {
        let available = try registry()
        for category in Self.categories {
            let got = Dictionary(uniqueKeysWithValues: Climate.allCases.compactMap { c in (available["\(category)_\(c.rawValue)"]?.count).map { (c, $0) } })
            #expect(got == Self.deliveredRegionFiles[category], "\(category): registry \(got.map { "\($0.key.rawValue)=\($0.value)" }.sorted())")
        }
        // The metropolis fallback has every climate.
        #expect(Climate.allCases.allSatisfy { !(available["metropolis_\($0.rawValue)"] ?? []).isEmpty }, "metropolis covers every climate")
    }

    /// Real files: every real city place whose country is in a group gets art of that region (every one of the ten categories has files now), from
    /// its own climate group when it exists, else the nearest group of the category (nearest climate, a tie goes to the one closer to temperate, then the
    /// colder one); a place whose country is in no group gets the metropolis art. The image must exist in the registry.
    @Test func everyRealCityPlaceGetsItsRegionArtOrTheMetropolisFallback() throws {
        let catalog = try CatalogDataTests.load()
        let available = try registry()
        let order = { (c: Climate) in Climate.allCases.firstIndex(of: c) ?? 2 }
        let temperate = order(.temperate)
        func nearest(_ category: String, to climate: Climate) -> Climate? {
            Climate.allCases.filter { !(available["\(category)_\($0.rawValue)"] ?? []).isEmpty }.sorted { a, b in
                let (da, db) = (abs(order(a) - order(climate)), abs(order(b) - order(climate)))
                if da != db { return da < db }
                let (ta, tb) = (abs(order(a) - temperate), abs(order(b) - temperate))
                return ta != tb ? ta < tb : order(a) < order(b)
            }.first
        }
        let cities = catalog.places.filter { !$0.retired && $0.subtype == "city" }
        try #require(cities.count > 1_000, "real city places: \(cities.count)")
        var bad: [String] = []
        var used = Set<String>()
        for p in cities {
            let region = p.countryCodes.first.flatMap { GenericArtChoice.cityCategory(forCountry: $0) }
            let want = region ?? "metropolis"
            guard let r = GenericArtChoice.pick(for: p, available: available) else { bad.append("\(p.id): no art"); continue }
            used.insert(r.biome)
            if r.biome != want || r.climate != nearest(want, to: p.climate) || available["\(want)_\(r.climate.rawValue)"]?.contains(r.variant) != true {
                bad.append("\(p.id) (\(p.climate.rawValue)): got \(r.biome)_\(r.climate.rawValue)_\(r.variant), want \(want)_\(nearest(want, to: p.climate)?.rawValue ?? "?")")
            }
        }
        #expect(bad.isEmpty, "\(bad.count) of \(cities.count) city places: \(bad.prefix(3))")
        #expect(used.isSuperset(of: Self.categories), "every region category is used by some real city: unused \(Set(Self.categories).subtracting(used).sorted())")
    }
}
