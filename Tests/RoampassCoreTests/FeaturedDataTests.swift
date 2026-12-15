import Testing
import Foundation
@testable import RoampassCore

/// Validates the featured subset in the bundled catalog.json (flag applied offline by the build script).
struct FeaturedDataTests {
    static func load() throws -> Catalog { try CatalogDataTests.load() }

    private func active(_ c: Catalog) -> [Place] { c.places.filter { !$0.retired } }

    @Test func featuredCountIsBetween5800And7000() throws {
        let n = active(try Self.load()).filter(\.isFeatured).count
        #expect((5_800...7_000).contains(n), "featured count: \(n)")
    }

    @Test func everyUnescoPlaceIsFeatured() throws {
        let c = try Self.load()
        // DATA-BOUND: the catalog agent marks every place of the UNESCO collection featured.
        let wh = active(c).filter { $0.interests.contains(.unesco) }
        try #require(!wh.isEmpty)
        let bad = wh.filter { !$0.isFeatured }.map(\.id)
        #expect(bad.isEmpty, "non-featured world heritage: \(bad.prefix(10)) (\(bad.count))")
    }

    // Coupled to CAP = 1200 in Scripts/featured_lib.py: it caps by FIRST country code, while this counts
    // every place listing US anywhere in countryCodes, so allow about 50 more. Update both together.
    @Test func usFeaturedCountIsBetween800And1250() throws {
        let n = active(try Self.load()).filter { $0.countryCodes.contains("US") && $0.isFeatured }.count
        #expect((800...1_250).contains(n), "US featured: \(n)")
    }

    /// Looked up by stable Wikidata QID; the name is only for the failure message.
    static let famousPlaces: [(id: String, name: String)] = [
        ("wd:Q351", "Yellowstone National Park"), ("wd:Q220289", "Grand Canyon National Park"),
        ("wd:Q337396", "Acadia National Park"), ("wd:Q41858", "Banff National Park"),
        ("wd:Q243", "Eiffel Tower"), ("wd:Q17117964", "Mont-Saint-Michel and its Bay"),
        ("wd:Q180402", "Yosemite National Park"), ("wd:Q205325", "Zion National Park"),
        ("wd:Q9202", "Statue of Liberty"), ("wd:Q9188", "Empire State Building"),
    ]

    @Test(arguments: famousPlaces)
    func famousPlaceIsFeatured(_ famous: (id: String, name: String)) throws {
        let c = try Self.load()
        let p = try #require(c.place(id: famous.id), "\(famous.name) (\(famous.id)) is missing from the catalog")
        #expect(!p.retired, "\(famous.name) (\(famous.id)) is retired")
        #expect(p.isFeatured, "\(famous.name) (\(famous.id)) is not featured")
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

    @Test func fewerThan18PercentOfRegionalPlacesAreFeatured() throws {
        let regional = active(try Self.load()).filter { $0.kind == .regional }
        try #require(!regional.isEmpty)
        let ratio = Double(regional.filter(\.isFeatured).count) / Double(regional.count)
        #expect(ratio < 0.18, "regional featured ratio: \(ratio)")
    }

    @Test func noFeaturedPlaceIsRetired() throws {
        let bad = try Self.load().places.filter { $0.retired && $0.isFeatured }.map(\.id)
        #expect(bad.isEmpty, "retired but featured: \(bad.prefix(10)) (\(bad.count))")
    }
}
