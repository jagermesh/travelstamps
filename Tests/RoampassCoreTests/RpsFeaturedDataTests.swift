import Testing
import Foundation
import SQLite3
@testable import RoampassCore

// Owner decisions 2026-12-23: `rps_featured` = best RPS over all rows of the place in table `rps` (any of the four contexts) >=
// `rps_progress_threshold` = 7 (inclusive), computed by Scripts/build_app_db.py and stored as NOT NULL 0/1 column of `places`;
// Core reads it into `Place.isFeatured`. The legacy `feat` column, JSON key and meta/oldFeaturedCount are gone.
// Every expected value here is derived independently from the `rps` table through the sqlite3 C API, never from Core.

private let bundledDB = RepoPaths.bundledDatabase
private let threshold = 7.0

private struct SQLError: Error { let message: String }

/// Runs a read-only query on `url` and hands every row to `row`.
private func query(_ url: URL, _ sql: String, _ row: (OpaquePointer) -> Void) throws {
    var db: OpaquePointer?
    guard sqlite3_open_v2("file:\(url.path)?mode=ro&immutable=1", &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI, nil) == SQLITE_OK else {
        throw SQLError(message: "open")
    }
    defer { sqlite3_close(db) }
    var stmt: OpaquePointer?
    guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let s = stmt else {
        throw SQLError(message: String(cString: sqlite3_errmsg(db)))
    }
    defer { sqlite3_finalize(s) }
    while sqlite3_step(s) == SQLITE_ROW { row(s) }
}

private func text(_ s: OpaquePointer, _ i: Int32) -> String { sqlite3_column_text(s, i).map { String(cString: $0) } ?? "" }

/// place id -> best score over all its `rps` rows.
private func bestScores(_ url: URL) throws -> [String: Double] {
    var out: [String: Double] = [:]
    try query(url, "SELECT place_id, MAX(score) FROM rps GROUP BY place_id") { out[text($0, 0)] = sqlite3_column_double($0, 1) }
    return out
}

struct RpsFeaturedBundledDataTests {
    @Test func theLegacyFeatColumnAndMetaCountAreGone() throws {
        var columns: [String: (type: String, notNull: Bool)] = [:]
        try query(bundledDB, "PRAGMA table_info(places)") { columns[text($0, 1)] = (text($0, 2), sqlite3_column_int($0, 3) == 1) }
        #expect(columns["feat"] == nil)
        #expect(columns["rps_featured"] != nil, "places.rps_featured must exist")
        #expect(columns["rps_featured"]?.notNull == true, "rps_featured is NOT NULL")
        var meta: [String] = []
        try query(bundledDB, "SELECT key FROM meta") { meta.append(text($0, 0)) }
        #expect(!meta.contains("oldFeaturedCount"))
    }

    @Test func rpsFeaturedIsZeroOrOneAndMatchesTheBestScoreForEveryPlace() throws {
        let best = try bestScores(bundledDB)
        var rows = 0
        var wrong: [String] = []
        var bad: [String] = []
        try query(bundledDB, "SELECT id, rps_featured FROM places") { s in
            rows += 1
            let id = text(s, 0)
            let stored = sqlite3_column_type(s, 1) == SQLITE_INTEGER ? sqlite3_column_int(s, 1) : -1
            if stored != 0 && stored != 1 { bad.append(id); return }
            if (stored == 1) != ((best[id] ?? -1) >= threshold) { wrong.append(id) }
        }
        #expect(rows > 1000)
        #expect(bad.isEmpty, "not NULL / 0 / 1: \(bad.prefix(5))")
        #expect(wrong.isEmpty, "rps_featured disagrees with best score >= 7 for \(wrong.count) places, e.g. \(wrong.prefix(5))")
    }

    @Test func aPlaceWithoutRpsRowsIsNotFeatured() throws {
        var featuredWithoutRows: [String] = []
        try query(bundledDB, "SELECT id FROM places WHERE rps_featured = 1 AND id NOT IN (SELECT place_id FROM rps)") {
            featuredWithoutRows.append(text($0, 0))
        }
        #expect(featuredWithoutRows.isEmpty, "\(featuredWithoutRows.prefix(5))")
    }

