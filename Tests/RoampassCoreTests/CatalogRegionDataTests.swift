import Testing
import Foundation
@testable import RoampassCore

/// Validates region / popularity in the BUNDLED catalog.json. Red until the catalog is rebuilt.
struct CatalogRegionDataTests {
    static func load() throws -> Catalog { try CatalogDataTests.load() }

    static func hasRegion(_ p: Place) -> Bool {
        guard let r = p.region else { return false }
        return !r.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func active(_ c: Catalog) -> [Place] { c.places.filter { !$0.retired } }

    static func fraction(_ ps: [Place]) -> Double {
        ps.isEmpty ? 0 : Double(ps.filter(hasRegion).count) / Double(ps.count)
    }

    @Test func usNationalAndRegionalPlacesMostlyHaveARegion() throws {
        let c = try Self.load()
        let ps = Self.active(c).filter { $0.countryCodes.contains("US") && ($0.kind == .national || $0.kind == .regional) }
        #expect(ps.count > 100)
        let f = Self.fraction(ps)
        #expect(f >= 0.98, "US national/regional with region: \(f)")
    }

    @Test func allUSNationalParksHaveARegion() throws {
        let c = try Self.load()
        let parks = Self.active(c).filter { $0.countryCodes.contains("US") && $0.kind == .national && $0.subtype == "national_park" }
        #expect(parks.count >= 63, "national parks found: \(parks.count)")
        let missing = parks.filter { !Self.hasRegion($0) }.map(\.name)
        #expect(missing.isEmpty, "no region: \(missing)")
    }

    @Test func acadiaIsInMaine() throws {
        let c = try Self.load()
        let p = try #require(c.places.first { $0.name == "Acadia National Park" && !$0.retired })
        #expect(p.region == "Maine")
    }

    @Test func yellowstoneRegionContainsAUSState() throws {
        let c = try Self.load()
        let p = try #require(c.places.first { $0.name == "Yellowstone National Park" && !$0.retired })
        let r = try #require(p.region)
        #expect(["Wyoming", "Montana", "Idaho"].contains { r.contains($0) }, "region: \(r)")
    }

    @Test func mostCanadianPlacesHaveARegion() throws {
        let c = try Self.load()
        let ps = Self.active(c).filter { $0.countryCodes.contains("CA") }
        #expect(!ps.isEmpty)
        let f = Self.fraction(ps)
        #expect(f >= 0.97, "CA with region: \(f)")
    }

    @Test func banffIsInAlberta() throws {
        let c = try Self.load()
        let p = try #require(c.places.first { $0.name == "Banff National Park" && !$0.retired })
        #expect(p.region == "Alberta")
    }

    @Test func mostPlacesOverallHaveARegion() throws {
        let c = try Self.load()
        let f = Self.fraction(Self.active(c))
        #expect(f >= 0.90, "overall with region: \(f)")
    }

    @Test func regionsAreCleanStrings() throws {
        let c = try Self.load()
        let unresolved = try Regex(#"^Q\d+$"#)
        var bad: [String] = []
        for p in c.places {
            guard let r = p.region else { continue }
            if r != r.trimmingCharacters(in: .whitespacesAndNewlines) || r.isEmpty || r.count > 60
                || r.wholeMatch(of: unresolved) != nil || r.contains("wd:") {
                bad.append("\(p.id)=\(r)")
            }
        }
        #expect(bad.isEmpty, "bad regions: \(bad.prefix(10))")
    }

    @Test func atLeastOneRegionExists() throws {
        // Guards the clean-string test above against passing vacuously.
        let c = try Self.load()
        #expect(c.places.contains(where: Self.hasRegion))
    }

    @Test func mostPlacesHavePopularity() throws {
        let c = try Self.load()
        let ps = Self.active(c)
        let withPop = ps.filter { $0.popularity > 0 }.count
        let f = Double(withPop) / Double(max(ps.count, 1))
        #expect(f >= 0.95, "with popularity: \(f)")
    }

    @Test(arguments: ["Eiffel Tower", "Taj Mahal", "Yellowstone National Park", "Grand Canyon National Park"])
    func famousPlacesAreInTheGlobalTop400OfTheSuggestionsList(name: String) throws {
        // The product's "global top" is the list the user sees: featured places by the worldwide RPS (`popular()` with the default
        // groups; owner decision 2026-12-23). Cities and capitals are not part of it (they have no base group), so no filter is needed.
        // The ratings live in the bundled database, not in catalog.json.
        let c = try BundledRpsCatalog.load()
        let ranked = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 1_500, excluding: [], enabled: Enabled.of())
        #expect(ranked.count == 1_500)
        #expect(ranked.allSatisfy { $0.isFeatured }, "the suggestions list holds featured places only")
        let top = ranked.prefix(400)
        #expect(top.contains { $0.name == name }, "\(name) not in the top 400 of the suggestions list")
    }
}

/// Cities added in the final catalog rebuild and a renamed gate.
struct CatalogRebuildSpotTests {
    private func place(_ id: String) throws -> Place {
        try #require(try CatalogDataTests.load().place(id: id))
    }

    @Test func kharkivIsAFeaturedUkrainianCity() throws {
        let p = try place("wd:Q42308")
        #expect(p.name == "Kharkiv")
        #expect(p.countryCodes == ["UA"])
        #expect(p.region == "Kharkiv Oblast")
        #expect(p.isFeatured && !p.retired)
        #expect(p.kind == .landmark && p.subtype == "city")
        // Owner decision: no longer an Iconic city, only a regional one.
        #expect(p.interests == [.regionalCities])
    }

    /// Owner flagged both as the wrong category: they are plain landmarks, not castles.
    @Test(arguments: [("wd:Q35525", "White House", "US"), ("wd:Q42182", "Buckingham Palace", "GB")])
    func whiteHouseAndBuckinghamPalaceAreLandmarksNotCastles(_ row: (String, String, String)) throws {
        let p = try place(row.0)
        #expect(p.name == row.1 && p.countryCodes == [row.2])
        #expect(p.kind == .landmark && p.subtype == "landmark", "\(row.1): \(p.subtype)")
        #expect(!p.interests.contains(.castles), "\(row.1) carries the castles tag")
        #expect(p.isFeatured && p.kindCategory == .landmarks)
    }

    @Test func zurichIsAFeaturedSwissCity() throws {
        let p = try place("wd:Q72")
        #expect(p.name == "Zurich")
        #expect(p.countryCodes == ["CH"])
        #expect(p.isFeatured && !p.retired)
        #expect(p.interests == [.cities])
    }

    @Test func goldenGateJerusalemKeepsCountryPS() throws {
        let p = try place("wd:Q1367167")
        #expect(p.name == "Golden Gate, Jerusalem")
        #expect(p.countryCodes == ["PS"])
    }
}
