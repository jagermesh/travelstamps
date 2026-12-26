import Testing
import Foundation
@testable import RoampassCore

/// Owner decision 2026-12-23: all US ski resorts are in the catalog with the `skiResorts` tag and EMPTY ratings (US ski rule in
/// `Scripts/interest_sets.py`, `us_ski_items()`). 327 places were added (326 from Wikidata plus the owner landmark Massanutten wd:Q1374774); every older place is unchanged except that 11 real ski resorts gained the tag (2026-12-24: Boyce Park is not one of them).
struct NewUSSkiPlacesTests {
    /// Stored ratings and `rps_featured` come only from the SQLite file, so this raw catalog (not the AI view) is used for them.
    private static let rawSQLite = Result { try Catalog(databaseAt: FinalCatalog.sqliteURL) }

    /// Owner task 2026-12-24: every new US ski place has a US state in `city_region`. These 15 had none until then; their states are pinned.
    static let filledStates: [String: String] = [
        "wd:Q4735998": "California", "wd:Q6415898": "California", "wd:Q7548314": "California", "wd:Q109284505": "California",
        "wd:Q5532980": "Colorado", "wd:Q15229111": "Pennsylvania", "wd:Q17142405": "Wisconsin", "wd:Q48976629": "Wisconsin",
        "wd:Q28407653": "Vermont", "wd:Q28450459": "Utah", "wd:Q55606086": "Minnesota", "wd:Q105883515": "Massachusetts",
        "wd:Q106041132": "New Mexico", "wd:Q106178840": "New Mexico", "wd:Q109256882": "Washington",
    ]

    @Test(arguments: FinalCatalogSource.allCases) func everyNewPlaceHasAStateAndTheFifteenFilledOnesAreRight(_ source: FinalCatalogSource) throws {
        let places = try FinalCatalog.catalog(source).places
        let ids = NewUSSkiPlaces.ids(places)
        let missing = places.filter { ids.contains($0.id) && ($0.region ?? "").trimmingCharacters(in: .whitespaces).isEmpty }.map(\.id)
        #expect(missing.isEmpty, "places without a state: \(missing.sorted())")
        for (id, state) in Self.filledStates {
            #expect(ids.contains(id))
            #expect(places.first { $0.id == id }?.region == state, "\(id)")
        }
        #expect(Self.filledStates.count == 15)
    }

    @Test(arguments: FinalCatalogSource.allCases) func exactly327NewPlacesAreKnownByTheirIDs(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let ids = NewUSSkiPlaces.ids(c.places)
        #expect(ids.count == NewUSSkiPlaces.count)
        let digest = FinalFingerprint.fnv(ids.sorted().joined(separator: "\n"))
        #expect(digest == NewUSSkiPlaces.idDigest, "digest \(digest)")
    }

    /// The pre-existing places are exactly the 22,634 of before: the ids outside the new ones hash to the pinned value, none is lost.
    @Test(arguments: FinalCatalogSource.allCases) func thePreExistingPlaceIDsAreTheSameAsBefore(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let old = c.places.map(\.id).filter { !NewUSSkiPlaces.ids(c.places).contains($0) }
        #expect(old.count == 22_634 && c.places.count == 22_634 + NewUSSkiPlaces.count)
        let digest = FinalFingerprint.fnv(old.sorted().joined(separator: "\n"))
        #expect(digest == NewUSSkiPlaces.preExistingIDDigest, "digest \(digest)")
    }

    @Test(arguments: FinalCatalogSource.allCases) func theNewPlacesAreUSSkiResortsInTheirStateWithoutOpinions(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let ids = NewUSSkiPlaces.ids(c.places)
        for p in c.places where ids.contains(p.id) {
            #expect(p.countryCodes == ["US"] && p.subtype == "ski_resort" && p.biome == .mountain, "\(p.id) \(p.name)")
            #expect(p.interests == [.skiResorts], "\(p.id) interests \(p.interests)")
            #expect(!(p.region ?? "").isEmpty, "\(p.id) has no state in city_region")
            #expect(!p.retired && p.opinions == PlaceOpinions() && !p.aiIsFeatured, "\(p.id) has opinions or is featured by the model")
            #expect(p.aiRating == nil || p.aiRating == 0, "\(p.id) ai_rating \(String(describing: p.aiRating))")
        }
    }

