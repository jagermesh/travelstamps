import Testing
import Foundation
import SQLite3
@testable import RoampassCore

// Details move from a 15 MB JSON decoded at startup to a read-only bundled SQLite file queried per place.
// Contract (agreed with the catalog agent's builder), schema version 1:
//   CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID;   rows schema="1", count="<rows>", built="<ISO date>"
//   CREATE TABLE details(id TEXT PRIMARY KEY, json TEXT NOT NULL) WITHOUT ROWID;  json = one PlaceDetails object (today's record shape)
// Assumed Core API (DetailsCatalog stays a Sendable struct; `decode(from:)` and `init(records:)` are kept):
//   DetailsCatalog.init(sqliteURL: URL) throws          // read-only + immutable open; checks meta.schema == "1"; no row is read or validated
//   DetailsCatalog.count: Int                            // number of details rows (for a JSON/in-memory catalog: the record count)
//   DetailsCatalog.details(for:) -> PlaceDetails?        // nil for a missing id or a malformed json row; never throws or crashes;
//                                                        // rule violations are NOT checked at lookup any more (test-time scan)
//   DetailsCatalog.forEachRecord(_ body: (String, PlaceDetails?) -> Void)   // every row once; nil details for a malformed row
//   DetailsCatalog.violation(in: PlaceDetails) -> String?  // was private; now internal/public so the data tests can scan every row
//   DetailsError gains `.unsupportedSchema(found: String?)` (meta.schema missing or not "1") and `.unreadable` (missing, not a
//   database, or no `details`/`meta` table); `.invalid(id:reason:)` stays for `decode(from:)`.
struct DetailsSQLiteTests {
    // MARK: SQLite fixture builder (C API, test-only)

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

