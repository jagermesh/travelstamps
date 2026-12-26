import Testing
import Foundation
import SQLite3
@testable import RoampassCore

// Stage 2 of support/sqlite-migration-plan.md (owner decision 2026-12-22): a Catalog built from the bundled SQLite
// database (schema 2, Scripts/catalog_db.py is the contract), including the contextual ratings in table `rps`.
//
// API these tests assume (names are the test writer's; the developer may adjust them here, in this header, and in the
// tests that name them, but not the behavior):
//
//     extension Catalog { init(databaseAt url: URL) throws }
//
//     enum CatalogDatabaseError: Error, Equatable {
//         case fileMissing                                  // no file at the URL
//         case notADatabase                                 // the file is not a SQLite database
//         case schemaMissing                                // no `meta` row with key 'schema'
//         case unsupportedSchema(String)                    // meta.schema is present but not "2"
//         case missingTable(String)                         // meta, places, place_country, place_interest, countries, aliases
//         case invalidValue(placeID: String, column: String) // a place row whose kind / biome is not a known value
//         case emptyCatalog                                 // the places table has no rows
//     }
//
// Value errors that the JSON path already throws keep the JSON path's type: CatalogError.duplicateID,
// .invalidCountryCode, .invalidLatitude, .invalidLongitude.
//
// Ratings: Place.rps (PlaceRatings?) is filled from table `rps` (scope 0 global, 1 country, 2 group, 3 country+group;
// unused keys ''). The `rps` and `details` tables are optional for the Catalog (a database without them loads, rps nil).
// Not testable here: a NaN score (the column is NOT NULL and SQLite stores NaN as NULL); +infinity stands in for it.

// MARK: - Fixture database (system sqlite3 C API, temp directory)

/// Copy of SCHEMA_SQL in Scripts/catalog_db.py, split into one statement per table / index.
private let schemaStatements: [(name: String, sql: String)] = [
    ("meta", "CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID"),
    ("places", """
    CREATE TABLE places(
      id TEXT PRIMARY KEY, ord INTEGER NOT NULL, name TEXT NOT NULL, name_fold TEXT NOT NULL,
      kind TEXT NOT NULL, subtype TEXT NOT NULL, biome TEXT NOT NULL,
      lat REAL NOT NULL, lon REAL NOT NULL, pop INTEGER, city_region TEXT, city TEXT, country TEXT,
      rps_featured INTEGER NOT NULL, ai_featured INTEGER, ai_rating REAL, ai_confidence REAL, ai_review INTEGER,
      retired INTEGER, umbrella INTEGER, country_only INTEGER, extra TEXT
    ) WITHOUT ROWID
    """),
    ("places_flags", "CREATE INDEX places_flags ON places(retired, umbrella)"),
    ("places_country", "CREATE INDEX places_country ON places(country)"),
    ("place_country", """
    CREATE TABLE place_country(
      place_id TEXT NOT NULL, country TEXT NOT NULL, ord INTEGER NOT NULL, PRIMARY KEY (country, place_id)
    ) WITHOUT ROWID
    """),
    ("place_interest", """
    CREATE TABLE place_interest(
      place_id TEXT NOT NULL, interest TEXT NOT NULL, ord INTEGER NOT NULL, PRIMARY KEY (interest, place_id)
    ) WITHOUT ROWID
    """),
    ("countries", """
    CREATE TABLE countries(
      code TEXT PRIMARY KEY, name TEXT NOT NULL, regional_label TEXT NOT NULL, has_national_parks INTEGER NOT NULL
    ) WITHOUT ROWID
    """),
    ("aliases", "CREATE TABLE aliases(dropped_id TEXT PRIMARY KEY, kept_id TEXT NOT NULL) WITHOUT ROWID"),
    ("rps", """
    CREATE TABLE rps(
      scope INTEGER NOT NULL, country TEXT NOT NULL, grp TEXT NOT NULL, place_id TEXT NOT NULL, score REAL NOT NULL,
      PRIMARY KEY (scope, country, grp, score DESC, place_id)
    ) WITHOUT ROWID
    """),
    ("details", "CREATE TABLE details(place_id TEXT PRIMARY KEY, json TEXT NOT NULL) WITHOUT ROWID"),
]

private struct Row {
    var id: String
    var ord = 0
    var name = "Place"
    var kind = "national"
    var subtype = "x"
    var biome = "forest"
    var lat = 10.0
    var lon = 20.0
    var pop: Int?
    var cityRegion: String?
    var city: String?
    /// Column `rps_featured` (NOT NULL; 1 = featured, the JSON default).
    var rpsFeatured = 1
    var aiFeatured: Int?
    var aiRating: Double?
    var aiConfidence: Double?
    var aiReview: Int?
    var retired: Int?
    var umbrella: Int?
    var countryOnly: Int?
    var extra: String?
    var codes = ["US"]
    var interests: [String] = []

    func withExtra(_ json: String) -> Row { var r = self; r.extra = json; return r }
}

private struct RPSRow {
    var scope: Int
    var country = ""
    var group = ""
    var place: String
    var score: Double
}

private struct Spec {
    var rows: [Row] = []
    var countries: [(code: String, name: String, label: String, nationalParks: Int)] = [
        // The database order of countries is the code order (WITHOUT ROWID, PK code).
        ("CH", "Switzerland", "Cantonal Parks", 1), ("US", "United States", "State Parks", 1),
    ]
    var aliases: [(String, String)] = []
    var rps: [RPSRow] = []
    /// meta.schema; nil = no row.
    var schema: String? = "2"
    /// Tables left out of the file (an index goes with its table).
    var omit: Set<String> = []
    /// places without PRIMARY KEY, so a duplicate id can be inserted.
    var placesWithoutPrimaryKey = false
}

private func sqlText(_ v: String?) -> String { v.map { "'" + $0.replacingOccurrences(of: "'", with: "''") + "'" } ?? "NULL" }
private func sqlNum<T: CustomStringConvertible>(_ v: T?) -> String { v.map { "\($0)" } ?? "NULL" }

private struct FixtureError: Error { let message: String }