    /// The new US ski resorts are the only places in the whole catalog without any opinion.
    @Test(arguments: FinalCatalogSource.allCases) func theNewPlacesAreTheOnlyOnesWithoutOpinions(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let without = Set(c.places.filter { $0.opinions == PlaceOpinions() }.map(\.id))
        #expect(without == NewUSSkiPlaces.ids(c.places))
        #expect(without.count == NewUSSkiPlaces.count)
        #expect(c.places.filter { $0.opinions.claude == nil }.count == NewUSSkiPlaces.count)
    }

    @Test func theNewPlacesHaveNoRatingsAndAreNotFeaturedInTheDatabase() throws {
        let raw = try Self.rawSQLite.get()
        let ids = NewUSSkiPlaces.ids(raw.places)
        #expect(ids.count == NewUSSkiPlaces.count)
        for p in raw.places where ids.contains(p.id) {
            #expect(p.rps == nil, "\(p.id) has rps ratings")
            #expect(!p.isFeatured, "\(p.id) has rps_featured = 1")
        }
    }

    @Test func noRPSRowBelongsToANewPlace() throws {
        let raw = try Self.rawSQLite.get()
        let ids = NewUSSkiPlaces.ids(raw.places)
        #expect(raw.places.filter { $0.rps != nil }.allSatisfy { !ids.contains($0.id) })
        #expect(raw.places.filter { $0.rps != nil }.count > 14_000)
    }

    @Test(arguments: FinalCatalogSource.allCases) func skiResortTagCountsMatch(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let tagged = c.places.filter { $0.interests.contains(.skiResorts) }
        #expect(tagged.count == 507, "tagged \(tagged.count)")
        #expect(tagged.filter { $0.countryCodes.contains("US") }.count == 350)
        #expect(tagged.filter { $0.countryCodes.contains("US") && !NewUSSkiPlaces.ids(c.places).contains($0.id) }.count == 23, "12 older US ski resorts tagged before, 11 older US places tagged now")
        #expect(tagged.filter { !$0.countryCodes.contains("US") }.count == 157, "79 non-US ski resorts before, plus the 78 of 2026-12-25 (none in the US)")
    }

    /// The US ski rule: resorts of the rule are present and tagged; a museum about skiing is not a ski resort and is absent.
    @Test(arguments: ["wd:Q7548711", "wd:Q8026466", "wd:Q19865758", "wd:Q8026497"], FinalCatalogSource.allCases)
    func knownVirginiaAndWestVirginiaResortsArePresentAndTagged(_ id: String, _ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(id, source)
        #expect(p.interests.contains(.skiResorts) && p.subtype == "ski_resort" && p.countryCodes == ["US"] && !p.retired, "\(id) \(p.name)")
        #expect(NewUSSkiPlaces.ids(try FinalCatalog.catalog(source).places).contains(id))
    }

    /// Eleven older places gained the tag (real ski resorts); they keep their opinions and ratings (the opinions and RPS digests include them).
    @Test(arguments: FinalCatalogSource.allCases) func theElevenRetaggedOlderPlacesKeepTheirOpinionsAndAreTagged(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let newSki = NewUSSkiPlaces.ids(c.places)
        let retagged = c.places.filter { NewUSSkiPlaces.retaggedOlder.contains($0.id) }
        #expect(retagged.count == 11)
        for p in retagged {
            #expect(p.interests == [.skiResorts] && p.countryCodes == ["US"] && p.opinions != PlaceOpinions() && !newSki.contains(p.id), "\(p.id) \(p.name)")
        }
    }

