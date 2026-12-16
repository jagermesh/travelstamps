import Testing
import Foundation
@testable import RoampassCore

/// Data rules for the bundled catalog.json: no dissolved entities as regions, consistent region lists,
/// Crimea under internationally recognised borders.
struct CatalogHistoricalDataTests {
    private static let historicalMarkers = ["soviet", "socialist", "ussr", "yugoslav", "czechoslovak", "east germany"]

    @Test func noRegionNamesADissolvedEntity() throws {
        let c = try CatalogDataTests.load()
        var bad: [String] = []
        for p in c.places {
            for r in p.allRegions {
                let folded = r.lowercased()
                if Self.historicalMarkers.contains(where: { folded.contains($0) }) {
                    bad.append("\(p.name) [\(p.id)]: \(r)")
                }
            }
        }
        #expect(bad.isEmpty, "historical regions (\(bad.count)): \(bad.prefix(15))")
    }

    @Test func regionsHaveNoDuplicates() throws {
        let c = try CatalogDataTests.load()
        let bad = c.places.filter { Set($0.regions).count != $0.regions.count }.map(\.id)
        #expect(bad.isEmpty, "duplicate regions (\(bad.count)): \(bad.prefix(10))")
    }

    @Test func firstOfRegionsEqualsRegion() throws {
        let c = try CatalogDataTests.load()
        let bad = c.places.filter { !$0.regions.isEmpty && $0.regions.first != $0.region }.map(\.id)
        #expect(bad.isEmpty, "regions.first != region (\(bad.count)): \(bad.prefix(10))")
    }

    @Test func regionIsNilOnlyWhenRegionsIsEmpty() throws {
        let c = try CatalogDataTests.load()
        let bad = c.places.filter { $0.region == nil && !$0.regions.isEmpty }.map(\.id)
        #expect(bad.isEmpty, "nil region with non-empty regions (\(bad.count)): \(bad.prefix(10))")
    }

    private func crimea(_ c: Catalog) -> [Place] {
        c.places.filter { (44.3...46.3).contains($0.latitude) && (32.4...36.7).contains($0.longitude) }
    }

    @Test func crimeanPlacesBelongToUkraineOnly() throws {
        let c = try CatalogDataTests.load()
        let bad = crimea(c).filter { $0.countryCodes != ["UA"] }.map { "\($0.name) \($0.countryCodes)" }
        #expect(bad.isEmpty, "Crimean places not exactly [UA] (\(bad.count)): \(bad)")
    }

    @Test func crimeaCheckIsNotVacuous() throws {
        let c = try CatalogDataTests.load()
        let inBox = crimea(c)
        try #require(inBox.count >= 8, "only \(inBox.count) places in the Crimea box")
        // Looked up by Wikidata QID; the names are only for the failure messages.
        let ids = Set(inBox.map(\.id))
        for (id, name) in [("wd:Q638445", "Chersonesus"), ("wd:Q1055311", "Livadia Palace"), ("wd:Q1353643", "Swallow's Nest")] {
            #expect(ids.contains(id), "\(name) (\(id)) not found in the Crimea box")
        }
    }

    private static let occupiedRegions: Set<String> = ["Donetsk Oblast", "Luhansk Oblast", "Zaporizhzhia Oblast", "Kherson Oblast",
                                                       "Autonomous Republic of Crimea", "Sevastopol"]

    /// Every place in these Ukrainian regions belongs to Ukraine only (the Crimea box test above stays as it is).
    @Test func placesInTheOccupiedRegionsBelongToUkraineOnly() throws {
        let c = try CatalogDataTests.load()
        let inRegions = c.places.filter { p in !p.regions.isEmpty ? !Set(p.regions).isDisjoint(with: Self.occupiedRegions) : p.region.map(Self.occupiedRegions.contains) ?? false }
        try #require(inRegions.count >= 30, "places in the six regions: \(inRegions.count)")   // measured 40
        let bad = inRegions.filter { $0.countryCodes != ["UA"] }.map { "\($0.name) \($0.id) \($0.countryCodes)" }
        #expect(bad.isEmpty, "places in the occupied regions not exactly [UA] (\(bad.count)): \(bad)")
    }

    @Test(arguments: [("wd:Q134279", "Luhansk"), ("wd:Q43070", "Donetsk"), ("wd:Q19566", "Simferopol"), ("wd:Q33349", "Melitopol"), ("wd:Q156732", "Kherson"),
                                                              ("wd:Q4329256", "Obytichna Spit"), ("wd:Q4084156", "Berdiansk Spit")])
    func namedOccupiedCitiesAreUkraineOnly(_ row: (String, String)) throws {
        let p = try #require(try CatalogDataTests.load().place(id: row.0), "\(row.1) missing")
        #expect(p.countryCodes == ["UA"], "\(row.1): \(p.countryCodes)")
    }

    @Test func luhanskStaysOutOfTheAIFeaturedSet() throws {
        let p = try #require(try CatalogDataTests.load().place(id: "wd:Q134279"))
        #expect(!p.isFeatured, "Luhansk must stay ai_featured false")
    }
}