private func exec(_ db: OpaquePointer?, _ sql: String) throws {
    var err: UnsafeMutablePointer<CChar>?
    guard sqlite3_exec(db, sql, nil, nil, &err) == SQLITE_OK else {
        let m = err.map { String(cString: $0) } ?? "unknown"
        sqlite3_free(err)
        throw FixtureError(message: "\(m): \(sql.prefix(80))")
    }
}

/// A database file in its own temp directory, removed by `remove()`.
private final class Fixture {
    let directory: URL
    let url: URL

    init(_ spec: Spec) throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("catdb-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent("roampass.sqlite")
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK else {
            throw FixtureError(message: "cannot create fixture")
        }
        defer { sqlite3_close(db) }
        try exec(db, "PRAGMA journal_mode=OFF")
        for (name, sql) in schemaStatements {
            let table = name.hasPrefix("places_") ? "places" : name
            if spec.omit.contains(table) { continue }
            try exec(db, name == "places" && spec.placesWithoutPrimaryKey
                     ? sql.replacingOccurrences(of: "id TEXT PRIMARY KEY", with: "id TEXT")
                         .replacingOccurrences(of: ") WITHOUT ROWID", with: ")") : sql)
        }
        if !spec.omit.contains("meta") {
            if let s = spec.schema { try exec(db, "INSERT INTO meta VALUES('schema', \(sqlText(s)))") }
            try exec(db, "INSERT INTO meta VALUES('places', '\(spec.rows.count)')")
        }
        for r in spec.rows {
            if !spec.omit.contains("places") {
                try exec(db, """
                INSERT INTO places VALUES(\(sqlText(r.id)), \(r.ord), \(sqlText(r.name)), \(sqlText(r.name.lowercased())),
                \(sqlText(r.kind)), \(sqlText(r.subtype)), \(sqlText(r.biome)), \(r.lat), \(r.lon), \(sqlNum(r.pop)),
                \(sqlText(r.cityRegion)), \(sqlText(r.city)), \(sqlText(r.codes.first)), \(r.rpsFeatured), \(sqlNum(r.aiFeatured)),
                \(sqlNum(r.aiRating)), \(sqlNum(r.aiConfidence)), \(sqlNum(r.aiReview)), \(sqlNum(r.retired)),
                \(sqlNum(r.umbrella)), \(sqlNum(r.countryOnly)), \(sqlText(r.extra)))
                """)
            }
            if !spec.omit.contains("place_country") {
                for (i, c) in r.codes.enumerated() {
                    try exec(db, "INSERT OR IGNORE INTO place_country VALUES(\(sqlText(r.id)), \(sqlText(c)), \(i))")
                }
            }
            if !spec.omit.contains("place_interest") {
                for (i, t) in r.interests.enumerated() {
                    try exec(db, "INSERT OR IGNORE INTO place_interest VALUES(\(sqlText(r.id)), \(sqlText(t)), \(i))")
                }
            }
        }
        if !spec.omit.contains("countries") {
            for c in spec.countries {
                try exec(db, "INSERT INTO countries VALUES(\(sqlText(c.code)), \(sqlText(c.name)), \(sqlText(c.label)), \(c.nationalParks))")
            }
        }
        if !spec.omit.contains("aliases") {
            for (d, k) in spec.aliases { try exec(db, "INSERT INTO aliases VALUES(\(sqlText(d)), \(sqlText(k)))") }
        }
        if !spec.omit.contains("rps") {
            for r in spec.rps {
                let score = r.score == .infinity ? "9e999" : r.score == -.infinity ? "-9e999" : "\(r.score)"
                try exec(db, "INSERT INTO rps VALUES(\(r.scope), \(sqlText(r.country)), \(sqlText(r.group)), \(sqlText(r.place)), \(score))")
            }
        }
    }

    func remove() {
        // Permissions may have been tightened by a test.
        try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: directory.path)
        try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: url.path)
        try? FileManager.default.removeItem(at: directory)
    }
}

// Code order, like the database returns them.
private let usCH = """
[{"countryCode":"CH","name":"Switzerland","regionalLabel":"Cantonal Parks","hasNationalParks":true},\
{"countryCode":"US","name":"United States","regionalLabel":"State Parks","hasNationalParks":true}]
"""

private let opinionsJSON = #"{"claude":[1,7.0,8.0,8.0,9.0],"gpt":[1,8.5,9.0,9.8,10.0]}"#

private func jsonCatalog(places: [String], aliases: String = "{}") throws -> Catalog {
    try Catalog.decode(from: Data("{\"places\":[\(places.joined(separator: ","))],\"countries\":\(usCH),\"aliases\":\(aliases)}".utf8))
}

private func ids(_ places: [Place]) -> [String] { places.map(\.id) }

// MARK: - Fixture-level behavior

