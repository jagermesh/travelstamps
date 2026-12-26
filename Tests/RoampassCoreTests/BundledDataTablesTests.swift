import Testing
import Foundation
import SQLite3
import CryptoKit
@testable import RoampassCore

// Stage 8 of support/sqlite-migration-plan.md (owner decision 2026-12-22): geo (boundaries), outlines and stories move from
// Scripts/data/geo.json / outlines.json / stories.json INTO the one bundled database Roampass/Resources/roampass.sqlite (schema 2).
// BadgeArt / RankArt styles.json stay files. The JSON readers stay (tests and tools use them); the database readers must give
// IDENTICAL results for the whole bundled data.
//
// API these tests assume (names are the test writer's; the developer may adjust them here and in the tests that name them,
// not the behavior):
//
//     extension GeoBoundaries   { init(databaseAt url: URL) throws }   // Roampass/Core/Geo.swift
//     extension StoryIndex      { init(databaseAt url: URL) throws }   // Roampass/Core/StoryIndex.swift
//     extension OutlineGeometry { init(databaseAt url: URL) throws }   // the app's "OutlineArt" data model
//
// OutlineShape and OutlineGeometry (the Codable data, today in Roampass/UI/OutlineArt.swift, which the SwiftPM target does not
// compile) must MOVE into Roampass/Core (the views stay in UI) so that the reader is testable. Their stored properties
// (version, quant, countries, continents, subdivisions) and JSON decoding stay as they are.
//
// All three throw CatalogDatabaseError (existing type, same cases and meaning as Catalog(databaseAt:)):
//   .fileMissing, .notADatabase, .schemaMissing (no meta row 'schema'), .unsupportedSchema(String) (meta.schema != "2"),
//   .missingTable(String) (the reader's own table, or meta), .invalidValue(placeID: String, column: String) for a malformed row
//   (placeID = the row's key as written below; column = the column name). Opening is read-only and immutable, like the catalog.
//   A reader needs only `meta` and ITS OWN table (not places, details, the other two data tables).
//
// Tables (names and columns are the contract; all WITHOUT ROWID, like schema 2):
//
//   geo(place_id TEXT PRIMARY KEY, geometry TEXT NOT NULL)
//       geometry = the GeoJSON geometry object of the feature as JSON text ({"type":"Polygon"|"MultiPolygon","coordinates":...}).
//       One row per feature of geo.json (572 today). Feature "properties" are not stored (nothing reads them).
//       invalidValue(placeID: id, column: "geometry"): not JSON, type not Polygon/MultiPolygon, a ring of fewer than 3 points,
//       a non-numeric / non-finite coordinate, no polygon at all.
//
//   stories(place_id TEXT NOT NULL, ord INTEGER NOT NULL, title TEXT NOT NULL, author TEXT, url TEXT NOT NULL, lang TEXT,
//           PRIMARY KEY (place_id, ord))
//       One row per entry of stories.json (73 today), ord = 0-based position in the place's array; author / lang NULL when the
//       entry has none. The reader applies the JSON reader's rules (trim, max 5 per place, duplicate URLs dropped, ord order),
//       so they hold for the table too. invalidValue(placeID: id, column: "title" | "url"): empty / whitespace title; a url that
//       is not https, has no real host, or is not a URL.
//
//   outlines(kind TEXT NOT NULL, country TEXT NOT NULL, name TEXT NOT NULL, ar REAL NOT NULL, p TEXT NOT NULL,
//            tiny INTEGER, c TEXT, PRIMARY KEY (kind, country, name))
//       kind 'country':     country = ISO 2 code (as in the file, upper case), name = ''
//       kind 'continent':   country = '',   name = the continent key ("europe", "northAmerica", ...)
//       kind 'subdivision': country = ISO 2 code, name = the region name
//       ar = OutlineShape.ar; p = JSON text of OutlineShape.p; tiny NULL (key absent) / 0 / 1 = OutlineShape.tiny nil / false / true;
//       c = JSON text of the centre [lon, lat] or NULL. 270 rows today (193 + 6 + 71).
//       meta rows 'outlines_version' ("1") and 'outlines_quant' ("1000") hold OutlineGeometry.version / .quant.
//       invalidValue(placeID: key, column: "kind" | "p" | "c") where key contains the country code / name of the row;
//       invalidValue(placeID: "meta", column: "outlines_quant" | "outlines_version") when that meta row is missing or not an integer.
//
// Behavior that must match the JSON readers: an empty table is an empty reader (GeoBoundaries count 0, StoryIndex.empty,
// OutlineGeometry with empty dictionaries); an unknown key gives nil / []; nothing ever crashes.
//
// Real-data tests need the three tables in Roampass/Resources/roampass.sqlite: RED until Scripts/build_app_db.py (catalog_db.py)
// writes them from the three JSON files.

// MARK: - Locations

private let bundledDB = RepoPaths.bundledDatabase

/// A JSON build source (geo.json, outlines.json, stories.json): they live in Scripts/data/, not in the app bundle.
private func bundledData(_ name: String) throws -> Data { try Data(contentsOf: RepoPaths.scriptsData(name)) }

// MARK: - SQLite helpers (system C API, independent of the readers)

private struct FixtureError: Error { let message: String }

private func exec(_ db: OpaquePointer?, _ sql: String) throws {
    var err: UnsafeMutablePointer<CChar>?
    guard sqlite3_exec(db, sql, nil, nil, &err) == SQLITE_OK else {
        let m = err.map { String(cString: $0) } ?? "unknown"
        sqlite3_free(err)
        throw FixtureError(message: "\(m): \(sql.prefix(100))")
    }
}

private func q(_ v: String?) -> String { v.map { "'" + $0.replacingOccurrences(of: "'", with: "''") + "'" } ?? "NULL" }

private enum Cell: Equatable {
    case null, int(Int64), real(Double), text(String)
    var string: String? { if case .text(let s) = self { return s }; return nil }
}