    @Test func coreReadsTheColumnIntoIsFeatured() throws {
        let catalog = try Catalog(databaseAt: bundledDB)
        let best = try bestScores(bundledDB)
        let wrong = catalog.places.filter { $0.isFeatured != ((best[$0.id] ?? -1) >= threshold) }.map(\.id)
        #expect(wrong.isEmpty, "\(wrong.prefix(5))")
        let featured = catalog.places.filter(\.isFeatured).count
        #expect(featured > 0 && featured < catalog.places.count, "the flag must actually split the catalog")
    }

    @Test func aPlaceWhoseOnlyHighScoreIsInANonWorldwideContextIsFeatured() throws {
        // "Any of the four contexts", from the tables alone: places whose worldwide row (scope 0) is below 7 or missing but another
        // context row reaches 7 must carry rps_featured = 1.
        var globalBest: [String: Double] = [:]
        try query(bundledDB, "SELECT place_id, MAX(score) FROM rps WHERE scope = 0 GROUP BY place_id") { globalBest[text($0, 0)] = sqlite3_column_double($0, 1) }
        var otherBest: [String: Double] = [:]
        try query(bundledDB, "SELECT place_id, MAX(score) FROM rps WHERE scope != 0 GROUP BY place_id") { otherBest[text($0, 0)] = sqlite3_column_double($0, 1) }
        let viaOther = otherBest.filter { $0.value >= threshold && (globalBest[$0.key] ?? -1) < threshold }.keys.sorted()
        #expect(!viaOther.isEmpty, "the bundled ratings are expected to contain such places")
        var flags: [String: Int32] = [:]
        try query(bundledDB, "SELECT id, rps_featured FROM places") { flags[text($0, 0)] = sqlite3_column_int($0, 1) }
        let notFlagged = viaOther.filter { flags[$0] != 1 }
        #expect(notFlagged.isEmpty, "\(notFlagged.count) of \(viaOther.count) places reach 7 only outside the worldwide context but are not featured: \(notFlagged.prefix(5))")
    }

    @Test func theThresholdBoundaryOnTheRealDataIsInclusiveAndNothingJustBelowIsFeatured() throws {
        let best = try bestScores(bundledDB)
        let catalog = try Catalog(databaseAt: bundledDB)
        let below = catalog.places.filter { (best[$0.id] ?? -1) < threshold }
        #expect(!below.isEmpty)
        #expect(below.allSatisfy { !$0.isFeatured })
        // Just below: best score in [6.9, 7.0) exists and none of those places is featured.
        let justBelow = catalog.places.filter { (6.9..<threshold).contains(best[$0.id] ?? -1) }
        try #require(!justBelow.isEmpty, "the data is expected to hold places just under the threshold")
        #expect(justBelow.allSatisfy { !$0.isFeatured }, "just below 7: \(justBelow.filter(\.isFeatured).prefix(5).map(\.id))")
        // Inclusive boundary on the real data: a best score of exactly 7.0 is featured.
        let exact = catalog.places.filter { best[$0.id] == threshold }
        try #require(!exact.isEmpty, "the data is expected to hold places at exactly 7.0")
        #expect(exact.allSatisfy { $0.isFeatured }, "exactly 7.00 qualifies (\(exact.count) such places)")
    }

    // The independent progress-denominator check (tables only: places / place_country / place_interest / rps) lives in
    // FeaturedCategoriesRealDataTests.theGlobalDenominatorIsTheFeaturedPlacesOfAnyCategoryDerivedFromTheTables; the copy that was here used Core's
    // own parsing (`Place.hasKindCategory`, `interests`), so it is removed rather than duplicated.

    @Test func popularFollowsTheWorldwideScoreOnTheRealCatalog() throws {
        let catalog = try Catalog(databaseAt: bundledDB)
        let got = catalog.popular(in: .global, homeCountry: "US", kind: nil, limit: 60, excluding: [], enabled: Enabled.of())
        #expect(got.count == 60)
        // Non-increasing worldwide scores, all featured, none hidden in Global.
        let scores = got.map { $0.rps?.global ?? -1 }
        #expect(zip(scores, scores.dropFirst()).allSatisfy { $0 >= $1 }, "\(scores.prefix(10))")
        #expect(got.allSatisfy { $0.isFeatured && !$0.retired && !$0.isHidden(in: .global) })
        // The top of the list is the best worldwide score among the places that may be suggested.
        let eligible = catalog.places.filter { !$0.retired && !$0.umbrella && $0.isFeatured && $0.hasKindCategory && !$0.isHidden(in: .global) }
        let bestWorldwide = eligible.compactMap { $0.rps?.global }.max()
        #expect(got.first?.rps?.global == bestWorldwide)
    }