struct CatalogDatabaseFixtureTests {
    @Test func databaseCatalogEqualsJSONCatalogForEveryColumnAndExtraKey() throws {
        var rich = Row(id: "wd:Q100", ord: 0, name: "Boston", kind: "landmark", subtype: "city", biome: "city",
                       lat: 42.3603, lon: -71.0578, pop: 218, cityRegion: "Massachusetts", city: "  Boston ",
                       rpsFeatured: 0, aiFeatured: 1, aiRating: 8.62, aiConfidence: 1.0, aiReview: 1,
                       retired: 1, umbrella: 1, countryOnly: 1, codes: ["US", "CH"], interests: ["cities", "capitals"])
        rich.extra = """
        {"ai":\(opinionsJSON),"films":["Game of Thrones"," "],"filmYears":[2011,0],\
        "regions":["Massachusetts","Vaud"],"regionCountries":{"Massachusetts":"us","Vaud":"ch"}}
        """
        let plain = Row(id: "tsp:plain", ord: 1, name: "Plain Park", lat: 1, lon: 2, codes: ["US"])
        let emptyLists = Row(id: "tsp:empty", ord: 2, name: "Empty Lists", codes: [])
            .withExtra(#"{"_empty_countryCodes":true,"_empty_interests":true}"#)
        let fixture = try Fixture(Spec(rows: [rich, plain, emptyLists], aliases: [("wd:old", "wd:Q100")]))
        defer { fixture.remove() }

        let fromJSON = try jsonCatalog(places: [
            """
            {"id":"wd:Q100","name":"Boston","countryCodes":["US","CH"],"kind":"landmark","subtype":"city","biome":"city",\
            "latitude":42.3603,"longitude":-71.0578,"pop":218,"region":"Massachusetts","city":"  Boston ","rps_featured":false,\
            "ai_featured":true,"ai_rating":8.62,"ai_confidence":1.0,"ai_review":true,"retired":true,"umbrella":true,\
            "countryOnly":true,"interests":["cities","capitals"],"regions":["Massachusetts","Vaud"],\
            "regionCountries":{"Massachusetts":"us","Vaud":"ch"},"films":["Game of Thrones"," "],"filmYears":[2011,0],\
            "ai":\(opinionsJSON)}
            """,
            #"{"id":"tsp:plain","name":"Plain Park","countryCodes":["US"],"kind":"national","subtype":"x","biome":"forest","latitude":1,"longitude":2}"#,
            #"{"id":"tsp:empty","name":"Empty Lists","countryCodes":[],"kind":"national","subtype":"x","biome":"forest","latitude":10,"longitude":20,"interests":[]}"#,
        ], aliases: #"{"wd:old":"wd:Q100"}"#)
        let fromDB = try Catalog(databaseAt: fixture.url)

        #expect(fromDB.places == fromJSON.places)
        #expect(fromDB.countries == fromJSON.countries)
        #expect(fromDB.aliases == fromJSON.aliases)
        // Not vacuous: the rich place really carries the optional data.
        let p = try #require(fromDB.place(id: "wd:Q100"))
        #expect(!p.opinions.isEmpty)
        #expect(p.interests == [.capitals, .cities])
        #expect(p.countryCodes == ["US", "CH"])
        #expect(p.regionCountries == ["Massachusetts": "US", "Vaud": "CH"])
        #expect(p.city == "Boston")
        #expect(!p.isFeatured && p.aiFeatured == true && p.needsReview && p.retired && p.umbrella && p.countryOnly)
        #expect(p.films == ["Game of Thrones"] && p.filmYears == [2011])
        #expect(p.region == "Massachusetts" && p.regions == ["Massachusetts", "Vaud"] && p.popularity == 218)
    }

    @Test func absentColumnsGetTheJSONDefaults() throws {
        let fixture = try Fixture(Spec(rows: [Row(id: "wd:1")]))
        defer { fixture.remove() }
        let p = try #require(try Catalog(databaseAt: fixture.url).place(id: "wd:1"))
        #expect(p.isFeatured)
        #expect(p.aiFeatured == nil && p.aiRating == nil && p.aiConfidence == nil)
        #expect(p.needsReview == false && p.retired == false && p.umbrella == false && p.countryOnly == false)
        #expect(p.popularity == 0 && p.region == nil && p.city == nil)
        #expect(p.regions.isEmpty && p.regionCountries.isEmpty && p.films.isEmpty && p.interests.isEmpty)
        #expect(p.opinions.isEmpty)
        #expect(p.rps == nil)
    }

    @Test func placesComeBackInOrdColumnOrderNotInsertionOrder() throws {
        // Ids sort opposite to ord and are inserted in yet another order, so only ORDER BY ord gives this result.
        let rows = [Row(id: "wd:m", ord: 1, name: "M"), Row(id: "wd:a", ord: 2, name: "A"), Row(id: "wd:z", ord: 0, name: "Z")]
        let fixture = try Fixture(Spec(rows: rows))
        defer { fixture.remove() }
        #expect(ids(try Catalog(databaseAt: fixture.url).places) == ["wd:z", "wd:m", "wd:a"])
    }

    @Test func countryCodesKeepTheirOrdNotAlphabeticalOrder() throws {
        let fixture = try Fixture(Spec(rows: [Row(id: "wd:1", codes: ["US", "CH"])]))
        defer { fixture.remove() }
        #expect(try Catalog(databaseAt: fixture.url).place(id: "wd:1")?.countryCodes == ["US", "CH"])
    }

    @Test func unknownInterestsAreDroppedLikeTheJSONPath() throws {
        let fixture = try Fixture(Spec(rows: [Row(id: "wd:1", interests: ["nonsense", "lighthouses", "castles"])]))
        defer { fixture.remove() }
        #expect(try Catalog(databaseAt: fixture.url).place(id: "wd:1")?.interests == [.lighthouses, .castles])
    }

    @Test func aliasesResolveThroughCanonicalID() throws {
        let rows = [Row(id: "wd:kept", name: "Kept")]
        let fixture = try Fixture(Spec(rows: rows, aliases: [("wd:dropped", "wd:kept"), ("wd:older", "wd:dropped")]))
        defer { fixture.remove() }
        let c = try Catalog(databaseAt: fixture.url)
        #expect(c.aliases == ["wd:dropped": "wd:kept", "wd:older": "wd:dropped"])
        #expect(c.canonicalID("wd:older") == "wd:kept")
        #expect(c.place(id: "wd:dropped")?.id == "wd:kept")
        #expect(c.canonicalID("wd:unknown") == "wd:unknown")
    }

    @Test func countriesKeepNameLabelAndNationalParksFlag() throws {
        var spec = Spec(rows: [Row(id: "wd:1")])
        spec.countries = [("AQ", "Nowhere", "Zones", 0), ("US", "United States", "State Parks", 1)]
        let fixture = try Fixture(spec)
        defer { fixture.remove() }
        let c = try Catalog(databaseAt: fixture.url)
        #expect(c.countries == [CountryProfile(countryCode: "AQ", name: "Nowhere", regionalLabel: "Zones", hasNationalParks: false),
                                CountryProfile(countryCode: "US", name: "United States", regionalLabel: "State Parks", hasNationalParks: true)])
    }