    /// Owner decision 2026-12-24: Boyce Park (a Pennsylvania regional park, not a ski resort) is NOT tagged `skiResorts`.
    @Test(arguments: FinalCatalogSource.allCases) func boyceParkIsAPlainRegionalParkWithItsOpinions(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place("wd:Q4952256", source)
        #expect(p.name == "Boyce Park" && p.kind == .regional && p.subtype == "regional_park" && p.region == "Pennsylvania" && p.countryCodes == ["US"])
        #expect(!p.interests.contains(.skiResorts) && p.interests.isEmpty)
        #expect(p.opinions != PlaceOpinions() && p.aiRating == 1.09 && p.aiConfidence == 0.1)
        let newSki = NewUSSkiPlaces.ids(try FinalCatalog.catalog(source).places)
        #expect(!NewUSSkiPlaces.retaggedOlder.contains(p.id) && !newSki.contains(p.id))
    }

    /// Not downhill ski resorts (a museum, a ski dome, a Nordic centre): excluded by `US_SKI_EXCLUDE`, so neither a place nor an alias.
    @Test(arguments: ["wd:Q7534880", "wd:Q96392149", "wd:Q7334330"], FinalCatalogSource.allCases)
    func excludedNonDownhillItemsAreNotInTheCatalog(_ id: String, _ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        #expect(!c.places.contains { $0.id == id }, "\(id) is in the catalog")
        #expect(c.aliases[id] == nil)
    }

    /// Owner landmark Massanutten (Virginia): a new ski place like the others, with no rps rows.
    @Test(arguments: FinalCatalogSource.allCases) func massanuttenIsAnOwnerLandmarkSkiResortInVirginia(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place("wd:Q1374774", source)
        #expect(p.name == "Massanutten" && p.countryCodes == ["US"] && p.subtype == "ski_resort" && p.biome == .mountain)
        #expect(p.interests == [.skiResorts] && p.region == "Virginia" && !p.retired)
        #expect(p.opinions == PlaceOpinions() && !p.aiIsFeatured)
        #expect(NewUSSkiPlaces.ids(try FinalCatalog.catalog(source).places).contains(p.id))
    }

    /// Since 2026-12-25 (owner decision) the Massanutten card carries only our own text: nothing of the census-designated place from
    /// Wikipedia or Wikidata. Checked in the build source and in the bundled database, which is what ships.
    @Test func massanuttenHasNoRpsRowsAndADetailsRecordWithSources() throws {
        let raw = try Self.rawSQLite.get()
        let p = try #require(raw.places.first { $0.id == "wd:Q1374774" })
        #expect(p.rps == nil && !p.isFeatured)
        // Equality with the whole record: no short description, area, elevation, link or any other fact.
        let expected = PlaceDetails(
            summary: "Four-season resort on Massanutten Mountain near Harrisonburg, Virginia, with downhill skiing, snowboarding and snow tubing in winter.",
            sources: [Attribution(name: "Roampass", license: "Original text", url: "")])
        let source = try #require(try DetailsDataTests.records()["wd:Q1374774"])
        #expect(source == expected)
        #expect(source.wikipediaURL == nil)
        let bundled = try #require(try DetailsCatalog(combinedDatabaseURL: RepoPaths.bundledDatabase).details(for: "wd:Q1374774"))
        #expect(bundled == expected)
    }

    /// 326 of the 327 new places have a details record; only wd:Q4735998 has none. (The older Parque nacional Volcan Mombacho
    /// wd:Q11697925 also has one: 22,512 + 326 + 1 = 22,839.)
    @Test func theNewPlacesHaveDetailsExceptOne() throws {
        let ids = NewUSSkiPlaces.ids(try FinalCatalog.catalog(.json).places)
        let recs = try DetailsDataTests.records()
        #expect(ids.filter { recs[$0] != nil }.count == 326)
        #expect(Set(ids.filter { recs[$0] == nil }) == ["wd:Q4735998"])
    }
}