/// Raw rows of a read-only, immutable connection.
private func rows(_ url: URL, _ sql: String) throws -> [[Cell]] {
    var db: OpaquePointer?
    guard sqlite3_open_v2("file:\(url.path)?immutable=1", &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI, nil) == SQLITE_OK else {
        throw FixtureError(message: "cannot open \(url.path)")
    }
    defer { sqlite3_close(db) }
    var stmt: OpaquePointer?
    guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
        throw FixtureError(message: "\(String(cString: sqlite3_errmsg(db))): \(sql)")
    }
    defer { sqlite3_finalize(stmt) }
    var out: [[Cell]] = []
    while sqlite3_step(stmt) == SQLITE_ROW {
        out.append((0..<sqlite3_column_count(stmt)).map { i in
            switch sqlite3_column_type(stmt, i) {
            case SQLITE_INTEGER: return .int(sqlite3_column_int64(stmt, i))
            case SQLITE_FLOAT: return .real(sqlite3_column_double(stmt, i))
            case SQLITE_TEXT: return .text(String(cString: sqlite3_column_text(stmt, i)))
            default: return .null
            }
        })
    }
    return out
}

private func json(_ text: String) -> Any? { try? JSONSerialization.jsonObject(with: Data(text.utf8), options: [.fragmentsAllowed]) }
private func same(_ a: Any?, _ b: Any?) -> Bool { (a as? NSObject).map { $0.isEqual(b) } ?? false }

// MARK: - Fixture databases

private enum Table: String, CaseIterable {
    case geo, stories, outlines

    var ddl: String {
        switch self {
        case .geo: "CREATE TABLE geo(place_id TEXT PRIMARY KEY, geometry TEXT NOT NULL) WITHOUT ROWID"
        case .stories: """
            CREATE TABLE stories(place_id TEXT NOT NULL, ord INTEGER NOT NULL, title TEXT NOT NULL, author TEXT, url TEXT NOT NULL,
            lang TEXT, PRIMARY KEY (place_id, ord)) WITHOUT ROWID
            """
        case .outlines: """
            CREATE TABLE outlines(kind TEXT NOT NULL, country TEXT NOT NULL, name TEXT NOT NULL, ar REAL NOT NULL, p TEXT NOT NULL,
            tiny INTEGER, c TEXT, PRIMARY KEY (kind, country, name)) WITHOUT ROWID
            """
        }
    }

    /// One valid row.
    var sample: String {
        switch self {
        case .geo: "INSERT INTO geo VALUES('wd:1', '{\"type\":\"Polygon\",\"coordinates\":[[[0,0],[4,0],[4,4],[0,0]]]}')"
        case .stories: "INSERT INTO stories VALUES('wd:1', 0, 'A title', 'An author', 'https://example.com/a', 'en')"
        case .outlines: "INSERT INTO outlines VALUES('country', 'US', '', 1.5, '[[[0,0,1000,0,500,1000]]]', NULL, NULL)"
        }
    }

    /// meta rows the table's reader needs besides `schema`.
    var meta: [(String, String)] { self == .outlines ? [("outlines_version", "1"), ("outlines_quant", "1000")] : [] }

    /// How many keys the reader loaded: places with a boundary / places with stories / countries + continents + regions.
    func load(_ url: URL) throws -> Int {
        switch self {
        case .geo: return try GeoBoundaries(databaseAt: url).count
        case .stories: return try StoryIndex(databaseAt: url).placeCount
        case .outlines:
            let o = try OutlineGeometry(databaseAt: url)
            return o.countries.count + o.continents.count + o.subdivisions.values.reduce(0) { $0 + $1.count }
        }
    }
}

private final class Fixture {
    let directory: URL
    let url: URL

    /// `tables` are created (empty) and `inserts` run afterwards. `schema` nil = no schema row; `omitMeta` = no meta table at all.
    init(tables: [Table] = [], inserts: [String] = [], schema: String? = "2", extraMeta: [(String, String)]? = nil,
         omitMeta: Bool = false, wal: Bool = false) throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("appdata-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent("roampass.sqlite")
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK else {
            throw FixtureError(message: "cannot create fixture")
        }
        defer { sqlite3_close(db) }
        try exec(db, wal ? "PRAGMA journal_mode=WAL" : "PRAGMA journal_mode=OFF")
        if !omitMeta {
            try exec(db, "CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID")
            if let schema { try exec(db, "INSERT INTO meta VALUES('schema', \(q(schema)))") }
            for (k, v) in extraMeta ?? tables.flatMap(\.meta) { try exec(db, "INSERT INTO meta VALUES(\(q(k)), \(q(v)))") }
        }
        for t in tables { try exec(db, t.ddl) }
        for s in inserts { try exec(db, s) }
        if wal {
            // Some system SQLite builds leave -wal / -shm behind after close: checkpoint, close, then delete them. The header keeps WAL mode.
            try exec(db, "PRAGMA wal_checkpoint(TRUNCATE)")
            sqlite3_close(db)
            db = nil
            for suffix in ["-wal", "-shm"] { try? FileManager.default.removeItem(atPath: url.path + suffix) }
        }
    }

    func remove() {
        try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: directory.path)
        try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: url.path)
        try? FileManager.default.removeItem(at: directory)
    }
}

/// Runs `body` and returns the key and column of the `invalidValue` error it threw; nil when it threw nothing,
/// ("other: ...", "") for any other error.
private func invalid(_ body: () throws -> Void) -> (key: String, column: String)? {
    do { try body(); return nil } catch CatalogDatabaseError.invalidValue(let k, let c) { return (k, c) } catch { return ("other: \(error)", "") }
}

// MARK: - Deep comparison helpers

private func sameBoundary(_ a: PlaceBoundary?, _ b: PlaceBoundary?) -> Bool {
    guard let a, let b else { return a == nil && b == nil }
    func ring(_ x: PlaceBoundary.Ring, _ y: PlaceBoundary.Ring) -> Bool {
        x.points.count == y.points.count && zip(x.points, y.points).allSatisfy { $0.x == $1.x && $0.y == $1.y }
            && x.minX == y.minX && x.maxX == y.maxX && x.minY == y.minY && x.maxY == y.maxY
    }
    guard a.polygons.count == b.polygons.count,
          (a.minLat, a.maxLat, a.minLon, a.maxLon) == (b.minLat, b.maxLat, b.minLon, b.maxLon) else { return false }
    return zip(a.polygons, b.polygons).allSatisfy { p, r in
        ring(p.outer, r.outer) && p.holes.count == r.holes.count && zip(p.holes, r.holes).allSatisfy { ring($0, $1) }
    }
}

