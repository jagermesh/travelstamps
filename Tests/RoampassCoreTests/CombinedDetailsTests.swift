import Testing
import Foundation
import SQLite3
@testable import RoampassCore

// Stage 3 of the SQLite migration (owner decision 2026-12-22): the PlaceDetails JSON is also readable from the combined
// database `roampass.sqlite` (schema 2: `meta(key, value)` with schema="2", and `details(place_id TEXT PRIMARY KEY, json TEXT NOT NULL)`),
// with the same results as the old `details.sqlite` (schema 1, `details(id, json)`), which keeps working through the old path.
//
// Assumed API (Core, same store type as today; names are the test writer's choice):
//   SQLiteDetailsStore.init(combinedDatabaseAt url: URL) throws     // read-only + immutable open; meta.schema must be "2"; table details(place_id, json)
//   DetailsCatalog.init(combinedDatabaseURL: URL) throws            // wraps the store; same details(for:), forEachRecord, count as today
// Errors, same typed DetailsError as the old path: .unreadable (missing file, not a database, no meta or no details table,
// or a details table without the place_id column), .unsupportedSchema(found:) (meta.schema missing or not "2").
// A malformed json row gives nil for that id only; it never fails the other rows.
struct CombinedDetailsTests {
    // MARK: Fixture builder (C API, test-only)

    struct Row { let id: String; let json: String }

    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    private static func exec(_ db: OpaquePointer?, _ sql: String) throws {
        var err: UnsafeMutablePointer<CChar>?
        guard sqlite3_exec(db, sql, nil, nil, &err) == SQLITE_OK else {
            let msg = err.map { String(cString: $0) } ?? "?"
            sqlite3_free(err)
            throw NSError(domain: "sqlite", code: 1, userInfo: [NSLocalizedDescriptionKey: "\(msg) in \(sql)"])
        }
    }

    /// A combined-shaped database (`details(place_id, json)`) in a fresh temp directory. `schema` nil omits the schema row.
    /// Switches a database file to WAL journal mode (persistent in the file header) and leaves only the .sqlite file behind.
    /// A non-immutable or read-write open of such a file creates -wal/-shm files, so only then can the "never modified" tests fail.
    static func convertToWAL(_ url: URL) throws {
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK else { throw NSError(domain: "sqlite", code: 4) }
        try exec(db, "PRAGMA journal_mode=WAL;")
        try exec(db, "PRAGMA wal_checkpoint(TRUNCATE);")
        sqlite3_close(db)
        for suffix in ["-wal", "-shm"] { try? FileManager.default.removeItem(atPath: url.path + suffix) }
        // Header bytes 18 and 19 are 2 in WAL mode (1 for a rollback journal).
        let header = try Data(contentsOf: url).prefix(20)
        guard header.count == 20, header[18] == 2, header[19] == 2 else { throw NSError(domain: "sqlite", code: 5) }
    }

    static func makeDB(_ rows: [Row], schema: String? = "2", meta: Bool = true, detailsTable: Bool = true, idColumn: String = "place_id") throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("combined-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("roampass.sqlite")
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK else { throw NSError(domain: "sqlite", code: 2) }
        defer { sqlite3_close(db) }
        if meta {
            try exec(db, "CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID;")
            if let schema { try exec(db, "INSERT INTO meta VALUES('schema','\(schema)');") }
            try exec(db, "INSERT INTO meta VALUES('built','2026-12-22');")
        }
        if detailsTable {
            try exec(db, "CREATE TABLE details(\(idColumn) TEXT PRIMARY KEY, json TEXT NOT NULL) WITHOUT ROWID;")
            try exec(db, "BEGIN;")
            var stmt: OpaquePointer?
            sqlite3_prepare_v2(db, "INSERT INTO details(\(idColumn), json) VALUES(?1, ?2);", -1, &stmt, nil)
            for r in rows {
                sqlite3_bind_text(stmt, 1, r.id, -1, transient)
                sqlite3_bind_text(stmt, 2, r.json, -1, transient)
                guard sqlite3_step(stmt) == SQLITE_DONE else { throw NSError(domain: "sqlite", code: 3) }
                sqlite3_reset(stmt)
            }
            sqlite3_finalize(stmt)
            try exec(db, "COMMIT;")
        }
        return url
    }

