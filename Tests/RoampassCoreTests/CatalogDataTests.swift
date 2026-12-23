import Testing
import Foundation
@testable import RoampassCore

/// Validates the bundled catalog file as data. Expected path: Roampass/Resources/catalog.json
/// (loaded by path relative to the package root, not via Bundle).
struct CatalogDataTests {
    static let fileURL: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // RoampassCoreTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // package root
        .appendingPathComponent("Roampass/Resources/catalog.json")

    /// catalog.json decoded as is: it has no `rps_featured`, so every place counts as featured (JSON default).
    static func loadRaw() throws -> Catalog {
        let data = try Data(contentsOf: fileURL)
        return try Catalog.decode(from: data)
    }

    private static let aiView = Result { try loadRaw().aiFeaturedView }

    /// catalog.json as the AI opinion flag saw it: a place is featured exactly when `ai_featured` is true (owner decision 2026-12-23:
    /// the app's featured status is the per-place `rps_featured` of roampass.sqlite; nothing uses `ai_featured` any more). The many
    /// data tests that read the JSON catalog keep their meaning through this view; they check classification and AI data, and the real
    /// featured status is tested on the database (RpsFeatured*Tests, FeaturedRpsDataTests).
    static func load() throws -> Catalog { try aiView.get() }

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

    /// The optional `city` field: present on a large part of the catalog (2,347 places when written), never blank.
    @Test func someBundledPlacesCarryACityAndNoneIsBlank() throws {
        let c = try Self.load()
        let withCity = c.places.compactMap(\.city)
        #expect(!withCity.isEmpty, "no bundled place has a city yet")
        #expect(withCity.count >= 2_000, "only \(withCity.count) bundled places carry a city")
        for (id, city) in [("wd:Q1122595", "Chicago"), ("wd:Q19675", "Paris"), ("wd:Q243", "Paris"), ("wd:Q10285", "Rome")] {
            #expect(c.place(id: id)?.city == city, "\(id) should carry city \(city)")
        }
        let bad = c.places.filter { $0.city != nil && $0.city!.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.map(\.id)
        #expect(bad.isEmpty, "blank city: \(bad.prefix(5))")
        let raw = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: Self.fileURL)) as? [String: Any])
        let rawPlaces = try #require(raw["places"] as? [[String: Any]])
        let blankRaw = rawPlaces.filter { ($0["city"] as? String).map { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? false }
        #expect(blankRaw.isEmpty, "empty city strings in the file: \(blankRaw.count)")
    }
}