private func collection(_ features: [(id: String, geometry: String)]) -> Data {
    let body = features.map { #"{"type":"Feature","id":\#(q($0.id).replacingOccurrences(of: "'", with: "\"")),"geometry":\#($0.geometry)}"# }
    return Data(#"{"type":"FeatureCollection","features":[\#(body.joined(separator: ","))]}"#.utf8)
}

private func insertGeo(_ id: String, _ geometry: String) -> String { "INSERT INTO geo VALUES(\(q(id)), \(q(geometry)))" }

// MARK: - Generic reader behavior (all three readers)

struct BundledDataReaderErrorTests {
    @Test(arguments: Table.allCases)
    fileprivate func missingFileThrowsFileMissing(_ t: Table) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("nope-\(UUID().uuidString).sqlite")
        #expect(throws: CatalogDatabaseError.fileMissing) { try t.load(url) }
    }

    @Test(arguments: Table.allCases)
    fileprivate func textFileAndZeroByteFileFailWithTypedErrors(_ t: Table) throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("notdb-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let text = dir.appendingPathComponent("text.sqlite"), empty = dir.appendingPathComponent("empty.sqlite")
        try Data("{\"features\":[]}".utf8).write(to: text)
        try Data().write(to: empty)
        #expect(throws: CatalogDatabaseError.notADatabase) { try t.load(text) }
        // A zero-byte file is a valid empty SQLite database: whatever the type, it must be a CatalogDatabaseError and not a crash.
        do { _ = try t.load(empty); Issue.record("zero-byte file loaded") } catch is CatalogDatabaseError {} catch { Issue.record("\(error)") }
    }

    @Test(arguments: Table.allCases)
    fileprivate func missingSchemaRowThrowsSchemaMissing(_ t: Table) throws {
        let f = try Fixture(tables: [t], inserts: [t.sample], schema: nil)
        defer { f.remove() }
        #expect(throws: CatalogDatabaseError.schemaMissing) { try t.load(f.url) }
    }

    @Test(arguments: Table.allCases, ["1", "3", "", "two", "2.0", " 2"])
    fileprivate func wrongSchemaVersionThrowsUnsupportedSchema(_ t: Table, _ version: String) throws {
        let f = try Fixture(tables: [t], inserts: [t.sample], schema: version)
        defer { f.remove() }
        #expect(throws: CatalogDatabaseError.unsupportedSchema(version)) { try t.load(f.url) }
    }

    @Test(arguments: Table.allCases)
    fileprivate func missingMetaTableThrowsMissingTable(_ t: Table) throws {
        let f = try Fixture(tables: [t], inserts: [t.sample], omitMeta: true)
        defer { f.remove() }
        #expect(throws: CatalogDatabaseError.missingTable("meta")) { try t.load(f.url) }
    }

    @Test(arguments: Table.allCases)
    fileprivate func missingOwnTableThrowsMissingTableEvenWhenTheOtherTablesExist(_ t: Table) throws {
        let others = Table.allCases.filter { $0 != t }
        let f = try Fixture(tables: others, inserts: others.map(\.sample), extraMeta: Table.outlines.meta)
        defer { f.remove() }
        #expect(throws: CatalogDatabaseError.missingTable(t.rawValue)) { try t.load(f.url) }
    }

    @Test(arguments: Table.allCases)
    fileprivate func aReaderNeedsOnlyMetaAndItsOwnTable(_ t: Table) throws {
        let f = try Fixture(tables: [t], inserts: [t.sample])
        defer { f.remove() }
        #expect(try t.load(f.url) == 1)
    }

    @Test(arguments: Table.allCases)
    fileprivate func emptyTableIsAnEmptyReaderLikeTheEmptyJSON(_ t: Table) throws {
        let f = try Fixture(tables: [t])
        defer { f.remove() }
        #expect(try t.load(f.url) == 0)
    }

    @Test(arguments: Table.allCases)
    fileprivate func loadingNeverModifiesAFixtureAndCreatesNoSidecarFiles(_ t: Table) throws {
        let f = try Fixture(tables: [t], inserts: [t.sample])
        defer { f.remove() }
        let before = try Data(contentsOf: f.url)
        let date = try #require(try FileManager.default.attributesOfItem(atPath: f.url.path)[.modificationDate] as? Date)
        _ = try t.load(f.url)
        #expect(try Data(contentsOf: f.url) == before)
        #expect(try FileManager.default.attributesOfItem(atPath: f.url.path)[.modificationDate] as? Date == date)
        #expect(try FileManager.default.contentsOfDirectory(atPath: f.directory.path) == ["roampass.sqlite"])
    }

    @Test(arguments: Table.allCases)
    fileprivate func aWriteProtectedFileInAWriteProtectedDirectoryLoads(_ t: Table) throws {
        let f = try Fixture(tables: [t], inserts: [t.sample])
        defer { f.remove() }
        try FileManager.default.setAttributes([.posixPermissions: 0o444], ofItemAtPath: f.url.path)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: f.directory.path)
        #expect(try t.load(f.url) == 1)
        #expect(try FileManager.default.contentsOfDirectory(atPath: f.directory.path) == ["roampass.sqlite"])
    }

    @Test(arguments: Table.allCases)
    fileprivate func aWALModeFileIsReadWithoutCreatingWALOrSHMFiles(_ t: Table) throws {
        let f = try Fixture(tables: [t], inserts: [t.sample], wal: true)
        defer { f.remove() }
        // Closing the writer checkpoints and removes the sidecars; the header still says WAL.
        try #require(try FileManager.default.contentsOfDirectory(atPath: f.directory.path) == ["roampass.sqlite"])
        let header = try Data(contentsOf: f.url).prefix(20)
        try #require(header[18] == 2 && header[19] == 2, "the fixture is not in WAL mode")
        let before = try Data(contentsOf: f.url)
        #expect(try t.load(f.url) == 1)
        #expect(try FileManager.default.contentsOfDirectory(atPath: f.directory.path) == ["roampass.sqlite"])
        #expect(try Data(contentsOf: f.url) == before)
        try FileManager.default.setAttributes([.posixPermissions: 0o444], ofItemAtPath: f.url.path)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: f.directory.path)
        #expect(try t.load(f.url) == 1)
        #expect(try FileManager.default.contentsOfDirectory(atPath: f.directory.path) == ["roampass.sqlite"])
    }
}

// MARK: - Geo fixtures