    private func catalog(_ rows: [Row]) throws -> DetailsCatalog { try DetailsCatalog(combinedDatabaseURL: Self.makeDB(rows)) }

    private func store(_ rows: [Row]) throws -> SQLiteDetailsStore { try SQLiteDetailsStore(combinedDatabaseAt: Self.makeDB(rows)) }

    static func record(summary: String = "A place.", extra: String = "") -> String {
        "{\"summary\":\(DetailsSQLiteTests.jsonString(summary)),\"inceptionYear\":1900,\(extra)\"sources\":[\(DetailsFixtures.wiki)]}"
    }

    // MARK: Lookup on a small fixture

    @Test func aRowIsReturnedAsTheSameRecordTheJSONPathDecodes() throws {
        let json = Self.record(summary: "Full text.", extra: "\"website\":\"https://example.org\",\"areaSquareKm\":12.5,")
        let c = try catalog([Row(id: "wd:Q1", json: json)])
        let fromJSON = try DetailsCatalog.decode(from: Data("{\"details\":{\"wd:Q1\":\(json)}}".utf8)).details(for: "wd:Q1")
        let got = try #require(c.details(for: "wd:Q1"))
        #expect(got == fromJSON && got.summary == "Full text." && got.website == "https://example.org" && got.areaSquareKm == 12.5)
        #expect(c.count == 1)
    }

    @Test func theStoreAnswersLookupsCountAndIterationDirectly() throws {
        let s = try store([Row(id: "wd:Q1", json: Self.record(summary: "one")), Row(id: "tsp:x", json: Self.record(summary: "two"))])
        #expect(s.count == 2 && s.details(for: "tsp:x")?.summary == "two" && s.details(for: "wd:Q9") == nil)
        var ids = Set<String>()
        s.forEachRecord { id, d in if d != nil { ids.insert(id) } }
        #expect(ids == ["wd:Q1", "tsp:x"])
    }

    @Test func anIDWithoutDetailsReturnsNilAndAnEmptyTableIsValid() throws {
        let c = try catalog([Row(id: "wd:Q1", json: Self.record())])
        #expect(c.details(for: "wd:Q2") == nil && c.details(for: "") == nil && c.details(for: "WD:Q1") == nil)
        let empty = try catalog([])
        #expect(empty.count == 0 && empty.details(for: "wd:Q1") == nil)
        var n = 0
        empty.forEachRecord { _, _ in n += 1 }
        #expect(n == 0)
    }

    @Test(arguments: ["{not json", "", "[]", "null", "42", "{\"summary\":5,\"sources\":[]}", "{\"sources\":\"x\"}"])
    func aMalformedRowIsNilForThatIDOnlyAndDoesNotFailTheOthers(_ bad: String) throws {
        let c = try catalog([Row(id: "wd:Q1", json: bad), Row(id: "wd:Q2", json: Self.record())])
        #expect(c.details(for: "wd:Q1") == nil, "json '\(bad)'")
        #expect(c.details(for: "wd:Q2")?.summary == "A place.")
        #expect(c.count == 2)
        var seen: [String: PlaceDetails?] = [:]
        c.forEachRecord { id, d in seen[id] = .some(d) }
        #expect(seen.count == 2 && seen["wd:Q1"] == .some(nil) && seen["wd:Q2"]??.summary == "A place.")
    }

    @Test func unusualIDsAreParametersNotSQL() throws {
        let evil = "wd:Q1'; DROP TABLE details;--"
        let c = try catalog([Row(id: evil, json: Self.record(summary: "evil")), Row(id: "wd:Q2", json: Self.record()), Row(id: "ü漢字🙂", json: Self.record(summary: "uni"))])
        #expect(c.details(for: evil)?.summary == "evil" && c.details(for: "ü漢字🙂")?.summary == "uni")
        #expect(c.details(for: "wd:Q2") != nil && c.count == 3 && c.details(for: "wd:Q2' OR '1'='1") == nil)
    }