    /// Builds a database file in a fresh temp directory and returns its URL. `schema`/`count` nil omit the meta row.
    static func makeDB(_ rows: [Row], schema: String? = "1", count: Int? = nil, meta: Bool = true, detailsTable: Bool = true) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("details-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("details.sqlite")
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK else { throw NSError(domain: "sqlite", code: 2) }
        defer { sqlite3_close(db) }
        if meta {
            try exec(db, "CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID;")
            if let schema { try exec(db, "INSERT INTO meta VALUES('schema','\(schema)');") }
            try exec(db, "INSERT INTO meta VALUES('count','\(count ?? rows.count)');")
            try exec(db, "INSERT INTO meta VALUES('built','2026-12-15');")
        }
        if detailsTable {
            try exec(db, "CREATE TABLE details(id TEXT PRIMARY KEY, json TEXT NOT NULL) WITHOUT ROWID;")
            try exec(db, "BEGIN;")
            var stmt: OpaquePointer?
            sqlite3_prepare_v2(db, "INSERT INTO details(id, json) VALUES(?1, ?2);", -1, &stmt, nil)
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

    static func record(summary: String? = "A place.", extra: String = "") -> String {
        let s = summary.map { "\"summary\":\(jsonString($0)),\"inceptionYear\":1900," } ?? ""
        return "{\(s)\(extra)\"sources\":[\(DetailsFixtures.wiki)]}"
    }
    static func jsonString(_ s: String) -> String {
        String(data: try! JSONSerialization.data(withJSONObject: [s]), encoding: .utf8)!.dropFirst().dropLast().description
    }

    private func catalog(_ rows: [Row]) throws -> DetailsCatalog { try DetailsCatalog(sqliteURL: Self.makeDB(rows)) }

    // MARK: Lookup

    @Test func aRowIsReturnedAsTheSameRecordTheJSONPathDecodes() throws {
        let json = Self.record(summary: "Full text.", extra: "\"website\":\"https://example.org\",\"areaSquareKm\":12.5,")
        let c = try catalog([Row(id: "wd:Q1", json: json)])
        let fromJSON = try DetailsCatalog.decode(from: Data("{\"details\":{\"wd:Q1\":\(json)}}".utf8)).details(for: "wd:Q1")
        let got = try #require(c.details(for: "wd:Q1"))
        #expect(got == fromJSON && got.summary == "Full text." && got.website == "https://example.org" && got.areaSquareKm == 12.5)
        #expect(c.count == 1)
    }

    @Test func aMissingIDReturnsNilAndAnEmptyDatabaseIsValid() throws {
        let c = try catalog([Row(id: "wd:Q1", json: Self.record())])
        #expect(c.details(for: "wd:Q2") == nil && c.details(for: "") == nil && c.details(for: "WD:Q1") == nil)
        let empty = try catalog([])
        #expect(empty.count == 0 && empty.details(for: "wd:Q1") == nil)
    }

    @Test(arguments: ["{not json", "", "[]", "null", "42", "{\"summary\":5,\"sources\":[]}", "{\"sources\":\"x\"}", "{\"inceptionYear\":\"1900\",\"sources\":[]}"])
    func aMalformedRowReturnsNilWithoutThrowingOrAffectingOthers(_ bad: String) throws {
        let c = try catalog([Row(id: "wd:Q1", json: bad), Row(id: "wd:Q2", json: Self.record())])
        #expect(c.details(for: "wd:Q1") == nil, "json '\(bad)'")
        #expect(c.details(for: "wd:Q2")?.summary == "A place.")
        #expect(c.count == 2)
    }

    @Test func ruleViolationsAreNotCheckedAtLookupAnyMore() throws {
        // The rules (URLs, years, summary needs a licensed source...) are enforced by the data tests over every row instead.
        let c = try catalog([Row(id: "wd:Q1", json: "{\"website\":\"ftp://x\",\"inceptionYear\":5,\"sources\":[]}")])
        let d = try #require(c.details(for: "wd:Q1"))
        #expect(d.website == "ftp://x" && DetailsCatalog.violation(in: d) != nil)
    }

    @Test func unusualIDsAreSafeParametersNotSQL() throws {
        let evil = "wd:Q1'; DROP TABLE details;--"
        let c = try catalog([Row(id: evil, json: Self.record(summary: "evil")), Row(id: "wd:Q2", json: Self.record()), Row(id: "ü漢字🙂", json: Self.record(summary: "uni"))])
        #expect(c.details(for: evil)?.summary == "evil" && c.details(for: "ü漢字🙂")?.summary == "uni")
        #expect(c.details(for: "wd:Q1") == nil && c.details(for: "wd:Q2") != nil && c.count == 3, "the table is intact")
        #expect(c.details(for: "wd:Q2' OR '1'='1") == nil)
    }

    @Test func aLongSummaryRoundTripsWithoutTruncation() throws {
        let long = String(repeating: "Wikipedia lead sentence number one. ", count: 120) + "End of text 🙂."
        let c = try catalog([Row(id: "wd:Q1", json: Self.record(summary: long))])
        #expect(c.details(for: "wd:Q1")?.summary == long && long.count > 4_000)
    }

    @Test func forEachRecordVisitsEveryRowOnceAndFlagsMalformedOnes() throws {
        let rows = (0..<50).map { Row(id: "wd:Q\($0)", json: $0 % 10 == 3 ? "{bad" : Self.record(summary: "s\($0)")) }
        let c = try catalog(rows)
        var seen: [String: PlaceDetails?] = [:]
        c.forEachRecord { id, d in seen[id] = .some(d) }
        #expect(seen.count == 50 && c.count == 50)
        #expect(seen.filter { $0.value == nil }.count == 5)
        #expect(seen["wd:Q7"]??.summary == "s7")
    }

    // MARK: Open

    @Test func theDatabaseIsOpenedReadOnlyAndNeverModified() throws {
        let url = try Self.makeDB((0..<200).map { Row(id: "wd:Q\($0)", json: Self.record(summary: "s\($0)")) })
        let before = try Data(contentsOf: url)
        let dir = url.deletingLastPathComponent()
        let listing = try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
        let c = try DetailsCatalog(sqliteURL: url)
        for i in 0..<200 { _ = c.details(for: "wd:Q\(i)") }
        c.forEachRecord { _, _ in }
        #expect(try Data(contentsOf: url) == before, "file bytes unchanged")
        #expect(try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted() == listing, "no -wal/-shm/-journal files appear")
        // A read-only file (permissions) still opens, because the open is read-only and immutable.
        try FileManager.default.setAttributes([.posixPermissions: 0o444], ofItemAtPath: url.path)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: dir.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: dir.path) }
        #expect(try DetailsCatalog(sqliteURL: url).details(for: "wd:Q5")?.summary == "s5")
    }

    @Test(arguments: ["2", "0", "", "one", "1.0"])
    func anUnsupportedSchemaThrows(_ schema: String) throws {
        let url = try Self.makeDB([Row(id: "wd:Q1", json: Self.record())], schema: schema)
        do { _ = try DetailsCatalog(sqliteURL: url); Issue.record("schema '\(schema)' must throw") }
        catch { if case DetailsError.unsupportedSchema = error {} else { Issue.record("wrong error \(error)") } }
    }

