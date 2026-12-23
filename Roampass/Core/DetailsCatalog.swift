import Foundation
import SQLite3

/// A details record that breaks a data rule; the whole catalog is rejected.
public enum DetailsError: Error, Equatable {
    case invalid(id: String, reason: String)
    /// The database `meta` row `schema` is missing (`found` nil) or is not the one the opener expects ("1" for `details.sqlite`, "2" for `roampass.sqlite`).
    case unsupportedSchema(found: String?)
    /// The database file is missing, not a database, or has no `meta` or `details` table.
    case unreadable
}

/// A read-only, immutable connection to the bundled details: the old `details.sqlite` (schema 1: `meta(key, value)` and
/// `details(id, json)`) or the combined `roampass.sqlite` (schema 2: `details(place_id, json)`).
/// The connection is opened with SQLITE_OPEN_FULLMUTEX and every lookup uses its own prepared statement, so concurrent
/// lookups from several threads are safe.
final class SQLiteDetailsStore: @unchecked Sendable {
    private let db: OpaquePointer
    private let idColumn: String
    private let countLock = NSLock()
    private var cachedCount: Int?
    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    /// The old `details.sqlite` (schema 1, column `id`).
    convenience init(url: URL) throws {
        try self.init(url: url, schema: "1", idColumn: "id")
    }

    /// The combined `roampass.sqlite` (schema 2, column `place_id`).
    convenience init(combinedDatabaseAt url: URL) throws {
        try self.init(url: url, schema: "2", idColumn: "place_id")
    }

    private init(url: URL, schema: String, idColumn: String) throws {
        self.idColumn = idColumn
        // Immutable read-only open through a `file:` URI: no journal, WAL or lock files are ever created.
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "?#%")
        guard let encoded = url.path.addingPercentEncoding(withAllowedCharacters: allowed) else { throw DetailsError.unreadable }
        var handle: OpaquePointer?
        let flags = SQLITE_OPEN_READONLY | SQLITE_OPEN_URI | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2("file:\(encoded)?mode=ro&immutable=1", &handle, flags, nil) == SQLITE_OK, let handle else {
            sqlite3_close(handle)
            throw DetailsError.unreadable
        }
        // From here a thrown error runs `deinit`, which closes the handle (closing it here too would be a double close).
        db = handle
        guard let stmt = prepare("SELECT value FROM meta WHERE key = 'schema'") else { throw DetailsError.unreadable }
        defer { sqlite3_finalize(stmt) }
        let found: String?
        switch sqlite3_step(stmt) {
        case SQLITE_ROW: found = sqlite3_column_text(stmt, 0).map { String(cString: $0) }
        case SQLITE_DONE: found = nil
        default: throw DetailsError.unreadable
        }
        guard found == schema else { throw DetailsError.unsupportedSchema(found: found) }
        guard let probe = prepare("SELECT json FROM details WHERE \(idColumn) = ?1") else { throw DetailsError.unreadable }
        sqlite3_finalize(probe)
    }

    deinit { sqlite3_close(db) }

    private func prepare(_ sql: String) -> OpaquePointer? {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { sqlite3_finalize(stmt); return nil }
        return stmt
    }

    private static func decode(_ stmt: OpaquePointer?, column: Int32) -> PlaceDetails? {
        guard let text = sqlite3_column_text(stmt, column) else { return nil }
        let bytes = Int(sqlite3_column_bytes(stmt, column))
        let data = Data(bytes: text, count: bytes)
        return try? JSONDecoder().decode(PlaceDetails.self, from: data)
    }

    func details(for id: String) -> PlaceDetails? {
        guard let stmt = prepare("SELECT json FROM details WHERE \(idColumn) = ?1") else { return nil }
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_bind_text(stmt, 1, id, -1, Self.transient) == SQLITE_OK, sqlite3_step(stmt) == SQLITE_ROW else { return nil }
        return Self.decode(stmt, column: 0)
    }

    func forEachRecord(_ body: (String, PlaceDetails?) -> Void) {
        guard let stmt = prepare("SELECT \(idColumn), json FROM details") else { return }
        defer { sqlite3_finalize(stmt) }
        while sqlite3_step(stmt) == SQLITE_ROW {
            guard let idText = sqlite3_column_text(stmt, 0) else { continue }
            body(String(cString: idText), Self.decode(stmt, column: 1))
        }
    }

    /// The number of rows, counted on first use (not when opening) and kept.
    var count: Int {
        countLock.lock(); defer { countLock.unlock() }
        if let cachedCount { return cachedCount }
        var n = 0
        if let stmt = prepare("SELECT count(*) FROM details") {
            if sqlite3_step(stmt) == SQLITE_ROW { n = Int(sqlite3_column_int64(stmt, 0)) }
            sqlite3_finalize(stmt)
        }
        cachedCount = n
        return n
    }
}