    @Test func nonAsciiAndQuotedNamesSurvive() throws {
        let fixture = try Fixture(Spec(rows: [Row(id: "wd:1", name: "Zürich O'Brien 東京 🏔"), Row(id: "wd:2", ord: 1, name: "Þingvellir")]))
        defer { fixture.remove() }
        let c = try Catalog(databaseAt: fixture.url)
        #expect(c.place(id: "wd:1")?.name == "Zürich O'Brien 東京 🏔")
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "zurich", enabled: Enabled.of()).map(\.id) == ["wd:1"])
    }

    @Test func databaseWithoutDetailsAndRpsTablesStillLoads() throws {
        var spec = Spec(rows: [Row(id: "wd:1")])
        spec.omit = ["details", "rps"]
        let fixture = try Fixture(spec)
        defer { fixture.remove() }
        let c = try Catalog(databaseAt: fixture.url)
        #expect(c.places.count == 1)
        #expect(c.places.first?.rps == nil)
    }

    @Test(arguments: [(90.0, 180.0), (-90.0, -180.0), (0.0, 0.0)])
    func boundaryCoordinatesAreAccepted(lat: Double, lon: Double) throws {
        let fixture = try Fixture(Spec(rows: [Row(id: "wd:1", lat: lat, lon: lon)]))
        defer { fixture.remove() }
        #expect(try Catalog(databaseAt: fixture.url).place(id: "wd:1") != nil)
    }

    @Test func umbrellaPlaceIsHiddenUntilVisitedLikeTheJSONPath() throws {
        var umbrella = Row(id: "wd:u", ord: 1, name: "Serial Site")
        umbrella.umbrella = 1
        let rows = [Row(id: "wd:1", name: "Normal"), umbrella]
        let fixture = try Fixture(Spec(rows: rows))
        defer { fixture.remove() }
        let c = try Catalog(databaseAt: fixture.url)
        #expect(c.hasUmbrellas)
        #expect(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())) == ["wd:1"])
        #expect(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: ["wd:u"])).sorted() == ["wd:1", "wd:u"])
    }
}

// MARK: - Ratings (table rps), fixture level

struct CatalogDatabaseRatingsFixtureTests {
    private func rated(_ rps: [RPSRow], places: [Row] = [Row(id: "wd:1"), Row(id: "wd:2", ord: 1, name: "Other")],
                       aliases: [(String, String)] = []) throws -> Catalog {
        var spec = Spec(rows: places, aliases: aliases)
        spec.rps = rps
        let fixture = try Fixture(spec)
        defer { fixture.remove() }
        return try Catalog(databaseAt: fixture.url)
    }

    @Test func allFourScopesFillTheMatchingPartOfPlaceRatings() throws {
        let c = try rated([
            RPSRow(scope: 0, place: "wd:1", score: 6.28),
            RPSRow(scope: 1, country: "US", place: "wd:1", score: 8.53),
            RPSRow(scope: 1, country: "CH", place: "wd:1", score: 7.5),
            RPSRow(scope: 2, group: "waterfalls", place: "wd:1", score: 7.3),
            RPSRow(scope: 2, group: "nationalParks", place: "wd:1", score: 5.5),
            RPSRow(scope: 3, country: "US", group: "waterfalls", place: "wd:1", score: 8.81),
            RPSRow(scope: 3, country: "US", group: "cities", place: "wd:1", score: 4.0),
            RPSRow(scope: 3, country: "CH", group: "waterfalls", place: "wd:1", score: 3.0),
        ])
        let r = try #require(c.place(id: "wd:1")?.rps)
        #expect(r == PlaceRatings(global: 6.28, country: ["US": 8.53, "CH": 7.5],
                                  interest: [.waterfalls: 7.3, .nationalParks: 5.5],
                                  countryInterest: ["US": [.waterfalls: 8.81, .cities: 4.0], "CH": [.waterfalls: 3.0]]))
        #expect(r.score(for: RatingContext()) == 6.28)
        #expect(r.score(for: RatingContext(country: "US")) == 8.53)
        #expect(r.score(for: RatingContext(group: .waterfalls)) == 7.3)
        #expect(r.score(for: RatingContext(country: "US", group: .waterfalls)) == 8.81)
        #expect(r.score(for: RatingContext(country: "CH", group: .cities)) == nil, "unknown stays nil, no fallback")
    }

    @Test func ratingsAreAttachedToTheirOwnPlaceOnly() throws {
        let c = try rated([RPSRow(scope: 0, place: "wd:2", score: 3.3)])
        #expect(c.place(id: "wd:1")?.rps == nil)
        #expect(c.place(id: "wd:2")?.rps == PlaceRatings(global: 3.3))
    }

    @Test func placeWithoutRowsHasNilRatingsNotEmptyRatings() throws {
        let c = try rated([RPSRow(scope: 0, place: "wd:1", score: 5)])
        #expect(c.place(id: "wd:2")?.rps == nil)
        #expect(try rated([]).places.allSatisfy { $0.rps == nil })
    }

    @Test func storedZeroIsAScoreNotUnknown() throws {
        let c = try rated([
            RPSRow(scope: 0, place: "wd:1", score: 0),
            RPSRow(scope: 1, country: "US", place: "wd:1", score: 0),
            RPSRow(scope: 2, group: "lakes", place: "wd:1", score: 0),
            RPSRow(scope: 3, country: "US", group: "lakes", place: "wd:1", score: 0),
        ])
        let r = try #require(c.place(id: "wd:1")?.rps)
        #expect(r.global == 0)
        #expect(r.country == ["US": 0])
        #expect(r.interest == [.lakes: 0])
        #expect(r.countryInterest == ["US": [.lakes: 0]])
    }

    @Test func boundaryScoresZeroAndTenAreKept() throws {
        let c = try rated([RPSRow(scope: 0, place: "wd:1", score: 10), RPSRow(scope: 1, country: "US", place: "wd:1", score: 0)])
        #expect(c.place(id: "wd:1")?.rps == PlaceRatings(global: 10, country: ["US": 0]))
    }

    @Test func rowWithUnknownGroupNameIsIgnoredAndTheCatalogStillLoads() throws {
        let c = try rated([
            RPSRow(scope: 2, group: "notAGroup", place: "wd:1", score: 5),
            RPSRow(scope: 3, country: "US", group: "notAGroup", place: "wd:1", score: 5),
            RPSRow(scope: 2, group: "lakes", place: "wd:1", score: 6),
        ])
        #expect(c.places.count == 2)
        #expect(c.place(id: "wd:1")?.rps == PlaceRatings(interest: [.lakes: 6]))
    }

    @Test func placeWhoseOnlyRowsAreIgnoredHasNilRatings() throws {
        let c = try rated([RPSRow(scope: 2, group: "notAGroup", place: "wd:1", score: 5), RPSRow(scope: 0, place: "wd:1", score: 11)])
        #expect(c.place(id: "wd:1")?.rps == nil)
    }

    @Test(arguments: [10.01, 11.0, -0.01, -1.0, 1e9, Double.infinity, -Double.infinity])
    func scoreOutsideZeroToTenIsIgnoredWithoutFailingTheCatalog(score: Double) throws {
        let c = try rated([
            RPSRow(scope: 0, place: "wd:1", score: score),
            RPSRow(scope: 1, country: "US", place: "wd:1", score: score),
            RPSRow(scope: 2, group: "lakes", place: "wd:1", score: score),
            RPSRow(scope: 3, country: "US", group: "lakes", place: "wd:1", score: score),
            RPSRow(scope: 1, country: "CH", place: "wd:1", score: 4),
        ])
        #expect(c.places.count == 2)
        #expect(c.place(id: "wd:1")?.rps == PlaceRatings(country: ["CH": 4]))
    }

    @Test func rowForAMissingPlaceIsIgnored() throws {
        let c = try rated([RPSRow(scope: 0, place: "wd:ghost", score: 9), RPSRow(scope: 0, place: "wd:1", score: 4)])
        #expect(c.places.count == 2)
        #expect(c.place(id: "wd:ghost") == nil)
        #expect(c.place(id: "wd:1")?.rps == PlaceRatings(global: 4))
        #expect(c.place(id: "wd:2")?.rps == nil)
    }

    @Test func unknownScopeValueIsIgnored() throws {
        let c = try rated([RPSRow(scope: 7, place: "wd:1", score: 5), RPSRow(scope: 0, place: "wd:1", score: 4)])
        #expect(c.place(id: "wd:1")?.rps == PlaceRatings(global: 4))
    }

    @Test func ratingsOrderPlacesLikeTheRatingOrderRule() throws {
        let c = try rated([RPSRow(scope: 0, place: "wd:1", score: 2), RPSRow(scope: 0, place: "wd:2", score: 8)])
        #expect(ids(RatingOrder.ordered(c.places, context: RatingContext())) == ["wd:2", "wd:1"])
    }
}