    @Test func catalogJSONCarriesNoFeatKey() throws {
        let data = try Data(contentsOf: RepoPaths.scriptsData("catalog.json"))
        let any = try JSONSerialization.jsonObject(with: data)
        let places: [[String: Any]]
        if let arr = any as? [[String: Any]] { places = arr }
        else if let obj = any as? [String: Any], let arr = obj["places"] as? [[String: Any]] { places = arr }
        else { Issue.record("unexpected catalog.json shape"); return }
        #expect(!places.isEmpty)
        let withFeat = places.filter { $0["feat"] != nil }.compactMap { $0["id"] as? String }
        #expect(withFeat.isEmpty, "\(withFeat.count) places still carry feat, e.g. \(withFeat.prefix(5))")
    }

    @Test func theLegacyFeaturedScriptIsGoneAndNothingCallsIt() throws {
        let scripts = RepoPaths.root.appendingPathComponent("Scripts")
        #expect(!FileManager.default.fileExists(atPath: scripts.appendingPathComponent("apply_featured.py").path))
        let files = try FileManager.default.contentsOfDirectory(atPath: scripts.path).filter { $0.hasSuffix(".py") }
        var callers: [String] = []
        for f in files {
            let src = try String(contentsOf: scripts.appendingPathComponent(f), encoding: .utf8)
            if src.contains("apply_featured") || src.contains("import featured_lib") || src.contains("from featured_lib") { callers.append(f) }
        }
        #expect(callers.isEmpty, "\(callers)")
    }
}

// MARK: - Fixture database: Core reads the stored flag (the threshold itself is applied by Scripts/build_app_db.py)

struct RpsFeaturedFixtureDatabaseTests {
    private struct Row { var id: String; var ord: Int; var rpsFeatured: Int; var aiFeatured: Int?; var aiRating: Double? }

    private func exec(_ db: OpaquePointer?, _ sql: String) throws {
        var err: UnsafeMutablePointer<CChar>?
        guard sqlite3_exec(db, sql, nil, nil, &err) == SQLITE_OK else {
            let m = err.map { String(cString: $0) } ?? "?"
            sqlite3_free(err)
            throw SQLError(message: "\(m): \(sql.prefix(60))")
        }
    }