    @Test func aMissingSchemaRowThrowsUnsupportedSchema() throws {
        let url = try Self.makeDB([], schema: nil)
        do { _ = try DetailsCatalog(sqliteURL: url); Issue.record("must throw") }
        catch { if case DetailsError.unsupportedSchema(let found) = error { #expect(found == nil) } else { Issue.record("wrong error \(error)") } }
    }

    @Test func missingFilesGarbageAndMissingTablesAreUnreadable() throws {
        func expectUnreadable(_ url: URL, _ label: String) {
            do { _ = try DetailsCatalog(sqliteURL: url); Issue.record("\(label) must throw") }
            catch { #expect(error is DetailsError, "\(label): \(error)") }
        }
        expectUnreadable(FileManager.default.temporaryDirectory.appendingPathComponent("nope-\(UUID().uuidString).sqlite"), "missing file")
        let garbage = FileManager.default.temporaryDirectory.appendingPathComponent("garbage-\(UUID().uuidString).sqlite")
        try Data("this is not a database at all, just text".utf8).write(to: garbage)
        expectUnreadable(garbage, "garbage")
        expectUnreadable(try Self.makeDB([], meta: false), "no meta table")
        expectUnreadable(try Self.makeDB([], detailsTable: false), "no details table")
        let emptyFile = FileManager.default.temporaryDirectory.appendingPathComponent("empty-\(UUID().uuidString).sqlite")
        try Data().write(to: emptyFile)
        expectUnreadable(emptyFile, "empty file")
    }

    @Test func openingDoesNotReadOrValidateTheRows() throws {
        // Every row is malformed: init still succeeds (no file-wide decode), lookups return nil.
        let rows = (0..<500).map { Row(id: "wd:Q\($0)", json: "{broken") }
        let c = try catalog(rows)
        #expect(c.count == 500 && c.details(for: "wd:Q3") == nil)
    }

    private static func cpuMilliseconds(_ body: () throws -> Void) rethrows -> Double {
        func now() -> Double { var t = timespec(); clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t); return Double(t.tv_sec) * 1000 + Double(t.tv_nsec) / 1e6 }
        let s = now(); try body(); return now() - s
    }

    @Test func openingIsMuchCheaperThanReadingAllRows() throws {
        let filler = String(repeating: "Sentence of lead text. ", count: 25)
        let url = try Self.makeDB((0..<20_000).map { Row(id: "wd:Q\($0)", json: Self.record(summary: filler + "\($0)")) })
        var open = Double.infinity
        for _ in 0..<5 { open = min(open, try Self.cpuMilliseconds { _ = try DetailsCatalog(sqliteURL: url) }) }
        let c = try DetailsCatalog(sqliteURL: url)
        let scan = Self.cpuMilliseconds { var n = 0; c.forEachRecord { _, _ in n += 1 }; #expect(n == 20_000) }
        #expect(open * 20 < scan, "open \(open) ms vs a full scan \(scan) ms (relative: init must not read the rows)")
        // A single lookup is also far cheaper than the scan.
        var one = Double.infinity
        for i in 0..<50 { one = min(one, Self.cpuMilliseconds { _ = c.details(for: "wd:Q\(i * 397)") }) }
        #expect(one * 200 < scan, "lookup \(one) ms vs scan \(scan) ms")
    }

    // MARK: Concurrency

    @Test func concurrentLookupsFromSeveralTasksAreSafeAndCorrect() async throws {
        let rows = (0..<300).map { Row(id: "wd:Q\($0)", json: Self.record(summary: "s\($0)")) }
        let c = try catalog(rows)
        let wrong = await withTaskGroup(of: Int.self) { group in
            for worker in 0..<8 {
                group.addTask {
                    var bad = 0
                    for round in 0..<400 {
                        let i = (worker * 37 + round * 11) % 320   // some ids past 299 are missing on purpose
                        let d = c.details(for: "wd:Q\(i)")
                        if i < 300 ? d?.summary != "s\(i)" : d != nil { bad += 1 }
                    }
                    return bad
                }
            }
            return await group.reduce(0, +)
        }
        #expect(wrong == 0)
    }

    @Test func aCatalogCanBeSharedAcrossThreadsAsSendable() async throws {
        let c = try catalog([Row(id: "wd:Q1", json: Self.record(summary: "x"))])
        let s = await Task.detached { c.details(for: "wd:Q1")?.summary }.value
        #expect(s == "x")
    }

    // MARK: Existing constructors stay

    @Test func jsonDecodeAndInMemoryRecordsStillWork() throws {
        let json = try DetailsCatalog.decode(from: DetailsFixtures.data("\"inceptionYear\":1900"))
        #expect(json.details(for: "wd:Q1")?.inceptionYear == 1900 && json.count == 1)
        let mem = DetailsCatalog(records: ["wd:Q9": try DetailsFixtures.record("\"inceptionYear\":1950")])
        #expect(mem.details(for: "wd:Q9")?.inceptionYear == 1950 && mem.count == 1 && DetailsCatalog(records: [:]).count == 0)
    }

    // MARK: Real bundled details.sqlite (red until the catalog agent produces it)

    static let sqliteURL = DetailsDataTests.sqliteURL

    @Test func theBundledFileOpensWithSchema1AndMetaMatchesTheRows() throws {
        let c = try DetailsCatalog(sqliteURL: Self.sqliteURL)
        var db: OpaquePointer?
        try #require(sqlite3_open_v2(Self.sqliteURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { sqlite3_close(db) }
        func meta(_ key: String) -> String? {
            var stmt: OpaquePointer?
            sqlite3_prepare_v2(db, "SELECT value FROM meta WHERE key='\(key)'", -1, &stmt, nil)
            defer { sqlite3_finalize(stmt) }
            return sqlite3_step(stmt) == SQLITE_ROW ? String(cString: sqlite3_column_text(stmt, 0)) : nil
        }
        #expect(meta("schema") == "1" && meta("count") == "\(c.count)", "meta: schema \(String(describing: meta("schema"))) count \(String(describing: meta("count"))) vs rows \(c.count)")
        #expect(meta("built")?.count ?? 0 >= 10, "built is an ISO date")
    }

    /// Invariants of the sqlite itself (details.json is no longer read). Measured: 20,244 rows, every id a live catalog place.
    @Test func theRowsAreConsistentAndAllBelongToTheCatalog() throws {
        let c = try DetailsCatalog(sqliteURL: Self.sqliteURL)
        let catalog = try CatalogDataTests.load()
        var ids: [String] = [], malformed: [String] = []
        c.forEachRecord { id, d in ids.append(id); if d == nil { malformed.append(id) } }
        #expect(ids.count == c.count && Set(ids).count == ids.count, "rows \(ids.count), count \(c.count)")
        #expect(c.count >= 20_000, "rows: \(c.count)")
        #expect(malformed.isEmpty, "malformed rows (\(malformed.count)): \(malformed.prefix(5))")
        let aliasTargets = Set(catalog.aliases.values)
        let unknown = ids.filter { id in
            guard let p = catalog.place(id: id), !p.retired, p.id == id else { return !aliasTargets.contains(id) }
            return false
        }
        #expect(unknown.isEmpty, "ids that are neither live catalog places nor alias targets (\(unknown.count)): \(unknown.prefix(5))")
    }

    @Test func nothingInTheAppSourcesReadsTheOldDetailsJSON() throws {
        // Scripts/ is not scanned: the builders legitimately read details.json as their input.
        let root = DetailsDataTests.packageRoot.appendingPathComponent("Roampass")
        let files = try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil))
        var offenders: [String] = []
        for case let url as URL in files where url.pathExtension == "swift" {
            if let text = try? String(contentsOf: url, encoding: .utf8), text.contains("details.json") || text.contains("\"details\", withExtension: \"json\"") {
                offenders.append(url.lastPathComponent)
            }
        }
        #expect(offenders.isEmpty, "app sources still referring to details.json: \(offenders)")
    }

    @Test func everyRowSatisfiesTheDataRules() throws {
        let c = try DetailsCatalog(sqliteURL: Self.sqliteURL)
        var bad: [String] = []
        c.forEachRecord { id, d in
            guard let d else { bad.append("\(id): malformed json"); return }
            if let reason = DetailsCatalog.violation(in: d) { bad.append("\(id): \(reason)") }
        }
        #expect(bad.isEmpty, "rule violations (\(bad.count)): \(bad.prefix(8))")
    }

    @Test func summariesAreNoLongerCutAt450() throws {
        let c = try DetailsCatalog(sqliteURL: Self.sqliteURL)
        var lengths: [Int] = []
        c.forEachRecord { _, d in if let s = d?.summary, !s.isEmpty { lengths.append(s.count) } }
        let longer = lengths.filter { $0 > 450 }.count
        // Measured: 18,100 summaries, 8,325 above 450 characters (the old capped file had 3,955), longest 1,359.
        #expect(lengths.count >= 18_000, "summaries: \(lengths.count)")
        #expect(longer >= 8_000, "summaries longer than 450 characters: \(longer)")
        #expect((lengths.max() ?? 0) > 899, "longest summary: \(lengths.max() ?? 0)")
    }

    @Test func noSummaryEndsMidSentence() throws {
        // Measured: every one of the 18,100 summaries ends with . ! or ? (after optional closing quotes/brackets).
        let closers = CharacterSet(charactersIn: "\"')]”’»")
        let c = try DetailsCatalog(sqliteURL: Self.sqliteURL)
        var bad: [String] = []
        c.forEachRecord { id, d in
            guard let s = d?.summary else { return }
            var scalars = Array(s.trimmingCharacters(in: .whitespacesAndNewlines).unicodeScalars)
            while let l = scalars.last, closers.contains(l) { scalars.removeLast() }
            if let l = scalars.last, !".!?".unicodeScalars.contains(l) { bad.append(id) }
        }
        #expect(bad.isEmpty, "summaries without a sentence end (\(bad.count)): \(bad.prefix(8))")
    }
}