// MARK: - Errors

struct CatalogDatabaseErrorTests {
    private func load(_ spec: Spec) throws -> Catalog {
        let fixture = try Fixture(spec)
        defer { fixture.remove() }
        return try Catalog(databaseAt: fixture.url)
    }

    private var valid: Spec { Spec(rows: [Row(id: "wd:1")]) }

    private func tempDir() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("catdb-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    @Test func missingFileThrowsFileMissing() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("nope-\(UUID().uuidString).sqlite")
        #expect(throws: CatalogDatabaseError.fileMissing) { try Catalog(databaseAt: url) }
        #expect(!FileManager.default.fileExists(atPath: url.path), "loading must not create the file")
    }

    @Test func textFileThrowsNotADatabase() throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("garbage.sqlite")
        try Data(String(repeating: "this is not a sqlite database, not even close. ", count: 200).utf8).write(to: url)
        #expect(throws: CatalogDatabaseError.notADatabase) { try Catalog(databaseAt: url) }
    }

    @Test func catalogJSONFileThrowsNotADatabase() throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("catalog.json")
        try Data(#"{"places":[],"countries":[]}"#.utf8).write(to: url)
        #expect(throws: CatalogDatabaseError.notADatabase) { try Catalog(databaseAt: url) }
    }

    @Test func zeroByteFileFailsWithATypedDatabaseError() throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("empty.sqlite")
        try Data().write(to: url)
        #expect(throws: CatalogDatabaseError.self) { try Catalog(databaseAt: url) }
    }

    @Test func missingSchemaRowThrowsSchemaMissing() {
        var spec = valid
        spec.schema = nil
        #expect(throws: CatalogDatabaseError.schemaMissing) { try load(spec) }
    }

    @Test(arguments: ["1", "3", "", "two", "2.0", " 2"])
    func schemaOtherThanTwoThrowsUnsupportedSchema(version: String) {
        var spec = valid
        spec.schema = version
        #expect(throws: CatalogDatabaseError.unsupportedSchema(version)) { try load(spec) }
    }

    @Test(arguments: ["meta", "places", "place_country", "place_interest", "countries", "aliases"])
    func missingRequiredTableThrowsMissingTable(table: String) {
        var spec = valid
        spec.omit = [table]
        #expect(throws: CatalogDatabaseError.missingTable(table)) { try load(spec) }
    }

    @Test func emptyPlacesTableThrowsEmptyCatalog() {
        #expect(throws: CatalogDatabaseError.emptyCatalog) { try load(Spec(rows: [])) }
    }

    @Test func unknownKindThrowsInvalidValue() {
        var row = Row(id: "wd:1")
        row.kind = "bogus"
        #expect(throws: CatalogDatabaseError.invalidValue(placeID: "wd:1", column: "kind")) { try load(Spec(rows: [row])) }
    }

    @Test func kindIsCaseSensitiveLikeTheJSONPath() {
        var row = Row(id: "wd:1")
        row.kind = "National"
        #expect(throws: CatalogDatabaseError.invalidValue(placeID: "wd:1", column: "kind")) { try load(Spec(rows: [row])) }
    }

    @Test func unknownBiomeThrowsInvalidValue() {
        var row = Row(id: "wd:1")
        row.biome = "bogus"
        #expect(throws: CatalogDatabaseError.invalidValue(placeID: "wd:1", column: "biome")) { try load(Spec(rows: [row])) }
    }

    @Test func badRowAmongGoodOnesFailsTheWholeLoadInsteadOfShrinkingTheCatalog() {
        var bad = Row(id: "wd:2", ord: 1)
        bad.kind = "bogus"
        #expect(throws: CatalogDatabaseError.invalidValue(placeID: "wd:2", column: "kind")) {
            try load(Spec(rows: [Row(id: "wd:1"), bad, Row(id: "wd:3", ord: 2)]))
        }
    }

    @Test func duplicatePlaceIDThrowsDuplicateID() {
        var spec = Spec(rows: [Row(id: "wd:1", ord: 0, name: "A"), Row(id: "wd:1", ord: 1, name: "B")])
        spec.placesWithoutPrimaryKey = true
        #expect(throws: CatalogError.duplicateID("wd:1")) { try load(spec) }
    }

    @Test(arguments: [91.0, -91.0, 90.0001])
    func latitudeOutOfRangeThrows(lat: Double) {
        #expect(throws: CatalogError.invalidLatitude("wd:1")) { try load(Spec(rows: [Row(id: "wd:1", lat: lat)])) }
    }

    @Test(arguments: [180.0001, -180.0001, 181.0, -181.0, 200.0])
    func longitudeOutOfRangeThrows(lon: Double) {
        #expect(throws: CatalogError.invalidLongitude("wd:1")) { try load(Spec(rows: [Row(id: "wd:1", lon: lon)])) }
    }

    @Test(arguments: ["usa", "us", "", "U", "U1", "ÜS", "USA1"])
    func invalidPlaceCountryCodeThrows(code: String) {
        #expect(throws: CatalogError.invalidCountryCode(code)) { try load(Spec(rows: [Row(id: "wd:1", codes: [code])])) }
    }

    @Test func invalidCodeInsideMultiCountryPlaceThrows() {
        #expect(throws: CatalogError.invalidCountryCode("usa")) { try load(Spec(rows: [Row(id: "wd:1", codes: ["US", "usa"])])) }
    }

    @Test(arguments: ["usa", "us", "", "U1"])
    func invalidCountryProfileCodeThrows(code: String) {
        var spec = valid
        spec.countries = [(code, "X", "Y", 1)]
        #expect(throws: CatalogError.invalidCountryCode(code)) { try load(spec) }
    }
}