/// Bundled, read-only details keyed by place ID.
public struct DetailsCatalog: Sendable {
    private let records: [String: PlaceDetails]
    private let store: SQLiteDetailsStore?

    private struct Root: Decodable {
        let details: [String: PlaceDetails]
    }

    public init(records: [String: PlaceDetails] = [:]) {
        self.records = records
        self.store = nil
    }

    /// Opens the bundled SQLite file read-only and immutable. Checks `meta.schema == "1"`; no row is read or validated.
    public init(sqliteURL: URL) throws {
        self.records = [:]
        self.store = try SQLiteDetailsStore(url: sqliteURL)
    }

    /// Opens the combined `roampass.sqlite` read-only and immutable. Checks `meta.schema == "2"` and the `details(place_id, json)` table.
    public init(combinedDatabaseURL: URL) throws {
        self.records = [:]
        self.store = try SQLiteDetailsStore(combinedDatabaseAt: combinedDatabaseURL)
    }

    /// The number of records (database rows, or in-memory records).
    public var count: Int { store?.count ?? records.count }

    /// Nil for a missing id or a malformed json row; never throws. Rule violations are not checked here (see `violation(in:)`).
    public func details(for placeID: String) -> PlaceDetails? {
        if let store { return store.details(for: placeID) }
        return records[placeID]
    }

    /// Every record once; nil details for a malformed database row.
    public func forEachRecord(_ body: (String, PlaceDetails?) -> Void) {
        if let store { store.forEachRecord(body); return }
        for (id, d) in records { body(id, d) }
    }

    /// Decodes and validates. Malformed JSON throws `DecodingError`; a rule violation throws `DetailsError`.
    public static func decode(from data: Data) throws -> DetailsCatalog {
        let root = try JSONDecoder().decode(Root.self, from: data)
        for (id, d) in root.details.sorted(by: { $0.key < $1.key }) {
            if let reason = violation(in: d) { throw DetailsError.invalid(id: id, reason: reason) }
        }
        return DetailsCatalog(records: root.details)
    }

    private static func isWebURL(_ s: String) -> Bool {
        guard !s.contains(where: \.isWhitespace),
              let c = URLComponents(string: s),
              let scheme = c.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = c.host, !host.isEmpty else { return false }
        return true
    }

    private static func isEmail(_ s: String) -> Bool {
        guard !s.contains(where: \.isWhitespace) else { return false }
        let parts = s.split(separator: "@", omittingEmptySubsequences: false)
        return parts.count == 2 && !parts[0].isEmpty && !parts[1].isEmpty
    }

    static func violation(in d: PlaceDetails) -> String? {
        if let w = d.website, !isWebURL(w) { return "website" }
        if let w = d.wikipediaURL, !isWebURL(w) { return "wikipediaURL" }
        if let e = d.email, !isEmail(e) { return "email" }
        // An inception year may be BCE (negative) or early; there is no year 0.
        if let y = d.inceptionYear, y == 0 || y > 2100 { return "inceptionYear" }
        if let y = d.unescoYear, !(1000...2100).contains(y) { return "unescoYear" }
        if let a = d.areaSquareKm, !(a >= 0) { return "areaSquareKm" }
        if let v = d.annualVisitors, v < 0 { return "annualVisitors" }
        if let e = d.elevationMeters, !(e >= -500 && e <= 9000) { return "elevationMeters" }
        let hasSummary = !(d.summary ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if hasSummary {
            let licensed = d.sources.contains { !$0.license.trimmingCharacters(in: .whitespaces).isEmpty }
            if !licensed { return "summary needs a source with a license" }
        }
        if !d.hasContent && d.sources.isEmpty { return "empty record" }
        return nil
    }
}
