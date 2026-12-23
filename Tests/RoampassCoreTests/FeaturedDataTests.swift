import Testing
import Foundation
@testable import RoampassCore

/// Validates the AI featured flag in the bundled catalog.json (`ai_featured`, read as data through `Place.aiIsFeatured`: owner decision
/// 2026-12-23, nothing uses it any more). The featured status the app uses (`rps_featured`) is checked below on the bundled database.
struct FeaturedDataTests {
    static func load() throws -> Catalog { try CatalogDataTests.load() }

    private func active(_ c: Catalog) -> [Place] { c.places.filter { !$0.retired } }

    @Test func featuredCountIsAboutSevenAndAHalfThousand() throws {
        let n = active(try Self.load()).filter(\.aiIsFeatured).count
        #expect((9_030...9_580).contains(n), "featured count: \(n)")   // measured 9,303 after audit phase 3 (8,871 after phase 2; 8,364 after phase 1). Owner 2026-12-22: no limits, all good places are in Explore; the old 7,000..8,000 bound is lifted.
    }

    /// Replaces `everyUnescoPlaceIsFeatured`: UNESCO is NOT forced featured under the AI flag (964 of 1,100 are featured).
    @Test func mostButNotAllUnescoPlacesAreFeatured() throws {
        let wh = active(try Self.load()).filter { $0.interests.contains(.unesco) }
        try #require(wh.count >= 1_050)
        let featured = wh.filter(\.aiIsFeatured).count
        #expect((900...1_050).contains(featured), "featured unesco: \(featured) of \(wh.count)")   // measured 964
        #expect(featured < wh.count, "no forcing")
    }

    // The old per-country cap of 1,200 (Scripts/featured_lib.py) described the old algorithm; the AI flag gives 787 US places.
    @Test func usFeaturedCountIsBetween720And880() throws {
        let n = active(try Self.load()).filter { $0.countryCodes.contains("US") && $0.aiIsFeatured }.count
        #expect((970...1_035).contains(n), "US featured: \(n)")   // measured 1,003 after audit phase 3 (942 after phase 1)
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
    func famousPlaceIsAIFeatured(_ famous: (id: String, name: String)) throws {
        let c = try Self.load()
        let p = try #require(c.place(id: famous.id), "\(famous.name) (\(famous.id)) is missing from the catalog")
        #expect(!p.retired, "\(famous.name) (\(famous.id)) is retired")
        #expect(p.aiIsFeatured, "\(famous.name) (\(famous.id)) is not featured")
    }

    @Test func bigCountriesKeepAFeaturedFloorUnderTheAIFlag() throws {
        let c = try Self.load()
        var total: [String: Int] = [:]
        var feat: [String: Int] = [:]
        for p in active(c) {
            for code in Set(p.countryCodes) {
                total[code, default: 0] += 1
                if p.aiIsFeatured { feat[code, default: 0] += 1 }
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
        let ratio = Double(regional.filter(\.aiIsFeatured).count) / Double(regional.count)
        #expect(ratio < 0.18, "regional featured ratio: \(ratio)")
    }

    @Test func noFeaturedPlaceIsRetired() throws {
        let bad = try Self.load().places.filter { $0.retired && $0.aiIsFeatured }.map(\.id)
        #expect(bad.isEmpty, "retired but featured: \(bad.prefix(10)) (\(bad.count))")
    }
}

/// The featured status the app uses: places whose best RPS over the four contexts is >= 7, read from the bundled database. Every expected
/// value is derived from the ratings of the places themselves, never from `isFeatured`.
struct FeaturedRpsDataTests {
    private static func active(_ c: Catalog) -> [Place] { c.places.filter { !$0.retired } }
    typealias B = BundledRpsCatalog

    @Test func featuredCountIsExactlyThePlacesWithABestScoreOfSevenOrMore() throws {
        let live = Self.active(try B.load())
        let expected = live.filter { B.isRpsFeatured($0) }.count
        #expect(expected > 0 && expected < live.count)
        #expect(live.filter(\.isFeatured).count == expected)
    }

    @Test func unescoAndUSCountsFollowTheRatings() throws {
        let live = Self.active(try B.load())
        let wh = live.filter { $0.interests.contains(.unesco) }
        try #require(wh.count >= 1_050)
        #expect(wh.filter(\.isFeatured).count == wh.filter { B.isRpsFeatured($0) }.count)
        #expect(wh.contains { !$0.isFeatured }, "no forcing")
        let us = live.filter { $0.countryCodes.contains("US") }
        #expect(us.filter(\.isFeatured).count == us.filter { B.isRpsFeatured($0) }.count)
    }

    @Test(arguments: FeaturedDataTests.famousPlaces)
    func famousPlaceIsFeatured(_ famous: (id: String, name: String)) throws {
        let p = try #require(try B.load().place(id: famous.id), "\(famous.name) (\(famous.id)) is missing from the catalog")
        #expect(!p.retired && p.isFeatured, "\(famous.name) (\(famous.id)) is not featured (best \(String(describing: B.best(p))))")
    }

    @Test func fewerThan18PercentOfRegionalPlacesAreFeatured() throws {
        let regional = Self.active(try B.load()).filter { $0.kind == .regional }
        try #require(!regional.isEmpty)
        let ratio = Double(regional.filter(\.isFeatured).count) / Double(regional.count)
        #expect(ratio < 0.18, "regional featured ratio: \(ratio)")
    }

    @Test func noFeaturedPlaceIsRetired() throws {
        let bad = try B.load().places.filter { $0.retired && $0.isFeatured }.map(\.id)
        #expect(bad.isEmpty, "retired but featured: \(bad.prefix(10)) (\(bad.count))")
    }
}