// MARK: - Read-only, immutable

struct CatalogDatabaseReadOnlyTests {
    private func snapshot(_ dir: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
    }

    @Test func loadingLeavesBytesModificationDateAndDirectoryUntouched() throws {
        var spec = Spec(rows: [Row(id: "wd:1"), Row(id: "wd:2", ord: 1, name: "Two")])
        spec.aliases = [("wd:old", "wd:1")]
        spec.rps = [RPSRow(scope: 0, place: "wd:1", score: 5)]
        let fixture = try Fixture(spec)
        defer { fixture.remove() }
        let bytesBefore = try Data(contentsOf: fixture.url)
        let dateBefore = try #require(try FileManager.default.attributesOfItem(atPath: fixture.url.path)[.modificationDate] as? Date)
        let listingBefore = try snapshot(fixture.directory)

        let c = try Catalog(databaseAt: fixture.url)
        _ = c.places(in: .global, homeCountry: "US", kind: nil, query: "two", enabled: Enabled.of())
        #expect(c.places.count == 2)

        #expect(try Data(contentsOf: fixture.url) == bytesBefore)
        let dateAfter = try #require(try FileManager.default.attributesOfItem(atPath: fixture.url.path)[.modificationDate] as? Date)
        #expect(dateAfter == dateBefore)
        let listingAfter = try snapshot(fixture.directory)
        #expect(listingAfter == listingBefore, "unexpected files next to the database: \(listingAfter)")
        #expect(!listingAfter.contains { $0.hasSuffix("-wal") || $0.hasSuffix("-journal") || $0.hasSuffix("-shm") })
    }

    @Test func failedLoadAlsoLeavesTheFileUntouched() throws {
        var spec = Spec(rows: [Row(id: "wd:1")])
        spec.schema = "9"
        let fixture = try Fixture(spec)
        defer { fixture.remove() }
        let bytesBefore = try Data(contentsOf: fixture.url)
        #expect(throws: CatalogDatabaseError.unsupportedSchema("9")) { try Catalog(databaseAt: fixture.url) }
        #expect(try Data(contentsOf: fixture.url) == bytesBefore)
        #expect(try snapshot(fixture.directory) == ["roampass.sqlite"])
    }

    @Test func loadsFromAWriteProtectedFileInAWriteProtectedDirectory() throws {
        let fixture = try Fixture(Spec(rows: [Row(id: "wd:1")]))
        defer { fixture.remove() }
        try FileManager.default.setAttributes([.posixPermissions: 0o444], ofItemAtPath: fixture.url.path)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: fixture.directory.path)
        #expect(try Catalog(databaseAt: fixture.url).places.count == 1)
        #expect(try snapshot(fixture.directory) == ["roampass.sqlite"])
    }
}

// MARK: - Real data

private let packageRoot: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

/// The real database built by `python3 Scripts/catalog_db.py build` (it moves into Resources in a later stage).
struct CatalogDatabaseRealDataTests {
    static let databaseURL = packageRoot.appendingPathComponent("Scripts/build/roampass.sqlite")

    private struct Missing: Error {}

    /// Both catalogs, loaded once for all tests of this suite.
    private static let loaded: Result<(json: Catalog, db: Catalog), any Error> = Result {
        let json = try CatalogDataTests.load()
        // Both sides in the AI-flag view: `rps_featured` is computed from ratings when the app database is built, the JSON has no such key.
        return (json, try Catalog(databaseAt: databaseURL).aiFeaturedView)
    }

    private static func both() throws -> (json: Catalog, db: Catalog) {
        guard FileManager.default.fileExists(atPath: databaseURL.path) else {
            Issue.record("\(databaseURL.path) is missing: run `python3 Scripts/catalog_db.py build` first")
            throw Missing()
        }
        return try loaded.get()
    }