struct GeoDatabaseFixtureTests {
    static let box = #"{"type":"Polygon","coordinates":[[[0,0],[4,0],[4,4],[0,4],[0,0]]]}"#
    static let withHole = #"{"type":"Polygon","coordinates":[[[0,0],[4,0],[4,4],[0,4],[0,0]],[[1,1],[2,1],[2,2],[1,2],[1,1]]]}"#
    static let multi = """
    {"type":"MultiPolygon","coordinates":[[[[10,10],[12,10],[12,12],[10,10]]],\
    [[[20,20],[26,20],[26,26],[20,26],[20,20]],[[21,21],[22,21],[22,22],[21,21]]]]}
    """
    static let antimeridian = #"{"type":"Polygon","coordinates":[[[179,10],[190,10],[190,20],[179,20],[179,10]]]}"#
    static let precise = #"{"type":"Polygon","coordinates":[[[-122.42687,37.80894],[-122.42786,37.81384],[-122.42333,37.81465],[-122.42687,37.80894]]]}"#

    @Test func databaseBoundariesEqualJSONBoundariesForPolygonHoleMultiPolygonAndAntimeridian() throws {
        let all: [(id: String, geometry: String)] = [("wd:box", Self.box), ("wd:hole", Self.withHole), ("wd:multi", Self.multi),
                                                      ("wd:anti", Self.antimeridian), ("tsp:precise", Self.precise)]
        let f = try Fixture(tables: [.geo], inserts: all.map { insertGeo($0.id, $0.geometry) })
        defer { f.remove() }
        let fromJSON = GeoBoundaries.parse(collection(all))
        let fromDB = try GeoBoundaries(databaseAt: f.url)
        #expect(fromJSON.count == 5)
        #expect(fromDB.count == 5)
        #expect(Set(fromDB.placeIDs) == Set(all.map(\.id)))
        for (id, _) in all { #expect(sameBoundary(fromDB.boundary(for: id), fromJSON.boundary(for: id)), "\(id)") }
        // Not vacuous: holes, several polygons and the antimeridian are really there.
        #expect(try #require(fromDB.boundary(for: "wd:hole")).polygons[0].holes.count == 1)
        #expect(try #require(fromDB.boundary(for: "wd:multi")).polygons.count == 2)
        #expect(try #require(fromDB.boundary(for: "wd:anti")).maxLon == 190)
    }

    @Test func containsAndDistanceAgreeWithTheJSONBoundary() throws {
        let f = try Fixture(tables: [.geo], inserts: [insertGeo("wd:hole", Self.withHole)])
        defer { f.remove() }
        let a = try #require(try GeoBoundaries(databaseAt: f.url).boundary(for: "wd:hole"))
        let b = try #require(GeoBoundaries.parse(collection([("wd:hole", Self.withHole)])).boundary(for: "wd:hole"))
        for (lat, lon) in [(0.5, 0.5), (1.5, 1.5), (3.0, 3.0), (5.0, 5.0), (-1.0, 2.0), (1.0, 1.0)] {
            #expect(a.contains(latitude: lat, longitude: lon) == b.contains(latitude: lat, longitude: lon))
            #expect(a.distanceMeters(latitude: lat, longitude: lon) == b.distanceMeters(latitude: lat, longitude: lon))
        }
        #expect(a.contains(latitude: 1.5, longitude: 1.5) == false)
        #expect(a.contains(latitude: 0.5, longitude: 0.5) == true)
    }

    @Test func unknownIDGivesNilAndNoOtherKeyAppears() throws {
        let f = try Fixture(tables: [.geo], inserts: [insertGeo("wd:box", Self.box)])
        defer { f.remove() }
        let g = try GeoBoundaries(databaseAt: f.url)
        #expect(g.boundary(for: "wd:other") == nil)
        #expect(g.boundary(for: "") == nil)
        #expect(g.boundary(for: "WD:BOX") == nil)
        #expect(g.placeIDs == ["wd:box"])
    }

    @Test(arguments: [
        "not json", "", "[]", "null", #"{"type":"Point","coordinates":[1,2]}"#, #"{"type":"LineString","coordinates":[[0,0],[1,1]]}"#,
        #"{"type":"Polygon","coordinates":[]}"#, #"{"type":"Polygon","coordinates":[[[0,0],[1,1]]]}"#,
        #"{"type":"Polygon","coordinates":[[[0,0],[1,0],["a",1],[0,0]]]}"#, #"{"type":"MultiPolygon","coordinates":[]}"#,
        #"{"coordinates":[[[0,0],[1,0],[1,1],[0,0]]]}"#,
    ])
    func malformedGeometryThrowsInvalidValueNamingThePlace(_ geometry: String) throws {
        let f = try Fixture(tables: [.geo], inserts: [insertGeo("wd:good", Self.box), insertGeo("wd:bad", geometry)])
        defer { f.remove() }
        let e = invalid { _ = try GeoBoundaries(databaseAt: f.url) }
        #expect(e?.key == "wd:bad", "geometry \(geometry): \(String(describing: e))")
        #expect(e?.column == "geometry")
    }
}

// MARK: - Stories fixtures

private struct StoryRow {
    var place: String
    var ord: Int
    var title = "Title"
    var author: String? = "Author"
    var url: String
    var lang: String? = "en"
    var insert: String {
        "INSERT INTO stories VALUES(\(q(place)), \(ord), \(q(title)), \(q(author)), \(q(url)), \(q(lang)))"
    }
}

/// stories.json text with the rows in ord order, like the file.
private func storiesJSON(_ rows: [StoryRow]) throws -> Data {
    var byPlace: [String: [[String: Any]]] = [:]
    for r in rows.sorted(by: { $0.ord < $1.ord }) {
        var e: [String: Any] = ["title": r.title, "url": r.url]
        if let a = r.author { e["author"] = a }
        if let l = r.lang { e["lang"] = l }
        byPlace[r.place, default: []].append(e)
    }
    return try JSONSerialization.data(withJSONObject: ["version": 1, "stories": byPlace])
}

struct StoriesDatabaseFixtureTests {
    @Test func databaseIndexEqualsJSONIndexForTrimmingNullsUnicodeAndOrdColumnOrder() throws {
        let rows = [
            // Inserted out of ord order on purpose.
            StoryRow(place: "wd:1", ord: 1, title: "Second", url: "https://example.com/2"),
            StoryRow(place: "wd:1", ord: 0, title: "  First  ", author: "  Ann  ", url: " https://example.com/1 ", lang: " en "),
            StoryRow(place: "wd:2", ord: 0, title: "Zürich – 東京 🚆", author: "   ", url: "https://example.com/z?a=1&b=2#frag", lang: nil),
            StoryRow(place: "tsp:three", ord: 0, title: "No author", author: nil, url: "https://example.com/n", lang: nil),
        ]
        let f = try Fixture(tables: [.stories], inserts: rows.map(\.insert))
        defer { f.remove() }
        let fromJSON = StoryIndex(data: try storiesJSON(rows))
        let fromDB = try StoryIndex(databaseAt: f.url)
        #expect(fromDB == fromJSON)
        #expect(fromDB.placeCount == 3)
        #expect(fromDB.placeIDs == ["tsp:three", "wd:1", "wd:2"])
        #expect(fromDB.stories(for: "wd:1").map(\.title) == ["First", "Second"])
        #expect(fromDB.stories(for: "wd:1")[0].author == "Ann")
        #expect(fromDB.stories(for: "wd:1")[0].lang == "en")
        #expect(fromDB.stories(for: "wd:2")[0].author == nil)
        #expect(fromDB.stories(for: "wd:2")[0].lang == nil)
        #expect(fromDB.stories(for: "wd:2")[0].title == "Zürich – 東京 🚆")
    }

