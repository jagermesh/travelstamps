import Testing
import Foundation
@testable import RoampassCore

/// Data-quality requirements for the bundled catalog (Roampass/Resources/catalog.json).
/// Retired places are ignored (tombstones only keep old visits resolvable).
struct CatalogQualityTests {
    static func active() throws -> [Place] {
        try CatalogDataTests.load().places.filter { !$0.retired }
    }

    // MARK: 1. Former countries

    static let formerCountries: Set<String> = ["SU", "YU", "CS", "DD", "AN", "TP", "ZR", "YD", "CSXX"]

    @Test func noPlaceUsesAFormerCountryCode() throws {
        let bad = try Self.active().filter { !Set($0.countryCodes).isDisjoint(with: Self.formerCountries) }
        #expect(bad.isEmpty, "places with former-country codes (\(bad.count)): \(bad.prefix(8).map(\.name))")
    }

    @Test func noCountryProfileIsAFormerCountry() throws {
        let c = try CatalogDataTests.load()
        let bad = c.countries.map(\.countryCode).filter { Self.formerCountries.contains($0) }
        #expect(bad.isEmpty, "former-country profiles: \(bad)")
    }

    @Test func everyCountryCodeOfAnActivePlaceHasAProfile() throws {
        let c = try CatalogDataTests.load()
        let profiles = Set(c.countries.map(\.countryCode))
        let missing = Set(c.places.filter { !$0.retired }.flatMap(\.countryCodes)).subtracting(profiles)
        #expect(missing.isEmpty, "no profile for: \(missing.sorted())")
    }

    // MARK: 2. World Heritage

    @Test func unescoCollectionCountIsBetween1000And1250() throws {
        let n = try Self.active().filter { $0.interests.contains(.unesco) }.count   // DATA-BOUND
        #expect((1000...1250).contains(n), "places tagged unesco = \(n)")   // measured 1,203 (was ~1,100; +97 serial parts of the umbrellas)
    }

    @Test func serialSiteComponentPartsAreNotSeparatePlaces() throws {
        let names = Set(try Self.active().map(\.name))
        for component in ["Tiefer Georg-Stollen", "Étaples Military Cemetery", "Iglesia de Santa María"] {
            #expect(!names.contains(component), "component part present: \(component)")
        }
    }

    // MARK: 3. US national parks

    /// Official National Parks (63). Wikidata labels vary, so for each base name we accept
    /// "<base> National Park" or "<base> National Park and Preserve". Exceptions listed explicitly.
    static let usParkBases: [String] = [
        "Acadia", "American Samoa", "Arches", "Badlands", "Big Bend", "Biscayne", "Black Canyon of the Gunnison", "Bryce Canyon",
        "Canyonlands", "Capitol Reef", "Carlsbad Caverns", "Channel Islands", "Congaree", "Crater Lake",
        "Cuyahoga Valley", "Death Valley", "Denali", "Dry Tortugas", "Everglades", "Gates of the Arctic",
        "Gateway Arch", "Glacier", "Glacier Bay", "Grand Canyon", "Grand Teton", "Great Basin",
        "Great Sand Dunes", "Great Smoky Mountains", "Guadalupe Mountains", "Haleakalā", "Hawaiʻi Volcanoes",
        "Hot Springs", "Indiana Dunes", "Isle Royale", "Joshua Tree", "Katmai", "Kenai Fjords", "Kings Canyon",
        "Kobuk Valley", "Lake Clark", "Lassen Volcanic", "Mammoth Cave", "Mesa Verde", "Mount Rainier",
        "New River Gorge", "North Cascades", "Olympic", "Petrified Forest", "Pinnacles", "Redwood",
        "Rocky Mountain", "Saguaro", "Sequoia", "Shenandoah", "Theodore Roosevelt", "Virgin Islands",
        "Voyageurs", "White Sands", "Wind Cave", "Wrangell–St. Elias", "Yellowstone", "Yosemite", "Zion",
    ]

