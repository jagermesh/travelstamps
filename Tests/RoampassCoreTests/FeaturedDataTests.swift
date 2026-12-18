import Testing
import Foundation
@testable import RoampassCore

/// Validates the featured subset in the bundled catalog.json (flag applied offline by the build script).
struct FeaturedDataTests {
    static func load() throws -> Catalog { try CatalogDataTests.load() }

    private func active(_ c: Catalog) -> [Place] { c.places.filter { !$0.retired } }

    @Test func featuredCountIsAboutSevenAndAHalfThousand() throws {
        let n = active(try Self.load()).filter(\.isFeatured).count
        #expect((7_500...8_000).contains(n), "featured count: \(n)")   // measured 7,807 now (7 of the 54 blog places scored featured: the owner bound 7,000..8,000 is the limit, so the band top is 8,000); earlier 7,667 (AI flag on merit, Russia scored like the rest; the owner bound is 7,000..8,000)
    }

    /// Replaces `everyUnescoPlaceIsFeatured`: UNESCO is NOT forced featured under the AI flag (964 of 1,100 are featured).
    @Test func mostButNotAllUnescoPlacesAreFeatured() throws {
        let wh = active(try Self.load()).filter { $0.interests.contains(.unesco) }
        try #require(wh.count >= 1_050)
        let featured = wh.filter(\.isFeatured).count
        #expect((900...1_050).contains(featured), "featured unesco: \(featured) of \(wh.count)")   // measured 964
        #expect(featured < wh.count, "no forcing")
    }

    // The old per-country cap of 1,200 (Scripts/featured_lib.py) described the old algorithm; the AI flag gives 787 US places.
    @Test func usFeaturedCountIsBetween720And880() throws {
        let n = active(try Self.load()).filter { $0.countryCodes.contains("US") && $0.isFeatured }.count
        #expect((720...880).contains(n), "US featured: \(n)")   // measured 863 after the 460 big cities (787 before)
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

    @Test func bigCountriesKeepAFeaturedFloorUnderTheAIFlag() throws {
        let c = try Self.load()
        var total: [String: Int] = [:]
        var feat: [String: Int] = [:]
        for p in active(c) {
            for code in Set(p.countryCodes) {
                total[code, default: 0] += 1
                if p.isFeatured { feat[code, default: 0] += 1 }
            }
        }
        // The old guarantee (40 featured in every country with 40+ places) described the old algorithm. What the AI flag measures:
        // 40+ places -> at least 9 featured (MD 9/44), 100+ -> at least 23 (MK 23/105), 200+ -> at least 42 (SI 42/245).
        // The floors below keep a margin under those numbers.
        for (minPlaces, minFeatured) in [(40, 5), (100, 15), (200, 30)] {
            let bad = total.filter { $0.value >= minPlaces && feat[$0.key, default: 0] < minFeatured }
                .map { "\($0.key): \(feat[$0.key, default: 0])/\($0.value)" }.sorted()
            #expect(bad.isEmpty, "countries with \(minPlaces)+ places and fewer than \(minFeatured) featured: \(bad)")
        }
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