    @Test func databaseFileExists() {
        #expect(FileManager.default.fileExists(atPath: Self.databaseURL.path),
                "run `python3 Scripts/catalog_db.py build` to create \(Self.databaseURL.path)")
    }

    @Test func countsMatchTheKnownCatalog() throws {
        let (json, db) = try Self.both()
        #expect(db.places.count == 22_961 && json.places.count == 22_961)
        #expect(db.countries.count == 216 && json.countries.count == 216)
        #expect(db.aliases.count == 59 && json.aliases.count == 59)
    }

    @Test func placesAreTheSameIDsInTheSameOrder() throws {
        let (json, db) = try Self.both()
        #expect(db.places.map(\.id) == json.places.map(\.id))
    }

    @Test func everyPlaceEqualsTheJSONPlace() throws {
        // Place is a synthesized Hashable over every stored property (opinions and rps included), so == covers every field.
        // roampass.sqlite as built by catalog_db.py has no rps rows, so rps is nil on both sides here.
        let (json, db) = try Self.both()
        let mismatched = zip(json.places, db.places).filter { $0 != $1 }.map { $0.0.id }
        #expect(mismatched.isEmpty, "\(mismatched.count) differing places, first: \(mismatched.prefix(5))")
    }

    @Test func theComparisonIsNotVacuousOnTheRareFields() throws {
        let (json, db) = try Self.both()
        func summary(_ c: Catalog) -> [Int] {
            [c.places.filter { !$0.opinions.isEmpty }.count, c.places.filter { !$0.regions.isEmpty }.count,
             c.places.filter { !$0.regionCountries.isEmpty }.count, c.places.filter { !$0.films.isEmpty }.count,
             c.places.filter { $0.filmYears.contains { $0 > 0 } }.count, c.places.filter { $0.aiFeatured != nil }.count,
             c.places.filter(\.retired).count, c.places.filter(\.umbrella).count,
             c.places.filter(\.countryOnly).count, c.places.filter { $0.city != nil }.count, c.places.filter { $0.region != nil }.count,
             c.places.filter { $0.interests.count > 1 }.count, c.places.filter { $0.countryCodes.count > 1 }.count,
             c.places.filter { $0.popularity > 0 }.count, c.places.filter { $0.aiRating != nil }.count,
             c.places.filter { $0.aiConfidence != nil }.count, c.places.filter(\.needsReview).count]
        }
        let expected = summary(json)
        #expect(summary(db) == expected)
        // Checked against the real catalog: every one of these fields is populated (counts 8 ... 22,634), none is dropped.
        #expect(expected.allSatisfy { $0 > 0 }, "a summary field has no places in the real catalog: \(expected)")
    }

    @Test func countriesAreTheSameInTheSameOrder() throws {
        let (json, db) = try Self.both()
        #expect(db.countries == json.countries)
    }

    @Test func aliasesAreTheSameAndCanonicalIDAgreesForEveryAlias() throws {
        let (json, db) = try Self.both()
        #expect(db.aliases == json.aliases)
        for (dropped, _) in json.aliases {
            #expect(db.canonicalID(dropped) == json.canonicalID(dropped), "alias \(dropped)")
            #expect(db.place(id: dropped)?.id == json.place(id: dropped)?.id, "alias \(dropped)")
        }
        #expect(db.canonicalID("wd:not-there") == "wd:not-there")
    }

    @Test func listsByScopeKindAndCountryAreTheSame() throws {
        let (json, db) = try Self.both()
        #expect(ids(db.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())) == ids(json.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())))
        for kind in PlaceKind.allCases {
            #expect(ids(db.places(in: .global, homeCountry: "US", kind: kind, query: "", enabled: Enabled.of())) == ids(json.places(in: .global, homeCountry: "US", kind: kind, query: "", enabled: Enabled.of())), "global \(kind)")
        }
        for home in ["US", "GB", "DE", "FR", "RU", "CH", "JP", "UA"] {
            for kind in [nil, PlaceKind.national, .landmark] {
                let a = ids(db.places(in: .home, homeCountry: home, kind: kind, query: "", enabled: Enabled.of()))
                let b = ids(json.places(in: .home, homeCountry: home, kind: kind, query: "", enabled: Enabled.of()))
                #expect(a == b, "home \(home) \(String(describing: kind))")
            }
            #expect(db.groups(in: .home, homeCountry: home) == json.groups(in: .home, homeCountry: home), "groups \(home)")
        }
        #expect(ids(db.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), includingCountryOnly: true))
                == ids(json.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), includingCountryOnly: true)))
        #expect(ids(db.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of([.lighthouses, .castles])))
                == ids(json.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of([.lighthouses, .castles]))))
    }

    @Test func popularIsTheSame() throws {
        let (json, db) = try Self.both()
        for (scope, home) in [(Scope.global, "US"), (.home, "US"), (.home, "FR"), (.home, "JP")] {
            let a = ids(db.popular(in: scope, homeCountry: home, kind: nil, limit: 50, excluding: [], enabled: Enabled.of()))
            let b = ids(json.popular(in: scope, homeCountry: home, kind: nil, limit: 50, excluding: [], enabled: Enabled.of()))
            #expect(!b.isEmpty)
            #expect(a == b, "popular \(scope) \(home)")
        }
    }

    @Test(arguments: ["yosemite", "park", "zurich", "tower", "Å", "san", "grand canyon", "東京", "zzzz-nothing"])
    func searchResultsAreTheSame(query: String) throws {
        let (json, db) = try Self.both()
        #expect(ids(db.places(in: .global, homeCountry: "US", kind: nil, query: query, enabled: Enabled.of()))
                == ids(json.places(in: .global, homeCountry: "US", kind: nil, query: query, enabled: Enabled.of())))
        #expect(ids(db.places(in: .home, homeCountry: "US", kind: nil, query: query, enabled: Enabled.of()))
                == ids(json.places(in: .home, homeCountry: "US", kind: nil, query: query, enabled: Enabled.of())))
    }

    @Test func totalsAndUmbrellasAreTheSame() throws {
        let (json, db) = try Self.both()
        #expect(db.interestTotals() == json.interestTotals())
        #expect(db.countryTotal(home: "US") == json.countryTotal(home: "US"))
        #expect(db.hasUmbrellas == json.hasUmbrellas)
        let umbrellaIDs = Set(json.places.filter { $0.umbrella && !$0.retired }.prefix(3).map(\.id))
        #expect(ids(db.visibleUmbrellas(visitedIDs: umbrellaIDs)) == ids(json.visibleUmbrellas(visitedIDs: umbrellaIDs)))
        #expect(ids(db.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: umbrellaIDs))
                == ids(json.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: umbrellaIDs)))
    }

    @Test func realDatabaseIsNotModifiedByLoading() throws {
        guard FileManager.default.fileExists(atPath: Self.databaseURL.path) else {
            Issue.record("\(Self.databaseURL.path) is missing: run `python3 Scripts/catalog_db.py build` first")
            return
        }
        let dir = Self.databaseURL.deletingLastPathComponent()
        let attrs = try FileManager.default.attributesOfItem(atPath: Self.databaseURL.path)
        let size = try #require(attrs[.size] as? Int)
        let date = try #require(attrs[.modificationDate] as? Date)
        let listing = try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
        _ = try Catalog(databaseAt: Self.databaseURL)
        let after = try FileManager.default.attributesOfItem(atPath: Self.databaseURL.path)
        #expect(after[.size] as? Int == size)
        #expect(after[.modificationDate] as? Date == date)
        let listingAfter = try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
        #expect(listingAfter == listing)
    }
}

