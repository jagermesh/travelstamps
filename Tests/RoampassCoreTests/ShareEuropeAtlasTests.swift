import Testing
import Foundation
@testable import RoampassCore

/// The Europe share card: an atlas of COUNTRIES (tiles are countries, not subdivisions), analogous to the US states card.
///
/// Core API to implement (additive; every existing caller and test keeps working):
///  - `Continent.countryCodes: [String]`: the codes of the static table for that continent, upper-case, sorted ascending, no duplicates
///    (europe: 53 codes, the table in Continent.swift, Russia included; the table stays the single source).
///  - `ShareRegion.europe`, appended: `ShareRegion.allCases == [.usStates, .canada, .australia, .europe]`.
///  - `ShareRegion.countryCodes: [String]`: ["US"], ["CA"], ["AU"] and, for europe, `Continent.europe.countryCodes`.
///  - `ShareRegion.isContinentAtlas: Bool`: true for europe only (its tiles are countries; the three others are subdivision atlases).
///  - `ShareRegion.countryCode: String` keeps its value for the three existing regions and returns "" for europe (there is no single
///    country; callers use `countryCodes` / `isContinentAtlas`).
///  - `ShareCards.regionsAvailable(visitsByCountry:)`: a region is available when ANY of its `countryCodes` has >= 1 visit (codes
///    compared case-insensitively); order stays `ShareRegion.allCases`. Russia counts for europe: visited places are always counted.
///  - `struct ShareAtlasTile: Equatable, Sendable { let code: String; let visited: Bool }` and
///    `struct ShareContinentAtlas: Equatable, Sendable { let tiles: [ShareAtlasTile]; let visited: Int; let total: Int }`.
///  - `ShareCards.continentAtlas(_ region: ShareRegion, catalogCountryCodes: [String], visitsByCountry: [String: Int]) -> ShareContinentAtlas?`
///    nil for a region that is not a continent atlas, and nil when none of the tiles is visited. The tiles are the catalog's country
///    codes (upper-cased, deduplicated) that are in `region.countryCodes`, sorted by code ascending: TOTAL = tiles.count, which is
///    the number of European countries present in the catalog (49 today: the continent table has 53, and GI, GG, SJ and AX have no
///    place in the catalog). A tile is visited when `visitsByCountry` has >= 1 for its code (case-insensitive); `visited` counts them.
///    A visit in a continent code that is not in the catalog adds no tile (it only makes the card available).
///  - `ShareCaption.text(kind: .regions(.europe), ...)`: "My travels so far: N of M European countries. Roampass: Travel Passport"
///    (regionVisited of regionTotal; "1 of 49 European countries" keeps "countries": the label is the whole set, not the count).
struct ShareEuropeAtlasTests {
    private static let europeCodes = "AL AD AT BY BE BA BG HR CY CZ DK EE FO FI FR DE GI GR GG VA HU IS IE IM IT JE XK LV LI LT LU MT MD MC ME NL MK NO PL PT RO RU SM RS SK SI ES SJ SE CH UA GB AX"
        .split(separator: " ").map(String.init)

    // MARK: The continent table

    @Test func theEuropeanCodesAreTheTableSortedAndWithoutDuplicates() {
        let codes = Continent.europe.countryCodes
        #expect(codes == Self.europeCodes.sorted(), "the 53 codes of the table, ascending")
        #expect(codes.count == 53 && Set(codes).count == 53)
        #expect(codes.contains("RU") && codes.contains("CY") && !codes.contains("TR") && !codes.contains("GE"))
        #expect(codes.allSatisfy { Continent.of(countryCode: $0) == .europe && $0 == $0.uppercased() && $0.count == 2 })
    }

    @Test func everyContinentListsItsOwnCodesAndTheListsPartitionTheTable() {
        var all = Set<String>()
        for continent in Continent.allCases {
            let codes = continent.countryCodes
            #expect(!codes.isEmpty && codes == codes.sorted() && Set(codes).count == codes.count, "\(continent)")
            #expect(codes.allSatisfy { Continent.of(countryCode: $0) == continent }, "\(continent)")
            #expect(all.isDisjoint(with: codes), "\(continent) overlaps another continent")
            all.formUnion(codes)
        }
        #expect(Continent.of(countryCode: "us") == .northAmerica && all.contains("US") && all.count >= 240, "codes in the table: \(all.count)")
    }

    // MARK: ShareRegion