    @Test func atMostFivePerPlaceAndDuplicateURLsDroppedLikeTheJSONReader() throws {
        var rows = (0..<8).map { StoryRow(place: "wd:many", ord: $0, title: "S\($0)", url: "https://example.com/\($0)") }
        rows[1].url = rows[0].url  // a duplicate of the first
        rows.append(StoryRow(place: "wd:dup", ord: 0, url: "https://example.com/d"))
        rows.append(StoryRow(place: "wd:dup", ord: 1, title: "Again", url: "https://example.com/d"))
        let f = try Fixture(tables: [.stories], inserts: rows.map(\.insert))
        defer { f.remove() }
        let fromDB = try StoryIndex(databaseAt: f.url)
        #expect(fromDB == StoryIndex(data: try storiesJSON(rows)))
        #expect(StoryIndex.maxPerPlace == 5)
        #expect(fromDB.stories(for: "wd:many").map(\.title) == ["S0", "S2", "S3", "S4", "S5"])
        #expect(fromDB.stories(for: "wd:dup").map(\.title) == ["Title"])
    }

    @Test func unknownPlaceAndAliasIDsGiveNoStories() throws {
        let f = try Fixture(tables: [.stories], inserts: [StoryRow(place: "wd:1", ord: 0, url: "https://example.com/a").insert])
        defer { f.remove() }
        let s = try StoryIndex(databaseAt: f.url)
        #expect(s.stories(for: "wd:2").isEmpty)
        #expect(s.stories(for: "WD:1").isEmpty)
        #expect(s.stories(for: "").isEmpty)
        #expect(s.stories(for: "wd:1").count == 1)
    }

    @Test func emptyTableEqualsTheEmptyIndex() throws {
        let f = try Fixture(tables: [.stories])
        defer { f.remove() }
        let s = try StoryIndex(databaseAt: f.url)
        #expect(s == StoryIndex.empty)
        #expect(s == StoryIndex(data: Data(#"{"version":1,"stories":{}}"#.utf8)))
        #expect(s.placeCount == 0)
    }

    @Test(arguments: [
        "http://example.com/a", "ftp://example.com/a", "example.com/a", "not a url", "", "   ", "https:///path", "https://%20/x",
        "javascript:alert(1)", "file:///etc/passwd",
    ])
    func aURLThatIsNotARealHTTPSLinkThrowsInvalidValueNamingThePlace(_ url: String) throws {
        let f = try Fixture(tables: [.stories], inserts: [
            StoryRow(place: "wd:good", ord: 0, url: "https://example.com/ok").insert, StoryRow(place: "wd:bad", ord: 0, url: url).insert,
        ])
        defer { f.remove() }
        let e = invalid { _ = try StoryIndex(databaseAt: f.url) }
        #expect(e?.key == "wd:bad", "url \(url): \(String(describing: e))")
        #expect(e?.column == "url")
    }

    @Test(arguments: ["", "   ", "\n\t"])
    func anEmptyTitleThrowsInvalidValueNamingThePlace(_ title: String) throws {
        let f = try Fixture(tables: [.stories], inserts: [StoryRow(place: "wd:bad", ord: 0, title: title, url: "https://example.com/a").insert])
        defer { f.remove() }
        let e = invalid { _ = try StoryIndex(databaseAt: f.url) }
        #expect(e?.key == "wd:bad")
        #expect(e?.column == "title")
    }
}

// MARK: - Outlines fixtures

private struct OutlineRow {
    var kind: String
    var country = ""
    var name = ""
    var ar = 1.25
    var p = "[[[0,0,1000,0,500,1000]]]"
    var tiny: Int?
    var c: String?
    var insert: String {
        "INSERT INTO outlines VALUES(\(q(kind)), \(q(country)), \(q(name)), \(ar), \(q(p)), \(tiny.map(String.init) ?? "NULL"), \(q(c)))"
    }
    var jsonObject: [String: Any] {
        var o: [String: Any] = ["ar": ar, "p": json(p) ?? []]
        if let tiny { o["tiny"] = tiny == 1 }
        if let c, let v = json(c) { o["c"] = v }
        return o
    }
}

private func outlinesJSON(_ rows: [OutlineRow], version: Int = 1, quant: Int = 1000) throws -> OutlineGeometry {
    var countries: [String: Any] = [:], continents: [String: Any] = [:], subs: [String: [String: Any]] = [:]
    for r in rows {
        switch r.kind {
        case "country": countries[r.country] = r.jsonObject
        case "continent": continents[r.name] = r.jsonObject
        default: subs[r.country, default: [:]][r.name] = r.jsonObject
        }
    }
    let data = try JSONSerialization.data(withJSONObject: [
        "version": version, "quant": quant, "countries": countries, "continents": continents, "subdivisions": subs,
    ])
    return try JSONDecoder().decode(OutlineGeometry.self, from: data)
}

struct OutlinesDatabaseFixtureTests {
    fileprivate static let rows = [
        OutlineRow(kind: "country", country: "US", ar: 1.6, p: "[[[0,0,1000,0,500,1000],[0,0,10,0,5,10]],[[1,2,3,4,5,6]]]"),
        OutlineRow(kind: "country", country: "AD", ar: 1.197, p: "[[[1000,390,930,397,879,457]]]", tiny: 1, c: "[1.586,42.539]"),
        OutlineRow(kind: "country", country: "LI", ar: 0.452, tiny: 0, c: "[9.546,47.158]"),
        OutlineRow(kind: "continent", name: "northAmerica", ar: 0.9),
        OutlineRow(kind: "continent", name: "europe", ar: 1.3),
        OutlineRow(kind: "subdivision", country: "US", name: "Texas", ar: 1.021),
        OutlineRow(kind: "subdivision", country: "US", name: "New Mexico", ar: 0.95, c: "[-106.0,34.5]"),
        OutlineRow(kind: "subdivision", country: "CA", name: "Québec", ar: 0.8),
    ]

