import Testing
import Foundation
@testable import TrailstampCore

/// Validates the bundled catalog file as data. Expected path: Trailstamp/Resources/catalog.json
/// (loaded by path relative to the package root, not via Bundle).
struct CatalogDataTests {
    static let fileURL: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // TrailstampCoreTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // package root
        .appendingPathComponent("Trailstamp/Resources/catalog.json")

    static func load() throws -> Catalog {
        let data = try Data(contentsOf: fileURL)
        return try Catalog.decode(from: data)
    }

    @Test func fileExistsAndIsUnder12MB() throws {
        let attrs = try FileManager.default.attributesOfItem(atPath: Self.fileURL.path)
        let size = try #require(attrs[.size] as? Int)
        #expect(size > 0)
        #expect(size < 12 * 1024 * 1024)
    }

    @Test func fileDecodesWithCatalogDecode() throws {
        let c = try Self.load()
        #expect(!c.places.isEmpty)
    }

    @Test func placeIDsAreUniqueAndUseAllowedPrefixes() throws {
        let c = try Self.load()
        #expect(Set(c.places.map(\.id)).count == c.places.count)
        let bad = c.places.filter { !($0.id.hasPrefix("wd:Q") || $0.id.hasPrefix("tsp:")) }.map(\.id)
        #expect(bad.isEmpty, "bad ids: \(bad.prefix(5))")
    }

    @Test func everyPlaceNameIsNonEmptyAndAtMost120Characters() throws {
        let c = try Self.load()
        let bad = c.places.filter {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || $0.name.count > 120
        }.map(\.id)
        #expect(bad.isEmpty, "bad names: \(bad.prefix(5))")
    }

    @Test func everyPlaceCountryHasAProfile() throws {
        let c = try Self.load()
        let profiles = Set(c.countries.map(\.countryCode))
        let missing = Set(c.places.flatMap(\.countryCodes)).subtracting(profiles)
        #expect(missing.isEmpty, "no profile for: \(missing.sorted())")
    }

    @Test func everyCountryProfileHasNameAndRegionalLabel() throws {
        let c = try Self.load()
        #expect(!c.countries.isEmpty)
        let bad = c.countries.filter {
            $0.name.trimmingCharacters(in: .whitespaces).isEmpty
                || $0.regionalLabel.trimmingCharacters(in: .whitespaces).isEmpty
        }.map(\.countryCode)
        #expect(bad.isEmpty, "bad profiles: \(bad)")
    }

    @Test func allFourKindsArePresent() throws {
        let c = try Self.load()
        let kinds = Set(c.places.map(\.kind))
        #expect(kinds == Set(PlaceKind.allCases))
    }

    @Test(arguments: [(PlaceKind.national, 250), (.regional, 500), (.protected, 100), (.landmark, 300)])
    func kindMeetsMinimumCount(kind: PlaceKind, minimum: Int) throws {
        let c = try Self.load()
        let n = c.places.filter { $0.kind == kind }.count
        #expect(n >= minimum, "\(kind) has \(n), need \(minimum)")
    }

    @Test func atLeast60DistinctCountriesAmongPlaces() throws {
        let c = try Self.load()
        #expect(Set(c.places.flatMap(\.countryCodes)).count >= 60)
    }

    @Test func usHasAtLeast40NationalAnd300RegionalPlaces() throws {
        let c = try Self.load()
        let us = c.places.filter { $0.countryCodes.contains("US") }
        #expect(us.filter { $0.kind == .national }.count >= 40)
        #expect(us.filter { $0.kind == .regional }.count >= 300)
    }

    @Test func coordinatesHaveAtMostFourDecimals() throws {
        let c = try Self.load()
        func rounded(_ v: Double) -> Bool {
            abs(v * 10_000 - (v * 10_000).rounded()) < 1e-6
        }
        let bad = c.places.filter { !rounded($0.latitude) || !rounded($0.longitude) }.map(\.id)
        #expect(bad.isEmpty, "over-precise coordinates: \(bad.prefix(5))")
    }

    @Test func retiredPlaceIDsAreNotUsedByActivePlaces() throws {
        let c = try Self.load()
        let active = Set(c.places.filter { !$0.retired }.map(\.id))
        let clash = c.places.filter(\.retired).map(\.id).filter { active.contains($0) }
        #expect(clash.isEmpty, "retired ids reused: \(clash.prefix(5))")
    }

    @Test func yosemiteNationalParkExistsAsUSNationalPlace() throws {
        let c = try Self.load()
        let hit = c.places.first {
            $0.name == "Yosemite National Park" && $0.kind == .national && $0.countryCodes.contains("US")
        }
        #expect(hit != nil)
    }

    @Test func eiffelTowerExistsAsFrenchLandmark() throws {
        let c = try Self.load()
        let hit = c.places.first {
            $0.name == "Eiffel Tower" && $0.kind == .landmark && $0.countryCodes.contains("FR")
        }
        #expect(hit != nil)
    }
}