    static func acceptedNames(for base: String) -> Set<String> {
        var names: Set<String> = ["\(base) National Park", "\(base) National Park and Preserve"]
        if base == "American Samoa" { names.insert("National Park of American Samoa") }
        if base == "Wrangell–St. Elias" {
            names.insert("Wrangell-St. Elias National Park and Preserve")
            names.insert("Wrangell-St. Elias National Park")
        }
        return names
    }

    @Test func parkListHasSixtyThreeEntries() {
        #expect(Self.usParkBases.count == 63)
        #expect(Set(Self.usParkBases).count == 63)
    }

    @Test func allOfficialUSNationalParksArePresentAsNational() throws {
        let national = Set(try Self.active().filter { $0.kind == .national && $0.countryCodes.contains("US") }.map(\.name))
        let missing = Self.usParkBases.filter { Self.acceptedNames(for: $0).isDisjoint(with: national) }
        #expect(missing.isEmpty, "missing official parks: \(missing)")
    }

    @Test func usNationalPlacesNumberBetween60And90() throws {
        let n = try Self.active().filter { $0.kind == .national && $0.countryCodes.contains("US") }.count
        #expect((60...90).contains(n), "US national places = \(n)")
    }

    @Test func junkNamesAreNotNational() throws {
        let junk: Set<String> = ["Battery Kemble Park", "Fort Dupont Park", "Fort Stevens", "National Vigilance Park",
                                 "Fort Slocum Park", "Tucson Mountain District", "North Cascades National Park Complex"]
        let bad = try Self.active().filter { $0.kind == .national && junk.contains($0.name) }.map(\.name)
        #expect(bad.isEmpty, "junk marked national: \(bad)")
    }

    // MARK: 4. Near-duplicates

    @Test func noNearDuplicateNationalPlaces() throws {
        let national = try Self.active().filter { $0.kind == .national }
        var pairs: [String] = []
        for (i, a) in national.enumerated() {
            for b in national[(i + 1)...] {
                guard abs(a.latitude - b.latitude) <= 0.3, abs(a.longitude - b.longitude) <= 0.3 else { continue }
                guard a.name != b.name, a.name.hasPrefix(b.name) || b.name.hasPrefix(a.name) else { continue }
                pairs.append("\(a.name) / \(b.name)")
            }
        }
        #expect(pairs.isEmpty, "near-duplicates: \(pairs)")
    }

    // MARK: 5. Landmarks

    @Test func nonWorldHeritageLandmarksNumberAtLeast600() throws {
        let n = try Self.active().filter { $0.kind == .landmark && !$0.interests.contains(.unesco) }.count
        #expect(n >= 600, "non-WH landmarks = \(n)")
    }

    /// Each entry: any one of the alternative Wikidata English labels satisfies it.
    static let famousLandmarks: [[String]] = [
        ["Eiffel Tower"], ["Statue of Liberty"], ["Golden Gate Bridge"], ["Big Ben", "Elizabeth Tower"],
        ["Colosseum"], ["Taj Mahal"], ["Burj Khalifa"], ["Sydney Opera House"], ["Christ the Redeemer"],
        ["Tower Bridge"], ["Leaning Tower of Pisa"], ["Brandenburg Gate"],
        ["Sagrada Família", "Sagrada Familia", "Basílica de la Sagrada Família"],
    ]

    @Test func famousLandmarksArePresentAsLandmarks() throws {
        // Kind landmark with any subtype: Statue of Liberty, Taj Mahal, Sydney Opera House are World Heritage sites.
        let names = Set(try Self.active().filter { $0.kind == .landmark }.map(\.name))
        let missing = Self.famousLandmarks.filter { names.isDisjoint(with: $0) }.map { $0.joined(separator: " | ") }
        #expect(missing.isEmpty, "missing landmarks: \(missing)")
    }

    // MARK: 6. Biome sanity

    @Test func noBiomeExceeds70PercentOfPlaces() throws {
        let places = try Self.active()
        let counts = Dictionary(grouping: places, by: \.biome).mapValues(\.count)
        let (biome, top) = try #require(counts.max { $0.value < $1.value })
        let share = Double(top) / Double(places.count)
        #expect(share <= 0.70, "biome \(biome) has \(Int(share * 100))% of places")
    }
}