// MARK: - Real ratings

/// The preview ratings (support/rps-v2/full-20261222/deliver/normalized-preview.json, data, null = unknown) against the
/// database copy that carries the `rps` rows (Scripts/build/roampass-rps.sqlite, made by Scripts/rps_import.py).
struct CatalogDatabaseRealRatingsTests {
    static let databaseURL = packageRoot.appendingPathComponent("Scripts/build/roampass-rps.sqlite")
    static let jsonURL = packageRoot.appendingPathComponent("support/rps-v2/full-20261222/deliver/normalized-preview.json")

    private struct Missing: Error {}

    private struct Entry: Decodable {
        let rps: Double?
        let rps_country: [String: Double?]?
        let rps_interest: [String: Double?]?
        let rps_country_interest: [String: [String: Double?]?]?
        var asPreviewEntry: PreviewRPS.Entry {
            PreviewRPS.Entry(rps: rps, rps_country: rps_country, rps_interest: rps_interest, rps_country_interest: rps_country_interest)
        }
    }

    private static let loaded: Result<Catalog, any Error> = Result { try Catalog(databaseAt: databaseURL) }

    /// Nulls dropped; nil when nothing is left. Group names that are not a Category are dropped as well.
    private static func expected(_ e: Entry) -> PlaceRatings? {
        var r = PlaceRatings()
        r.global = e.rps
        for (c, v) in e.rps_country ?? [:] { if let v { r.country[c] = v } }
        for (g, v) in e.rps_interest ?? [:] { if let v, let g = Category(rawValue: g) { r.interest[g] = v } }
        for (c, m) in e.rps_country_interest ?? [:] {
            for (g, v) in m ?? [:] {
                if let v, let g = Category(rawValue: g) { r.countryInterest[c, default: [:]][g] = v }
            }
        }
        return r == PlaceRatings() ? nil : r
    }

    @Test func everyActivePlaceHasTheRatingsOfThePreviewJSON() throws {
        guard FileManager.default.fileExists(atPath: Self.databaseURL.path) else {
            Issue.record("run python3 Scripts/rps_import.py import --db Scripts/build/roampass.sqlite (\(Self.databaseURL.path) is missing)")
            throw Missing()
        }
        let entries = try JSONDecoder().decode([String: Entry].self, from: Data(contentsOf: Self.jsonURL))
        let catalog = try Self.loaded.get()
        #expect(entries.count == 22_611)
        var withRatings = 0, missingPlace: [String] = [], wrong: [String] = []
        for (id, entry) in entries {
            guard let place = catalog.place(id: id) else { missingPlace.append(id); continue }
            let want = Self.expected(entry)
            if want != nil { withRatings += 1 }
            // Catalog packages of 2026-12-23: the rows whose country or group is no longer valid for the card (new classification,
            // derived by PreviewRPS.isValid) and every row of a retired place are gone; nothing else differs from the preview.
            let validRows = PreviewRPS.expected(entry.asPreviewEntry, for: place)
            if PreviewRPS.rows(place.rps) != validRows { wrong.append(id) }
        }
        #expect(missingPlace.isEmpty, "ids not in the catalog: \(missingPlace.prefix(5))")
        #expect(wrong.isEmpty, "\(wrong.count) places with other ratings than the JSON, first: \(wrong.sorted().prefix(5))")
        #expect(withRatings > 10_000, "the preview should rate most places, got \(withRatings)")
    }

    @Test func placesNotInThePreviewJSONHaveNoRatings() throws {
        guard FileManager.default.fileExists(atPath: Self.databaseURL.path) else {
            Issue.record("run python3 Scripts/rps_import.py import --db Scripts/build/roampass.sqlite (\(Self.databaseURL.path) is missing)")
            throw Missing()
        }
        let entries = try JSONDecoder().decode([String: Entry].self, from: Data(contentsOf: Self.jsonURL))
        let catalog = try Self.loaded.get()
        let covered = Set(entries.keys.map(catalog.canonicalID))
        let stray = catalog.places.filter { !covered.contains($0.id) && $0.rps != nil }.map(\.id)
        #expect(stray.isEmpty, "places with ratings the JSON does not have: \(stray.prefix(5))")
    }

    @Test func theMalezunyaneExampleFromTheOwnerNoteHasFourContexts() throws {
        guard FileManager.default.fileExists(atPath: Self.databaseURL.path) else {
            Issue.record("run python3 Scripts/rps_import.py import --db Scripts/build/roampass.sqlite (\(Self.databaseURL.path) is missing)")
            throw Missing()
        }
        let catalog = try Self.loaded.get()
        let p = try #require(catalog.places.first { $0.name.hasPrefix("Maletsunyane") })
        let r = try #require(p.rps)
        #expect(r.global != nil && r.country["LS"] != nil && r.interest[.waterfalls] != nil && r.countryInterest["LS"]?[.waterfalls] != nil)
    }
}