    @Test func forEachRecordVisitsEveryRowOnce() throws {
        let rows = (0..<50).map { Row(id: "wd:Q\($0)", json: $0 % 10 == 3 ? "{bad" : Self.record(summary: "s\($0)")) }
        let c = try catalog(rows)
        var ids: [String] = [], nilCount = 0
        c.forEachRecord { id, d in ids.append(id); if d == nil { nilCount += 1 } }
        #expect(ids.count == 50 && Set(ids).count == 50 && nilCount == 5 && c.count == 50)
    }

    // MARK: Opening

    @Test func theCombinedFileIsOpenedReadOnlyAndNeverModified() throws {
        let url = try Self.makeDB((0..<200).map { Row(id: "wd:Q\($0)", json: Self.record(summary: "s\($0)")) })
        let dir = url.deletingLastPathComponent()
        let before = try Data(contentsOf: url)
        let modified = try FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date
        let listing = try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
        let c = try DetailsCatalog(combinedDatabaseURL: url)
        for i in 0..<200 { _ = c.details(for: "wd:Q\(i)") }
        c.forEachRecord { _, _ in }
        _ = c.count
        #expect(try Data(contentsOf: url) == before, "file bytes unchanged")
        #expect(try FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date == modified, "modification date unchanged")
        #expect(try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted() == listing, "no -wal/-shm/-journal files appear")
        // A read-only file in a read-only directory still opens (read-only and immutable).
        try FileManager.default.setAttributes([.posixPermissions: 0o444], ofItemAtPath: url.path)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: dir.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: dir.path) }
        #expect(try DetailsCatalog(combinedDatabaseURL: url).details(for: "wd:Q5")?.summary == "s5")
    }

    @Test func aWALModeFileIsReadWithoutCreatingWALFilesOrChangingTheFile() throws {
        // Default (rollback journal) files are never written by a pure read; a WAL file is, unless the open is read-only and immutable.
        let url = try Self.makeDB((0..<200).map { Row(id: "wd:Q\($0)", json: Self.record(summary: "s\($0)")) })
        try Self.convertToWAL(url)
        let dir = url.deletingLastPathComponent()
        let before = try Data(contentsOf: url)
        let modified = try FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date
        let listing = try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
        #expect(listing == ["roampass.sqlite"])
        let c = try DetailsCatalog(combinedDatabaseURL: url)
        for i in 0..<200 { #expect(c.details(for: "wd:Q\(i)")?.summary == "s\(i)") }
        var n = 0
        c.forEachRecord { _, _ in n += 1 }
        #expect(n == 200 && c.count == 200)
        #expect(try Data(contentsOf: url) == before, "file bytes unchanged")
        #expect(try FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date == modified, "modification date unchanged")
        #expect(try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted() == listing, "no -wal/-shm/-journal files appear")
    }

    @Test(arguments: ["1", "3", "0", "", "two", "2.0"])
    func aSchemaOtherThan2Throws(_ schema: String) throws {
        let url = try Self.makeDB([Row(id: "wd:Q1", json: Self.record())], schema: schema)
        do { _ = try SQLiteDetailsStore(combinedDatabaseAt: url); Issue.record("schema '\(schema)' must throw") }
        catch DetailsError.unsupportedSchema(let found) { #expect(found == schema) }
        catch { Issue.record("wrong error \(error)") }
    }

    @Test func aMissingSchemaRowThrowsUnsupportedSchemaWithNil() throws {
        let url = try Self.makeDB([], schema: nil)
        do { _ = try DetailsCatalog(combinedDatabaseURL: url); Issue.record("must throw") }
        catch DetailsError.unsupportedSchema(let found) { #expect(found == nil) }
        catch { Issue.record("wrong error \(error)") }
    }

    @Test func missingFilesGarbageAndMissingTablesAreUnreadable() throws {
        func expectUnreadable(_ url: URL, _ label: String) {
            do { _ = try DetailsCatalog(combinedDatabaseURL: url); Issue.record("\(label) must throw") }
            catch { #expect(error as? DetailsError == .unreadable, "\(label): \(error)") }
        }
        expectUnreadable(FileManager.default.temporaryDirectory.appendingPathComponent("nope-\(UUID().uuidString).sqlite"), "missing file")
        let garbage = FileManager.default.temporaryDirectory.appendingPathComponent("garbage-\(UUID().uuidString).sqlite")
        try Data("this is not a database at all, just text".utf8).write(to: garbage)
        expectUnreadable(garbage, "garbage")
        let empty = FileManager.default.temporaryDirectory.appendingPathComponent("empty-\(UUID().uuidString).sqlite")
        try Data().write(to: empty)
        expectUnreadable(empty, "empty file")
        expectUnreadable(try Self.makeDB([], meta: false), "no meta table")
        expectUnreadable(try Self.makeDB([], detailsTable: false), "no details table")
        expectUnreadable(try Self.makeDB([Row(id: "wd:Q1", json: Self.record())], idColumn: "id"), "details table with the old id column")
    }

    // MARK: The old path stays

    @Test func theOldPathStillAcceptsSchema1AndRejectsTheCombinedFile() throws {
        let old = try DetailsSQLiteTests.makeDB([DetailsSQLiteTests.Row(id: "wd:Q1", json: Self.record(summary: "old"))])
        #expect(try DetailsCatalog(sqliteURL: old).details(for: "wd:Q1")?.summary == "old")
        let combined = try Self.makeDB([Row(id: "wd:Q1", json: Self.record())])
        do { _ = try DetailsCatalog(sqliteURL: combined); Issue.record("the old path must not accept schema 2") }
        catch DetailsError.unsupportedSchema(let found) { #expect(found == "2") }
        catch { Issue.record("wrong error \(error)") }
        // And the combined path does not accept the old file.
        do { _ = try DetailsCatalog(combinedDatabaseURL: old); Issue.record("the combined path must not accept schema 1") }
        catch DetailsError.unsupportedSchema(let found) { #expect(found == "1") }
        catch { Issue.record("wrong error \(error)") }
    }

    // MARK: Real files

    static let combinedURL = DetailsDataTests.packageRoot.appendingPathComponent("Scripts/build/roampass.sqlite")

    private static func realCombined() throws -> DetailsCatalog {
        guard FileManager.default.fileExists(atPath: combinedURL.path) else {
            throw NSError(domain: "combined", code: 1, userInfo: [NSLocalizedDescriptionKey: "\(combinedURL.path) is missing: run python3 Scripts/catalog_db.py build"])
        }
        return try DetailsCatalog(combinedDatabaseURL: combinedURL)
    }

    @Test func theRealCombinedDatabaseHas22839DetailsRecords() throws {
        let c = try Self.realCombined()
        var n = 0
        c.forEachRecord { _, _ in n += 1 }
        #expect(c.count == 22_839 && n == 22_839, "count \(c.count), iterated \(n)")
        // Retired places carry no record: the archived Stone Bridge (wd:Q12367079) has none, in the combined file as in details.sqlite.
        #expect(c.details(for: "wd:Q12367079") == nil)
        var ids = Set<String>()
        c.forEachRecord { id, _ in ids.insert(id) }
        #expect(!ids.contains("wd:Q12367079") && ids.count == 22_839)
    }

    @Test func everyRecordDecodesToTheSameDetailsAsTheOldDetailsSQLite() throws {
        let new = try Self.realCombined()
        let old = try DetailsCatalog(sqliteURL: DetailsDataTests.sqliteURL)
        #expect(new.count == old.count)
        var oldRecords: [String: PlaceDetails?] = [:]
        old.forEachRecord { id, d in oldRecords[id] = .some(d) }
        var newNonNil = 0, newNil = 0
        var newIDs = Set<String>(), mismatched: [String] = [], nilOnOneSide: [String] = []
        new.forEachRecord { id, d in
            newIDs.insert(id)
            if d == nil { newNil += 1 } else { newNonNil += 1 }
            guard let expected = oldRecords[id] else { mismatched.append("\(id): not in the old file"); return }
            if (d == nil) != (expected == nil) { nilOnOneSide.append(id) } else if d != expected { mismatched.append(id) }
            if new.details(for: id) != d { mismatched.append("\(id): lookup differs from iteration") }
        }
        let oldNonNil = oldRecords.values.filter { $0 != nil }.count
        #expect(oldNonNil == 22_839 && oldRecords.count == 22_839, "old file: \(oldNonNil) decoded of \(oldRecords.count)")
        #expect(newNonNil == 22_839 && newNil == 0, "combined file: \(newNonNil) decoded, \(newNil) malformed")
        #expect(newIDs == Set(oldRecords.keys), "id sets differ: \(newIDs.symmetricDifference(Set(oldRecords.keys)).prefix(5))")
        #expect(mismatched.isEmpty, "records differing (\(mismatched.count)): \(mismatched.prefix(5))")
        #expect(nilOnOneSide.isEmpty, "malformed on one side only: \(nilOnOneSide.prefix(5))")
    }

    @Test func lookupsAgreeWithTheOldFileForLiveIDsAliasesAndUnknownIDs() throws {
        let new = try Self.realCombined()
        let old = try DetailsCatalog(sqliteURL: DetailsDataTests.sqliteURL)
        let catalog = try CatalogDataTests.load()
        // The app looks details up by the place id as it is, never through an alias; the combined file must answer identically
        // for every catalog place, for dropped alias ids and for the kept ids they point to.
        var ids = catalog.places.map(\.id)
        ids += catalog.aliases.keys
        ids += catalog.aliases.values
        ids += ["", "wd:Q0", "tsp:does-not-exist", "osm:1", "WD:Q351"]
        var differing: [String] = []
        for id in ids where new.details(for: id) != old.details(for: id) { differing.append(id) }
        #expect(differing.isEmpty, "ids answered differently (\(differing.count)): \(differing.prefix(5))")
        #expect(new.details(for: "tsp:does-not-exist") == nil && new.details(for: "") == nil)
        #expect(new.details(for: "wd:Q351") != nil, "Yellowstone has details")
        // Check-in areas, the other consumer, come out the same.
        let live = catalog.places.filter { !$0.retired }.map(\.id)
        let newTable = CheckInAreas.table(from: new, placeIDs: live)
        #expect(!newTable.isEmpty && newTable.count >= 9_000, "areas: \(newTable.count)")
        #expect(newTable == CheckInAreas.table(from: old, placeIDs: live))
    }

    @Test func theRealCombinedDatabaseIsNeverModifiedByReading() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("combined-copy-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        _ = try Self.realCombined()   // fails with the build hint when the file is missing
        let copy = dir.appendingPathComponent("roampass.sqlite")
        try FileManager.default.copyItem(at: Self.combinedURL, to: copy)
        // Scripts/build/roampass.sqlite is journal_mode=delete (checked with PRAGMA journal_mode), where a read writes nothing anyway.
        // So the copy is converted to WAL first: only then does a non-immutable or read-write open create -wal/-shm files.
        try Self.convertToWAL(copy)
        let before = try Data(contentsOf: copy)
        let modified = try FileManager.default.attributesOfItem(atPath: copy.path)[.modificationDate] as? Date
        let listing = try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
        #expect(listing == ["roampass.sqlite"])
        let c = try DetailsCatalog(combinedDatabaseURL: copy)
        var n = 0
        c.forEachRecord { _, _ in n += 1 }
        _ = c.details(for: "wd:Q351")
        #expect(n == 22_839)
        #expect(try Data(contentsOf: copy) == before, "file bytes unchanged")
        #expect(try FileManager.default.attributesOfItem(atPath: copy.path)[.modificationDate] as? Date == modified, "modification date unchanged")
        #expect(try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted() == listing, "no -wal/-shm/-journal files appear")
    }
}
