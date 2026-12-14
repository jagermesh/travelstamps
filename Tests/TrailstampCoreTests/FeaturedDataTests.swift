import Testing
import Foundation
@testable import TrailstampCore

/// Validates the featured subset in the bundled catalog.json (flag applied offline by the build script).
struct FeaturedDataTests {
    static func load() throws -> Catalog { try CatalogDataTests.load() }

    private func active(_ c: Catalog) -> [Place] { c.places.filter { !$0.retired } }

    @Test func featuredCountIsBetween5400And6200() throws {
        let n = active(try Self.load()).filter(\.isFeatured).count
        #expect((5_400...6_200).contains(n), "featured count: \(n)")
    }

    @Test func everyWorldHeritagePlaceIsFeatured() throws {
        let c = try Self.load()
        let wh = active(c).filter { $0.subtype == "world_heritage" }
        #expect(!wh.isEmpty)
        let bad = wh.filter { !$0.isFeatured }.map(\.id)
        #expect(bad.isEmpty, "non-featured world heritage: \(bad.prefix(10)) (\(bad.count))")
    }

    // The build script caps by FIRST country code (1,200); multi-country places listing US
    // in countryCodes add a few more here, so the upper bound is 1,250.
    @Test func usFeaturedCountIsBetween800And1250() throws {
        let n = active(try Self.load()).filter { $0.countryCodes.contains("US") && $0.isFeatured }.count
        #expect((800...1_250).contains(n), "US featured: \(n)")
    }

    @Test func famousPlacesAreFeatured() throws {
        let c = try Self.load()
        let names = ["Yellowstone National Park", "Grand Canyon National Park", "Acadia National Park",
                     "Banff National Park", "Eiffel Tower", "Mont-Saint-Michel and its Bay",
                     "Yosemite National Park", "Zion National Park", "Statue of Liberty",
                     "Empire State Building"]
        var found = 0
        var notFeatured: [String] = []
        for name in names {
            let matches = active(c).filter { $0.name == name }
            if matches.isEmpty { continue }
            found += 1
            if !matches.contains(where: \.isFeatured) { notFeatured.append(name) }
        }
        #expect(found == names.count, "only \(found) of the named places exist in the catalog")
        #expect(notFeatured.isEmpty, "not featured: \(notFeatured)")
    }

    @Test func everyCountryWith40PlacesHasAtLeast40Featured() throws {
        let c = try Self.load()
        var total: [String: Int] = [:]
        var feat: [String: Int] = [:]
        for p in active(c) {
            for code in Set(p.countryCodes) {
                total[code, default: 0] += 1
                if p.isFeatured { feat[code, default: 0] += 1 }
            }
        }
        let bad = total.filter { $0.value >= 40 && feat[$0.key, default: 0] < 40 }
            .map { "\($0.key): \(feat[$0.key, default: 0])/\($0.value)" }.sorted()
        #expect(bad.isEmpty, "countries below 40 featured: \(bad)")
    }

    @Test func fewerThan25PercentOfRegionalPlacesAreFeatured() throws {
        let regional = active(try Self.load()).filter { $0.kind == .regional }
        #expect(!regional.isEmpty)
        let ratio = Double(regional.filter(\.isFeatured).count) / Double(regional.count)
        #expect(ratio < 0.25, "regional featured ratio: \(ratio)")
    }

    @Test func noFeaturedPlaceIsRetired() throws {
        let bad = try Self.load().places.filter { $0.retired && $0.isFeatured }.map(\.id)
        #expect(bad.isEmpty, "retired but featured: \(bad.prefix(10)) (\(bad.count))")
    }
}