    @Test func databaseGeometryEqualsJSONGeometryIncludingTinyNilFalseTrueAndCenters() throws {
        let f = try Fixture(tables: [.outlines], inserts: Self.rows.map(\.insert))
        defer { f.remove() }
        let fromJSON = try outlinesJSON(Self.rows)
        let fromDB = try OutlineGeometry(databaseAt: f.url)
        #expect(fromDB.version == 1)
        #expect(fromDB.quant == 1000)
        #expect(fromDB.countries == fromJSON.countries)
        #expect(fromDB.continents == fromJSON.continents)
        #expect(fromDB.subdivisions == fromJSON.subdivisions)
        // Not vacuous, and nil / false / true stay three different values.
        #expect(fromDB.countries.count == 3 && fromDB.continents.count == 2)
        #expect(fromDB.subdivisions["US"]?.count == 2 && fromDB.subdivisions["CA"]?.count == 1)
        #expect(fromDB.countries["US"]?.tiny == nil)
        #expect(fromDB.countries["LI"]?.tiny == false)
        #expect(fromDB.countries["AD"]?.tiny == true)
        #expect(fromDB.countries["AD"]?.c == [1.586, 42.539])
        #expect(fromDB.countries["US"]?.p.count == 2)
    }

    @Test func versionAndQuantComeFromMeta() throws {
        let f = try Fixture(tables: [.outlines], inserts: [Self.rows[0].insert],
                            extraMeta: [("outlines_version", "7"), ("outlines_quant", "2048")])
        defer { f.remove() }
        let o = try OutlineGeometry(databaseAt: f.url)
        #expect(o.version == 7)
        #expect(o.quant == 2048)
    }

