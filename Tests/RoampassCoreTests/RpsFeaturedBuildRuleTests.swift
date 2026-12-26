import Testing
import Foundation
import SQLite3

// The build-step rule of `places.rps_featured` (owner decision 2026-12-23): `Scripts/catalog_db.py` `refresh_rps_featured` sets 1 exactly when
// the best `rps` score of the place, over ALL its rows (any of the four contexts), is >= 7.0 (inclusive); a place with no rows is 0.
// The test builds a tiny temporary database, runs the real Python function on it and reads the flag back with the sqlite3 C API.

struct RpsFeaturedBuildRuleTests {
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func exec(_ db: OpaquePointer?, _ sql: String) throws {
        var err: UnsafeMutablePointer<CChar>?
        guard sqlite3_exec(db, sql, nil, nil, &err) == SQLITE_OK else {
            let m = err.map { String(cString: $0) } ?? "?"
            sqlite3_free(err)
            throw NSError(domain: "sql", code: 1, userInfo: [NSLocalizedDescriptionKey: m])
        }
    }

    /// (place id, [(scope, country, grp, score)]); every place starts with a WRONG flag so the refresh must correct it both ways.
    private static let cases: [(id: String, rows: [(Int, String, String, Double)], expected: Int)] = [
        ("below", [(0, "", "", 6.99)], 0),
        ("exact", [(0, "", "", 7.0)], 1),
        ("above", [(0, "", "", 7.01)], 1),
        ("onlyCountry", [(0, "", "", 4.0), (1, "FR", "", 7.0)], 1),
        ("onlyInterest", [(2, "", "castles", 7.5)], 1),
        ("onlyCountryInterest", [(0, "", "", 2.0), (3, "US", "castles", 9.0)], 1),
        ("allBelow", [(0, "", "", 6.9), (1, "FR", "", 6.99), (2, "", "castles", 6.5), (3, "US", "castles", 6.999)], 0),
        ("zeroScore", [(0, "", "", 0.0)], 0),
        ("noRows", [], 0),
    ]

    @Test func theRefreshSetsTheFlagFromTheBestScoreOverEveryContextInclusively() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("rpsrule-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("t.sqlite")
        var db: OpaquePointer?
        try #require(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK)
        try exec(db, """
        CREATE TABLE places(id TEXT PRIMARY KEY, rps_featured INTEGER NOT NULL DEFAULT 0) WITHOUT ROWID;
        CREATE TABLE rps(scope INTEGER NOT NULL, country TEXT NOT NULL, grp TEXT NOT NULL, place_id TEXT NOT NULL, score REAL NOT NULL,
          PRIMARY KEY (scope, country, grp, score DESC, place_id)) WITHOUT ROWID;
        """)
        for c in Self.cases {
            try exec(db, "INSERT INTO places VALUES('\(c.id)', \(c.expected == 1 ? 0 : 1))")   // the opposite of the expected flag
            for r in c.rows { try exec(db, "INSERT INTO rps VALUES(\(r.0), '\(r.1)', '\(r.2)', '\(c.id)', \(r.3))") }
        }
        sqlite3_close(db)

        let script = "import sys, sqlite3; sys.path.insert(0, sys.argv[1]); import catalog_db; c = sqlite3.connect(sys.argv[2]); " +
            "catalog_db.refresh_rps_featured(c); c.commit(); c.close(); print(catalog_db.RPS_PROGRESS_THRESHOLD)"
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        p.arguments = ["python3", "-I", "-c", script, Self.root.appendingPathComponent("Scripts").path, dbURL.path]
        let out = Pipe(), err = Pipe()
        p.standardOutput = out
        p.standardError = err
        try p.run()
        let outData = out.fileHandleForReading.readDataToEndOfFile()
        let errData = err.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        try #require(p.terminationStatus == 0, "python failed: \(String(decoding: errData, as: UTF8.self))")
        #expect(String(decoding: outData, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines) == "7.0", "the threshold constant")

        var read: OpaquePointer?
        try #require(sqlite3_open_v2(dbURL.path, &read, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { sqlite3_close(read) }
        var stmt: OpaquePointer?
        try #require(sqlite3_prepare_v2(read, "SELECT id, rps_featured FROM places", -1, &stmt, nil) == SQLITE_OK)
        defer { sqlite3_finalize(stmt) }
        var got: [String: Int32] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW { got[String(cString: sqlite3_column_text(stmt, 0))] = sqlite3_column_int(stmt, 1) }
        #expect(got.count == Self.cases.count)
        for c in Self.cases { #expect(got[c.id] == Int32(c.expected), "\(c.id): flag \(String(describing: got[c.id])), expected \(c.expected)") }
    }
}
