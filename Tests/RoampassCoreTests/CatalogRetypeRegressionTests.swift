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
        // Uffizi Gallery: no longer a castle (the museum rule applies).
        let uffizi = try place("wd:Q51252")
        #expect(uffizi.subtype == "museum" && uffizi.interests == [.museums], "wd:Q51252: \(uffizi.subtype) \(uffizi.interests)")
    }

    /// Real castles stay castles after the palace retype. Borderline palaces (Versailles and the like) are deliberately NOT
    /// asserted: the owner decision is pending.
    @Test(arguments: [("wd:Q4152", "Neuschwanstein Castle"), ("wd:Q42646", "Windsor Castle"), ("wd:Q212065", "Edinburgh Castle")])
    func realCastlesStayCastlesWithTheTag(_ row: (String, String)) throws {
        let p = try place(row.0)
        #expect(p.name == row.1 && p.subtype == "castle" && p.interests.contains(.castles), "\(row.1): \(p.subtype) \(p.interests)")
    }

    /// DATA-BOUND: red until the catalog agent switches Stonehenge from archaeological_site (owner wants it in Landmarks).
    @Test func stonehengeIsAFeaturedMonumentInLandmarks() throws {
        let p = try place("wd:Q39671")
        #expect(p.subtype == "monument" && p.isFeatured, "Stonehenge: \(p.subtype), featured \(p.isFeatured)")
        #expect(p.categories(in: Enabled.of([], hidden: [])) == [.landmarks])
    }

    /// Final catalog: subtype and unesco tag of well-known UNESCO places (the tag is carried whatever the subtype is).
    @Test(arguments: [("wd:Q9141", "Taj Mahal", "archaeological_site"), ("wd:Q131013", "Acropolis", "archaeological_site"),
                      ("wd:Q587584", "Stonehenge inscription", "archaeological_site"), ("wd:Q5788", "Petra", "archaeological_site"),
                      ("wd:Q5724", "Anuradhapura", "archaeological_site"), ("wd:Q4176", "Cologne Cathedral", "cathedral"),
                      ("wd:Q180274", "Chartres", "cathedral"), ("wd:Q9202", "Statue of Liberty", "monument"),
                      ("wd:Q45178", "Sydney Opera House", "monument"), ("wd:Q62378", "Tower of London", "castle"),
                      ("wd:Q2028", "Verona", "city"), ("wd:Q237", "Vatican City", "capital"), ("wd:Q2900", "Quito", "capital"),
                      ("wd:Q2844", "Brasilia", "capital"), ("wd:Q151963", "Museum Island", "museum")])
    func unescoPlacesHaveTheirTypeAndTheTag(_ row: (String, String, String)) throws {
        let p = try place(row.0)
        #expect(p.subtype == row.2, "\(row.1) \(row.0): subtype \(p.subtype)")
        #expect(p.interests.contains(.unesco), "\(row.1) \(row.0) lacks the unesco tag")
        #expect(p.isFeatured, "\(row.1) is a UNESCO place and must be featured")
    }

    @Test func museumIslandIsATaggedMuseum() throws {
        #expect(try place("wd:Q151963").interests.contains(.museums))
    }

    @Test func stonehengeLandmarkIsAMonumentAndTheInscriptionIsASeparateArchaeologicalSite() throws {
        #expect(try place("wd:Q39671").subtype == "monument")
        #expect(try place("wd:Q39671").id != "wd:Q587584")
    }
}
