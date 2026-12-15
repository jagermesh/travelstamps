import Testing
import Foundation
@testable import RoampassCore

// Regression list from the catalog agent after the owner's retyping: living cities are subtype city (biome city), ancient
// settlements are archaeological sites (Historic sites), cathedrals and the Acropolis stay world heritage. Data-bound: these
// stay red until the catalog agent's final report lands (marked below).
struct CatalogRetypeRegressionTests {
    private func place(_ id: String) throws -> Place {
        try #require(try CatalogDataTests.load().place(id: id), "\(id) is missing from the real catalog")
    }

    @Test(arguments: [("wd:Q85", "Cairo"), ("wd:Q87", "Alexandria"), ("wd:Q365", "Cologne"), ("wd:Q1309", "Maastricht"),
                      ("wd:Q1524", "Athens"), ("wd:Q3766", "Damascus"), ("wd:Q5826", "Xi'an"), ("wd:Q13666", "Messina"),
                      ("wd:Q5687", "Jericho"), ("wd:Q477232", "Aktobe")])
    func livingCitiesAreSubtypeCityWithCityBiome(_ row: (String, String)) throws {
        let p = try place(row.0)
        #expect(p.subtype == "city" && p.biome == .city, "\(row.1) \(row.0): \(p.subtype) / \(p.biome)")
    }

    @Test func heritagePlacesKeepTheirTypeAndCarryTheUnescoTag() throws {
        // World Heritage is a collection now: these carry the unesco tag whatever their subtype is (DATA-BOUND until the tag lands).
        #expect(try place("wd:Q4176").interests.contains(.unesco), "Cologne Cathedral")
        #expect(try place("wd:Q131013").interests.contains(.unesco), "Acropolis")
        #expect(try place("wd:Q638445").subtype == "archaeological_site", "Chersonesus")
        #expect(try place("wd:Q5788").subtype == "archaeological_site", "Petra: ancient settlements are Historic sites")
        #expect(try place("wd:Q5788").interests.contains(.unesco), "Petra")
    }

    @Test func landmarksOfOtherTypesKeepTheirType() throws {
        #expect(try place("wd:Q40758").biome == .volcano || (try place("wd:Q40758").subtype == "mountain"), "Damavand is a mountain")
        let museum = try place("wd:Q19675")
        #expect(museum.subtype == "museum" && museum.interests.contains(.museums), "Louvre")
        let castle = try place("wd:Q51252")
        #expect(castle.subtype == "castle" && castle.interests == [.castles, .museums], "wd:Q51252: \(castle.subtype) \(castle.interests)")
    }

    /// DATA-BOUND: red until the catalog agent switches Stonehenge from archaeological_site (owner wants it in Landmarks).
    @Test func stonehengeIsAFeaturedMonumentInLandmarks() throws {
        let p = try place("wd:Q39671")
        #expect(p.subtype == "monument" && p.isFeatured, "Stonehenge: \(p.subtype), featured \(p.isFeatured)")
        #expect(p.groups(enabled: [], hiddenBase: []) == [.landmarks])
    }
}