    @Test func europeIsAContinentAtlasAndTheOthersAreNot() {
        #expect(ShareRegion.allCases == [.usStates, .canada, .australia, .europe])
        #expect(ShareRegion.europe.isContinentAtlas)
        for r in [ShareRegion.usStates, .canada, .australia] { #expect(!r.isContinentAtlas, "\(r)") }
        #expect(ShareRegion.usStates.countryCodes == ["US"] && ShareRegion.canada.countryCodes == ["CA"] && ShareRegion.australia.countryCodes == ["AU"])
        #expect(ShareRegion.europe.countryCodes == Continent.europe.countryCodes)
        #expect(ShareRegion.usStates.countryCode == "US" && ShareRegion.canada.countryCode == "CA" && ShareRegion.australia.countryCode == "AU", "existing callers keep working")
        #expect(ShareRegion.europe.countryCode.isEmpty, "no single country")
    }

    // MARK: Availability

    @Test func aVisitInAnyEuropeanCountryMakesTheEuropeCardAvailable() {
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["FR": 1]) == [.europe])
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["fr": 2]) == [.europe], "case-insensitive")
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["RU": 1]) == [.europe], "Russia counts: visited places are always counted")
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["CY": 1]) == [.europe], "Cyprus is in the table's Europe")
        for code in Self.europeCodes { #expect(ShareCards.regionsAvailable(visitsByCountry: [code: 1]) == [.europe], "\(code)") }
    }

    @Test func noEuropeCardWithoutAVisitInEurope() {
        #expect(ShareCards.regionsAvailable(visitsByCountry: [:]).isEmpty)
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["FR": 0, "DE": 0]).isEmpty, "zero visits do not count")
        for code in ["TR", "GE", "AM", "AZ", "KZ", "EG", "JP", "BR", "AU", "", "XX", "EUROPE"] where !["AU"].contains(code) {
            #expect(!ShareCards.regionsAvailable(visitsByCountry: [code: 3]).contains(.europe), "'\(code)' is not in Europe")
        }
    }

    @Test func theRegionOrderIsFixedWithEuropeLast() {
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["FR": 1, "AU": 1, "US": 1, "CA": 1]) == [.usStates, .canada, .australia, .europe])
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["DE": 1, "US": 1]) == [.usStates, .europe])
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["AU": 5, "GB": 5]) == [.australia, .europe])
    }

    @Test func theEuropeCardJoinsTheListAfterTheOtherRegions() {
        let k = ShareCards.available(interestGroups: [ShareRingInput(id: "a", title: "A", visited: 2, total: 5)], earnedAwards: [],
                                     visitedCountries: 3, visitsByCountry: ["US": 1, "FR": 1, "DE": 2], totalVisits: 4)
        #expect(k == [.interests, .countries, .regions(.usStates), .regions(.europe)])
        #expect(ShareCards.available(interestGroups: [], earnedAwards: [], visitedCountries: 1, visitsByCountry: ["FR": 1], totalVisits: 1)
                == [.countries, .regions(.europe)])
        #expect(ShareCards.available(interestGroups: [], earnedAwards: [], visitedCountries: 1, visitsByCountry: ["FR": 1], totalVisits: 0).isEmpty,
                "no visits, no cards")
    }

    // MARK: The atlas data (tiles for the UI)

    private static let catalogCodes = europeCodes.filter { !["GI", "GG", "SJ", "AX"].contains($0) } + ["US", "TR", "fr"]   // mixed with non-European and a duplicate

    @Test func theTilesAreTheCatalogsEuropeanCountriesSortedByCode() throws {
        let atlas = try #require(ShareCards.continentAtlas(.europe, catalogCountryCodes: Self.catalogCodes, visitsByCountry: ["FR": 2, "DE": 1]))
        #expect(atlas.total == 49 && atlas.tiles.count == 49)
        #expect(atlas.tiles.map(\.code) == Self.europeCodes.filter { !["GI", "GG", "SJ", "AX"].contains($0) }.sorted(), "catalog-present European codes, ascending, no US or TR, no duplicate FR")
        #expect(atlas.visited == 2 && atlas.tiles.filter(\.visited).map(\.code) == ["DE", "FR"])
    }

    @Test func aTileIsVisitedWithOneVisitAndNotWithZeroAndCodesAreCaseInsensitive() throws {
        let atlas = try #require(ShareCards.continentAtlas(.europe, catalogCountryCodes: Self.catalogCodes, visitsByCountry: ["it": 3, "ES": 0, "Pt": 1, "RU": 1]))
        #expect(atlas.tiles.filter(\.visited).map(\.code) == ["IT", "PT", "RU"], "Russia is a tile like the others")
        #expect(atlas.visited == 3 && atlas.total == 49)
    }

    @Test func aVisitOutsideEuropeOrOutsideTheCatalogAddsNoTile() throws {
        let atlas = try #require(ShareCards.continentAtlas(.europe, catalogCountryCodes: Self.catalogCodes, visitsByCountry: ["FR": 1, "US": 9, "TR": 4, "GI": 2, "XX": 1]))
        #expect(atlas.visited == 1 && atlas.total == 49, "GI is a European code with no catalog place: no tile")
        #expect(!atlas.tiles.contains { $0.code == "GI" || $0.code == "US" })
    }

    @Test func noVisitInTheCatalogsEuropeMeansNoAtlas() {
        #expect(ShareCards.continentAtlas(.europe, catalogCountryCodes: Self.catalogCodes, visitsByCountry: [:]) == nil)
        #expect(ShareCards.continentAtlas(.europe, catalogCountryCodes: Self.catalogCodes, visitsByCountry: ["US": 3, "FR": 0]) == nil)
        #expect(ShareCards.continentAtlas(.europe, catalogCountryCodes: [], visitsByCountry: ["FR": 1]) == nil, "an empty catalog has no tiles")
    }

    @Test func onlyContinentAtlasesHaveTiles() {
        for r in [ShareRegion.usStates, .canada, .australia] {
            #expect(ShareCards.continentAtlas(r, catalogCountryCodes: Self.catalogCodes, visitsByCountry: ["US": 1, "CA": 1, "AU": 1]) == nil, "\(r)")
        }
    }

    @Test func theCaptionCountsComeFromTheAtlas() throws {
        let atlas = try #require(ShareCards.continentAtlas(.europe, catalogCountryCodes: Self.catalogCodes, visitsByCountry: ["FR": 1, "DE": 1, "PL": 1]))
        let counts = ShareCaptionCounts(regionVisited: atlas.visited, regionTotal: atlas.total)
        #expect(ShareCaption.text(kind: .regions(.europe), counts: counts, appStoreURL: nil)
                == "My travels so far: 3 of 49 European countries. Roampass: Travel Passport")
    }

    // MARK: Caption

    @Test func theEuropeCaptionNamesTheCountries() {
        let c = ShareCaptionCounts(regionVisited: 12, regionTotal: 49)
        #expect(ShareCaption.text(kind: .regions(.europe), counts: c, appStoreURL: nil) == "My travels so far: 12 of 49 European countries. Roampass: Travel Passport")
        let one = ShareCaptionCounts(regionVisited: 1, regionTotal: 49)
        #expect(ShareCaption.text(kind: .regions(.europe), counts: one, appStoreURL: nil) == "My travels so far: 1 of 49 European countries. Roampass: Travel Passport")
        let url = URL(string: "https://apps.apple.com/app/id1234567890")!
        #expect(ShareCaption.text(kind: .regions(.europe), counts: c, appStoreURL: url)
                == "My travels so far: 12 of 49 European countries. Roampass: Travel Passport\nhttps://apps.apple.com/app/id1234567890")
    }

    @Test func theEuropeCaptionIsSafeAndShort() {
        let neg = ShareCaptionCounts(regionVisited: -3, regionTotal: -49)
        let text = ShareCaption.text(kind: .regions(.europe), counts: neg, appStoreURL: nil)
        #expect(text == "My travels so far: 0 of 0 European countries. Roampass: Travel Passport")
        let long = URL(string: "https://apps.apple.com/us/app/" + String(repeating: "a", count: 70))!
        #expect(ShareCaption.text(kind: .regions(.europe), counts: ShareCaptionCounts(regionVisited: 49, regionTotal: 49), appStoreURL: long).count < 200)
    }

    // MARK: Real catalog

    @Test func theRealCatalogHas49EuropeanCountriesAndRussiaIsOneOfThem() throws {
        let c = try CatalogDataTests.load()
        let codes = c.countries.map(\.countryCode)
        let atlas = try #require(ShareCards.continentAtlas(.europe, catalogCountryCodes: codes, visitsByCountry: ["RU": 1, "FR": 1]))
        #expect(atlas.total == 49, "European countries with a profile in the catalog: \(atlas.total)")   // measured: 53 table codes minus GI, GG, SJ, AX
        #expect(atlas.visited == 2 && atlas.tiles.contains { $0.code == "RU" && $0.visited })
        let missing = Continent.europe.countryCodes.filter { !codes.contains($0) }
        #expect(missing == ["AX", "GG", "GI", "SJ"], "table codes without a catalog country: \(missing)")
        // Every European place of the catalog belongs to a tile, so a visit anywhere in Europe lights a tile.
        let tiles = Set(atlas.tiles.map(\.code))
        let stray = c.places.filter { !$0.retired && $0.countryCodes.contains { Continent.of(countryCode: $0) == .europe && !tiles.contains($0) } }
        #expect(stray.isEmpty, "European places whose country is not a tile: \(stray.prefix(3).map(\.id))")
    }
}