    /// A schema 2 database whose `places` table has `rps_featured` instead of `feat`.
    private func makeDB(_ rows: [Row], rps: [(Int, String, String, String, Double)] = []) throws -> (URL, URL) {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("rpsfeat-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("roampass.sqlite")
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK else { throw SQLError(message: "create") }
        defer { sqlite3_close(db) }
        try exec(db, """
        PRAGMA journal_mode=OFF;
        CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID;
        CREATE TABLE places(id TEXT PRIMARY KEY, ord INTEGER NOT NULL, name TEXT NOT NULL, name_fold TEXT NOT NULL,
          kind TEXT NOT NULL, subtype TEXT NOT NULL, biome TEXT NOT NULL, lat REAL NOT NULL, lon REAL NOT NULL, pop INTEGER,
          city_region TEXT, city TEXT, country TEXT,
          rps_featured INTEGER NOT NULL, ai_featured INTEGER, ai_rating REAL, ai_confidence REAL, ai_review INTEGER,
          retired INTEGER, umbrella INTEGER, country_only INTEGER, extra TEXT) WITHOUT ROWID;
        CREATE TABLE place_country(place_id TEXT NOT NULL, country TEXT NOT NULL, ord INTEGER NOT NULL, PRIMARY KEY (country, place_id)) WITHOUT ROWID;
        CREATE TABLE place_interest(place_id TEXT NOT NULL, interest TEXT NOT NULL, ord INTEGER NOT NULL, PRIMARY KEY (interest, place_id)) WITHOUT ROWID;
        CREATE TABLE countries(code TEXT PRIMARY KEY, name TEXT NOT NULL, regional_label TEXT NOT NULL, has_national_parks INTEGER NOT NULL) WITHOUT ROWID;
        CREATE TABLE aliases(dropped_id TEXT PRIMARY KEY, kept_id TEXT NOT NULL) WITHOUT ROWID;
        CREATE TABLE rps(scope INTEGER NOT NULL, country TEXT NOT NULL, grp TEXT NOT NULL, place_id TEXT NOT NULL, score REAL NOT NULL,
          PRIMARY KEY (scope, country, grp, score DESC, place_id)) WITHOUT ROWID;
        INSERT INTO meta VALUES('schema','2');
        INSERT INTO countries VALUES('US','United States','State Parks',1);
        """)
        for r in rows {
            try exec(db, """
            INSERT INTO places VALUES('\(r.id)', \(r.ord), 'Place \(r.id)', 'place \(r.id)', 'national', 'x', 'forest', 10, 20, NULL, NULL, NULL, 'US',
              \(r.rpsFeatured), \(r.aiFeatured.map(String.init) ?? "NULL"), \(r.aiRating.map { "\($0)" } ?? "NULL"), NULL, NULL, NULL, NULL, NULL, NULL);
            INSERT INTO place_country VALUES('\(r.id)', 'US', 0);
            """)
        }
        for (scope, country, grp, id, score) in rps {
            try exec(db, "INSERT INTO rps VALUES(\(scope), '\(country)', '\(grp)', '\(id)', \(score))")
        }
        return (url, dir)
    }

    @Test func storedFlagBecomesIsFeaturedAndTheAIColumnsAreIgnored() throws {
        let rows = [Row(id: "yes", ord: 0, rpsFeatured: 1, aiFeatured: 0, aiRating: 1),
                    Row(id: "no", ord: 1, rpsFeatured: 0, aiFeatured: 1, aiRating: 9.9),
                    Row(id: "plain", ord: 2, rpsFeatured: 1, aiFeatured: nil, aiRating: nil)]
        let (url, dir) = try makeDB(rows)
        defer { try? FileManager.default.removeItem(at: dir) }
        let c = try Catalog(databaseAt: url)
        #expect(c.place(id: "yes")?.isFeatured == true)
        #expect(c.place(id: "no")?.isFeatured == false)
        #expect(c.place(id: "plain")?.isFeatured == true)
        #expect(c.place(id: "no")?.aiFeatured == true && c.place(id: "no")?.aiRating == 9.9, "the AI columns stay readable")
    }

    @Test func coreDoesNotRecomputeTheFlagFromTheRpsRows() throws {
        // The database build decides; Core trusts the column (a high score with flag 0 stays not featured, and the reverse).
        let rows = [Row(id: "a", ord: 0, rpsFeatured: 0, aiFeatured: nil, aiRating: nil),
                    Row(id: "b", ord: 1, rpsFeatured: 1, aiFeatured: nil, aiRating: nil)]
        let (url, dir) = try makeDB(rows, rps: [(0, "", "", "a", 9.5), (0, "", "", "b", 3.0)])
        defer { try? FileManager.default.removeItem(at: dir) }
        let c = try Catalog(databaseAt: url)
        #expect(c.place(id: "a")?.isFeatured == false)
        #expect(c.place(id: "b")?.isFeatured == true)
    }

    @Test func notFeaturedPlacesAreOutOfTheProgressTotalUntilVisited() throws {
        let rows = [Row(id: "a", ord: 0, rpsFeatured: 1, aiFeatured: nil, aiRating: nil),
                    Row(id: "b", ord: 1, rpsFeatured: 0, aiFeatured: nil, aiRating: nil)]
        let (url, dir) = try makeDB(rows)
        defer { try? FileManager.default.removeItem(at: dir) }
        let c = try Catalog(databaseAt: url)
        let v = Visit(id: UUID(), placeID: "b", visitedAt: nil, note: "", inscription: "", stampSeed: 0,
                      createdAt: Date(timeIntervalSince1970: 1), updatedAt: Date(timeIntervalSince1970: 1))
        let s = Progress.summary(catalog: c, visits: [v], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of()).total == 1)
        #expect(s.total == 2 && s.visited == 1 && s.extraVisited == 0, "the visited non-featured place joins both sides")
    }
}