    @Test func lookupsMatchTheJSONGeometryForKnownAndUnknownKeys() throws {
        let f = try Fixture(tables: [.outlines], inserts: Self.rows.map(\.insert))
        defer { f.remove() }
        let a = try OutlineGeometry(databaseAt: f.url), b = try outlinesJSON(Self.rows)
        for code in ["US", "us", "Us", "AD", "LI", "ZZ", "", "FR"] { #expect(a.country(code) == b.country(code), "country \(code)") }
        for name in ["europe", "Europe", "northAmerica", "mars", ""] { #expect(a.continent(name) == b.continent(name), "continent \(name)") }
        for (c, r) in [("US", "Texas"), ("us", "Texas"), ("US", "texas"), ("CA", "Québec"), ("CA", "Texas"), ("FR", "x"), ("US", "")] {
            #expect(a.subdivision(country: c, region: r) == b.subdivision(country: c, region: r), "\(c) \(r)")
        }
        #expect(a.country("us") != nil)
        #expect(a.country("zz") == nil)
        #expect(a.continent("Europe") == nil)
        #expect(a.subdivision(country: "us", region: "Texas") != nil)
        #expect(a.subdivision(country: "US", region: "texas") == nil)
    }

    @Test func emptyTableGivesEmptyDictionariesLikeTheEmptyJSON() throws {
        let f = try Fixture(tables: [.outlines])
        defer { f.remove() }
        let o = try OutlineGeometry(databaseAt: f.url)
        let empty = try outlinesJSON([])
        #expect(o.countries == empty.countries && o.countries.isEmpty)
        #expect(o.continents == empty.continents && o.continents.isEmpty)
        #expect(o.subdivisions == empty.subdivisions && o.subdivisions.isEmpty)
        #expect(o.country("US") == nil)
    }

    @Test(arguments: ["outlines_quant", "outlines_version"])
    func aMissingMetaRowThrowsInvalidValueNamingMeta(_ key: String) throws {
        let meta = Table.outlines.meta.filter { $0.0 != key }
        let f = try Fixture(tables: [.outlines], inserts: [Self.rows[0].insert], extraMeta: meta)
        defer { f.remove() }
        let e = invalid { _ = try OutlineGeometry(databaseAt: f.url) }
        #expect(e?.key == "meta")
        #expect(e?.column == key)
    }

    @Test(arguments: ["", "abc", "1.5", "-"])
    func aNonIntegerQuantThrowsInvalidValue(_ value: String) throws {
        let f = try Fixture(tables: [.outlines], inserts: [Self.rows[0].insert],
                            extraMeta: [("outlines_version", "1"), ("outlines_quant", value)])
        defer { f.remove() }
        let e = invalid { _ = try OutlineGeometry(databaseAt: f.url) }
        #expect(e?.key == "meta")
        #expect(e?.column == "outlines_quant")
    }

    @Test func anUnknownKindThrowsNamingTheRow() throws {
        let f = try Fixture(tables: [.outlines], inserts: [Self.rows[0].insert, OutlineRow(kind: "planet", country: "XX", name: "Mars").insert])
        defer { f.remove() }
        let e = invalid { _ = try OutlineGeometry(databaseAt: f.url) }
        #expect(e?.key.contains("Mars") == true, "\(String(describing: e))")
        #expect(e?.column == "kind")
    }

    @Test(arguments: ["not json", "", "{}", "[1,2,3]", #"[["a"]]"#, #"[[[0.5,1]]]"#, "null"])
    func aMalformedPThrowsNamingTheRow(_ p: String) throws {
        let f = try Fixture(tables: [.outlines], inserts: [Self.rows[0].insert, OutlineRow(kind: "country", country: "ZZ", p: p).insert])
        defer { f.remove() }
        let e = invalid { _ = try OutlineGeometry(databaseAt: f.url) }
        #expect(e?.key.contains("ZZ") == true, "p \(p): \(String(describing: e))")
        #expect(e?.column == "p")
    }

    @Test(arguments: ["not json", "[1]", #"["a","b"]"#, "{}", "5"])
    func aMalformedCenterThrowsNamingTheRow(_ c: String) throws {
        let f = try Fixture(tables: [.outlines], inserts: [OutlineRow(kind: "continent", name: "badland", c: c).insert])
        defer { f.remove() }
        let e = invalid { _ = try OutlineGeometry(databaseAt: f.url) }
        #expect(e?.key.contains("badland") == true, "c \(c): \(String(describing: e))")
        #expect(e?.column == "c")
    }
}

// MARK: - Real data: the database readers equal the JSON readers

struct BundledDataRealEquivalenceTests {
    private struct Missing: Error {}

    private static func requireDB() throws {
        guard FileManager.default.fileExists(atPath: bundledDB.path) else {
            Issue.record("\(bundledDB.path) is missing: run `python3 Scripts/build_app_db.py`")
            throw Missing()
        }
    }

    // geo

    @Test func everyGeoBoundaryEqualsTheJSONBoundaryAndNoKeyIsAddedOrLost() throws {
        try Self.requireDB()
        let data = try bundledData("geo.json")
        let features = try #require((try JSONSerialization.jsonObject(with: data) as? [String: Any])?["features"] as? [[String: Any]])
        let ids = features.compactMap { $0["id"] as? String }
        #expect(features.count == 572 && ids.count == 572 && Set(ids).count == 572)
        let fromJSON = GeoBoundaries.parse(data)
        let fromDB = try GeoBoundaries(databaseAt: bundledDB)
        #expect(fromJSON.count == 572)
        #expect(fromDB.count == 572)
        #expect(Set(fromDB.placeIDs) == Set(fromJSON.placeIDs))
        var bad: [String] = []
        for id in fromJSON.placeIDs where !sameBoundary(fromDB.boundary(for: id), fromJSON.boundary(for: id)) { bad.append(id) }
        #expect(bad.isEmpty, "boundaries differ: \(bad.prefix(10))")
        #expect(fromDB.boundary(for: "wd:Q62") != nil)
        #expect(fromDB.boundary(for: "no-such-place") == nil)
    }

    // stories

    @Test func theStoryIndexEqualsTheJSONIndexForEveryPlaceInOrder() throws {
        try Self.requireDB()
        let data = try bundledData("stories.json")
        let raw = try #require((try JSONSerialization.jsonObject(with: data) as? [String: Any])?["stories"] as? [String: [[String: Any]]])
        #expect(raw.count == 72)
        #expect(raw.values.reduce(0) { $0 + $1.count } == 73)
        let fromJSON = StoryIndex(data: data)
        let fromDB = try StoryIndex(databaseAt: bundledDB)
        #expect(fromJSON.placeCount == 72)
        #expect(fromDB.placeCount == 72)
        #expect(fromDB.placeIDs == fromJSON.placeIDs)
        #expect(fromDB.placeIDs.reduce(0) { $0 + fromDB.stories(for: $1).count } == 73)
        for id in fromJSON.placeIDs { #expect(fromDB.stories(for: id) == fromJSON.stories(for: id), "\(id)") }
        #expect(fromDB == fromJSON)
        #expect(fromDB.stories(for: "no-such-place").isEmpty)
    }

    // outlines

    @Test func theOutlineGeometryEqualsTheJSONGeometryForEveryCountryContinentAndRegion() throws {
        try Self.requireDB()
        let fromJSON = try JSONDecoder().decode(OutlineGeometry.self, from: try bundledData("outlines.json"))
        let fromDB = try OutlineGeometry(databaseAt: bundledDB)
        #expect(fromJSON.countries.count == 193 && fromJSON.continents.count == 6)
        #expect(fromJSON.subdivisions.keys.sorted() == ["AU", "CA", "US"])
        #expect(fromJSON.subdivisions.values.reduce(0) { $0 + $1.count } == 71)
        #expect(fromDB.version == fromJSON.version && fromDB.version == 1)
        #expect(fromDB.quant == fromJSON.quant && fromDB.quant == 1000)
        #expect(fromDB.countries.count == 193)
        #expect(fromDB.continents.count == 6)
        #expect(fromDB.subdivisions.keys.sorted() == ["AU", "CA", "US"])
        #expect(fromDB.subdivisions.values.reduce(0) { $0 + $1.count } == 71)
        #expect(fromDB.countries.values.filter { $0.tiny == true }.count == 26)
        #expect(Set(fromDB.countries.keys) == Set(fromJSON.countries.keys))
        for (code, shape) in fromJSON.countries { #expect(fromDB.countries[code] == shape, "country \(code)") }
        for (name, shape) in fromJSON.continents { #expect(fromDB.continents[name] == shape, "continent \(name)") }
        for (code, regions) in fromJSON.subdivisions {
            #expect(Set(fromDB.subdivisions[code].map { Array($0.keys) } ?? []) == Set(regions.keys), "regions of \(code)")
            for (region, shape) in regions { #expect(fromDB.subdivisions[code]?[region] == shape, "\(code) \(region)") }
        }
        #expect(fromDB.country("us") == fromJSON.country("us"))
        #expect(fromDB.country("us") != nil)
    }
}

// MARK: - Real data: what the tables hold (raw sqlite3, independent of the readers)

struct BundledDataTablesTests {
    private static func available() -> Bool {
        guard FileManager.default.fileExists(atPath: bundledDB.path) else {
            Issue.record("\(bundledDB.path) is missing: run `python3 Scripts/build_app_db.py`")
            return false
        }
        return true
    }

    private static func columns(_ table: String) throws -> [String] {
        try rows(bundledDB, "PRAGMA table_info(\(table))").compactMap { $0[1].string }
    }

    @Test func schemaStaysTwoAndTheCatalogTablesAreStillThere() throws {
        guard Self.available() else { return }
        #expect(try rows(bundledDB, "SELECT value FROM meta WHERE key='schema'") == [[.text("2")]])
        #expect(try rows(bundledDB, "SELECT count(*) FROM places") == [[.int(22961)]])  // 22,634 + the 327 US ski resorts of 2026-12-23
        #expect(try rows(bundledDB, "SELECT count(*) FROM details") == [[.int(22839)]])  // 22,512 + 326 new ski resorts with a record (all but wd:Q4735998; Massanutten got one on 2026-12-24 from details_for_new.py) + Mombacho; was 22513 before wd:Q12367079 (Stone Bridge) was retired: retired places carry no details record
    }

    @Test func theNewTablesHaveTheDocumentedColumns() throws {
        guard Self.available() else { return }
        #expect(try Self.columns("geo") == ["place_id", "geometry"])
        #expect(try Self.columns("stories") == ["place_id", "ord", "title", "author", "url", "lang"])
        #expect(try Self.columns("outlines") == ["kind", "country", "name", "ar", "p", "tiny", "c"])
    }

    @Test func theGeoTableHoldsExactlyTheFeaturesOfGeoJSON() throws {
        guard Self.available() else { return }
        let features = try #require((try JSONSerialization.jsonObject(with: try bundledData("geo.json")) as? [String: Any])?["features"] as? [[String: Any]])
        let table = try rows(bundledDB, "SELECT place_id, geometry FROM geo")
        #expect(features.count == 572)
        #expect(table.count == 572)
        var byID: [String: String] = [:]
        for r in table { if let id = r[0].string, let g = r[1].string { byID[id] = g } }
        #expect(byID.count == 572, "place_id must be unique and text")
        var bad: [String] = []
        for f in features {
            let id = try #require(f["id"] as? String)
            guard let text = byID[id], same(json(text), f["geometry"]) else { bad.append(id); continue }
        }
        #expect(bad.isEmpty, "rows missing or different: \(bad.prefix(10))")
        #expect(Set(byID.keys) == Set(features.compactMap { $0["id"] as? String }))
    }

    @Test func theStoriesTableHoldsExactlyTheEntriesOfStoriesJSONInFileOrder() throws {
        guard Self.available() else { return }
        let raw = try #require((try JSONSerialization.jsonObject(with: try bundledData("stories.json")) as? [String: Any])?["stories"] as? [String: [[String: String]]])
        let table = try rows(bundledDB, "SELECT place_id, ord, title, author, url, lang FROM stories ORDER BY place_id, ord")
        #expect(table.count == 73)
        #expect(Set(table.compactMap { $0[0].string }).count == 72)
        var expected: [[Cell]] = []
        for id in raw.keys.sorted() {
            for (i, e) in (raw[id] ?? []).enumerated() {
                func cell(_ k: String) -> Cell { e[k].map(Cell.text) ?? .null }
                expected.append([.text(id), .int(Int64(i)), cell("title"), cell("author"), cell("url"), cell("lang")])
            }
        }
        #expect(expected.count == 73)
        #expect(table == expected)
    }

    @Test func theOutlinesTableHoldsExactlyTheShapesOfOutlinesJSONAndMetaHoldsVersionAndQuant() throws {
        guard Self.available() else { return }
        let root = try #require(try JSONSerialization.jsonObject(with: try bundledData("outlines.json")) as? [String: Any])
        let countries = try #require(root["countries"] as? [String: [String: Any]])
        let continents = try #require(root["continents"] as? [String: [String: Any]])
        let subs = try #require(root["subdivisions"] as? [String: [String: [String: Any]]])
        var expected: [String: [String: Any]] = [:]  // "kind|country|name" -> shape
        for (c, s) in countries { expected["country|\(c)|"] = s }
        for (n, s) in continents { expected["continent||\(n)"] = s }
        for (c, regions) in subs { for (n, s) in regions { expected["subdivision|\(c)|\(n)"] = s } }
        #expect(expected.count == 270)

        let table = try rows(bundledDB, "SELECT kind, country, name, ar, p, tiny, c FROM outlines")
        #expect(table.count == 270)
        var seen = Set<String>()
        for r in table {
            guard let kind = r[0].string, let country = r[1].string, let name = r[2].string else { Issue.record("bad key cells \(r)"); continue }
            let key = "\(kind)|\(country)|\(name)"
            seen.insert(key)
            guard let shape = expected[key] else { Issue.record("extra row \(key)"); continue }
            switch r[3] {
            case .real(let v): #expect(v == (shape["ar"] as? NSNumber)?.doubleValue, "ar \(key)")
            case .int(let v): #expect(Double(v) == (shape["ar"] as? NSNumber)?.doubleValue, "ar \(key)")
            default: Issue.record("ar of \(key) is \(r[3])")
            }
            #expect(same(json(r[4].string ?? ""), shape["p"]), "p \(key)")
            switch (r[5], shape["tiny"] as? Bool) {
            case (.null, nil): break
            case (.int(let v), let t?): #expect((v == 1) == t, "tiny \(key)")
            default: Issue.record("tiny of \(key) is \(r[5]) but the file has \(String(describing: shape["tiny"]))")
            }
            if let c = shape["c"] { #expect(same(json(r[6].string ?? ""), c), "c \(key)") } else { #expect(r[6] == .null, "c \(key)") }
        }
        #expect(seen == Set(expected.keys))
        #expect(try rows(bundledDB, "SELECT value FROM meta WHERE key='outlines_version'") == [[.text("\(root["version"] as? Int ?? -1)")]])
        #expect(try rows(bundledDB, "SELECT value FROM meta WHERE key='outlines_quant'") == [[.text("\(root["quant"] as? Int ?? -1)")]])
        #expect(root["version"] as? Int == 1 && root["quant"] as? Int == 1000)
    }
}

// MARK: - Real data: reading never modifies the bundled database

struct BundledDataReadOnlyTests {
    private static func sha256(_ url: URL) throws -> String {
        SHA256.hash(data: try Data(contentsOf: url, options: .mappedIfSafe)).map { String(format: "%02x", $0) }.joined()
    }

    @Test func readingAllThreeTablesLeavesTheBundledFileByteIdenticalAndAddsNoSidecars() throws {
        guard FileManager.default.fileExists(atPath: bundledDB.path) else {
            Issue.record("\(bundledDB.path) is missing: run `python3 Scripts/build_app_db.py`")
            return
        }
        let dir = bundledDB.deletingLastPathComponent()
        let hashBefore = try Self.sha256(bundledDB)
        let attrs = try FileManager.default.attributesOfItem(atPath: bundledDB.path)
        let sidecars = { try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasPrefix("roampass.sqlite-") } }
        let sidecarsBefore = try sidecars()

        let geo = try GeoBoundaries(databaseAt: bundledDB)
        let stories = try StoryIndex(databaseAt: bundledDB)
        let outlines = try OutlineGeometry(databaseAt: bundledDB)
        #expect(geo.count == 572 && stories.placeCount == 72 && outlines.countries.count == 193)

        #expect(try Self.sha256(bundledDB) == hashBefore)
        let after = try FileManager.default.attributesOfItem(atPath: bundledDB.path)
        #expect(after[.size] as? Int == attrs[.size] as? Int)
        #expect(after[.modificationDate] as? Date == attrs[.modificationDate] as? Date)
        #expect(try sidecars() == sidecarsBefore)
        #expect(try sidecars().isEmpty)
    }
}
