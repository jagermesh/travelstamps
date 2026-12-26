import Foundation
import SQLite3

/// Why a catalog database (schema 2, `Scripts/catalog_db.py`) could not be loaded. Value errors that the JSON path throws too
/// (`CatalogError`) keep their own type.
enum CatalogDatabaseError: Error, Equatable {
    case fileMissing
    case notADatabase
    /// No `meta` row with key `schema`.
    case schemaMissing
    /// `meta.schema` is present but not "2".
    case unsupportedSchema(String)
    /// A required table is missing: meta, places, place_country, place_interest, countries, aliases.
    case missingTable(String)
    /// A place row whose `kind` or `biome` is not a known value.
    case invalidValue(placeID: String, column: String)
    case emptyCatalog
}

extension Catalog {
    /// Reads the whole catalog from the bundled SQLite database: one pass over each table with prepared statements, opened
    /// read-only and immutable (no journal, WAL or lock file is ever created). The optional `rps` table fills `Place.rps`;
    /// `details` is not read here. Rules shared with the JSON path run through `Catalog.validate`.
    init(databaseAt url: URL) throws {
        guard FileManager.default.fileExists(atPath: url.path) else { throw CatalogDatabaseError.fileMissing }
        let reader = try CatalogDatabaseReader(url: url)
        let (places, countries, aliases) = try reader.readAll()
        try Catalog.validate(places: places, countries: countries)
        self.init(places: places, countries: countries, aliases: aliases)
    }
}

/// One read-only connection and the single-pass readers of schema 2. The readers of the other bundled tables (geo, stories,
/// outlines) share the open, the table check and the schema check through `open(_:requiring:)`.
final class CatalogDatabaseReader {
    private var db: OpaquePointer?

    init(url: URL) throws {
        // Same immutable read-only open as `SQLiteDetailsStore`.
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "?#%")
        guard let encoded = url.path.addingPercentEncoding(withAllowedCharacters: allowed) else { throw CatalogDatabaseError.notADatabase }
        let flags = SQLITE_OPEN_READONLY | SQLITE_OPEN_URI | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2("file:\(encoded)?mode=ro&immutable=1", &db, flags, nil) == SQLITE_OK else {
            sqlite3_close(db)
            db = nil
            throw CatalogDatabaseError.notADatabase
        }
    }

    deinit { sqlite3_close(db) }

    /// Opens `url` read-only and immutable and checks that `meta` and the `tables` exist and that `meta.schema` is "2".
    /// Order of the errors: `fileMissing`, `notADatabase`, `missingTable` (meta first), `schemaMissing`, `unsupportedSchema`.
    static func open(_ url: URL, requiring tables: [String]) throws -> CatalogDatabaseReader {
        guard FileManager.default.fileExists(atPath: url.path) else { throw CatalogDatabaseError.fileMissing }
        let reader = try CatalogDatabaseReader(url: url)
        let existing = try reader.tableNames()
        for required in ["meta"] + tables where !existing.contains(required) { throw CatalogDatabaseError.missingTable(required) }
        try reader.checkSchema()
        return reader
    }

    func tableNames() throws -> Set<String> {
        var tables = Set<String>()
        try forEachRow("SELECT name FROM sqlite_master WHERE type = 'table'") { if let n = Self.text($0, 0) { tables.insert(n) } }
        return tables
    }

    /// The `meta` value of `key`, nil when there is no such row.
    func metaValue(_ key: String) throws -> String? {
        var found: String?
        try forEachRow("SELECT value FROM meta WHERE key = '\(key)'") { found = Self.text($0, 0) }
        return found
    }

    // MARK: Statement helpers

    private func prepare(_ sql: String) throws -> OpaquePointer {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let stmt else {
            sqlite3_finalize(stmt)
            throw CatalogDatabaseError.notADatabase
        }
        return stmt
    }

    /// Runs `body` for every row; anything but a clean end of the result is a damaged database.
    func forEachRow(_ sql: String, _ body: (OpaquePointer) throws -> Void) throws {
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        while true {
            switch sqlite3_step(stmt) {
            case SQLITE_ROW: try body(stmt)
            case SQLITE_DONE: return
            default: throw CatalogDatabaseError.notADatabase
            }
        }
    }

    static func text(_ s: OpaquePointer, _ i: Int32) -> String? {
        sqlite3_column_text(s, i).map { String(cString: $0) }
    }

    static func isNull(_ s: OpaquePointer, _ i: Int32) -> Bool { sqlite3_column_type(s, i) == SQLITE_NULL }

    static func double(_ s: OpaquePointer, _ i: Int32) -> Double? { isNull(s, i) ? nil : sqlite3_column_double(s, i) }

    static func bool(_ s: OpaquePointer, _ i: Int32) -> Bool? { isNull(s, i) ? nil : sqlite3_column_int64(s, i) != 0 }

    // MARK: Rare keys (`places.extra`)

    /// An array element that decodes to nil for anything that is not a `T` (same leniency as `Place.init(from:)`).
    private struct Lenient<T: Decodable>: Decodable {
        let value: T?
        init(from decoder: Decoder) throws { value = try? decoder.singleValueContainer().decode(T.self) }
    }

    private struct Extra: Decodable {
        let regions: [String]
        let regionCountries: [String: String]
        let films: [String?]
        let filmYears: [Int]?
        let formerNames: [String]
        let noLandmarks: Bool
        let opinions: PlaceOpinions

        private enum Keys: String, CodingKey { case regions, regionCountries, films, filmYears, formerNames, noLandmarks, ai }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: Keys.self)
            regions = (try? c.decodeIfPresent([String].self, forKey: .regions)) ?? []
            regionCountries = ((try? c.decodeIfPresent([String: String].self, forKey: .regionCountries)) ?? nil) ?? [:]
            films = ((try? c.decode([Lenient<String>].self, forKey: .films)) ?? []).map(\.value)
            filmYears = (try? c.decode([Lenient<Int>].self, forKey: .filmYears))?.map { max(0, $0.value ?? 0) }
            formerNames = ((try? c.decode([Lenient<String>].self, forKey: .formerNames)) ?? []).compactMap(\.value)
            noLandmarks = ((try? c.decodeIfPresent(Bool.self, forKey: .noLandmarks)) ?? nil) ?? false
            opinions = c.contains(.ai) ? ((try? c.decode(PlaceOpinions.self, forKey: .ai)) ?? PlaceOpinions()) : PlaceOpinions()
        }
    }

    // MARK: Reading

    func readAll() throws -> (places: [Place], countries: [CountryProfile], aliases: [String: String]) {
        let tables = try tableNames()
        for required in ["meta", "places", "place_country", "place_interest", "countries", "aliases"] where !tables.contains(required) {
            throw CatalogDatabaseError.missingTable(required)
        }
        try checkSchema()
        let codes = try readLists("place_country", column: "country")
        let interests = try readLists("place_interest", column: "interest")
        let ratings = tables.contains("rps") ? try readRatings() : [:]
        let places = try readPlaces(codes: codes, interests: interests, ratings: ratings)
        guard !places.isEmpty else { throw CatalogDatabaseError.emptyCatalog }
        return (places, try readCountries(), try readAliases())
    }

    func checkSchema() throws {
        var found: String?
        try forEachRow("SELECT value FROM meta WHERE key = 'schema'") { found = Self.text($0, 0) }
        guard let found else { throw CatalogDatabaseError.schemaMissing }
        guard found == "2" else { throw CatalogDatabaseError.unsupportedSchema(found) }
    }

    /// `place_id -> values in their ord order` of a child table.
    private func readLists(_ table: String, column: String) throws -> [String: [String]] {
        var tagged: [String: [(ord: Int64, value: String)]] = [:]
        try forEachRow("SELECT place_id, \(column), ord FROM \(table)") { s in
            guard let id = Self.text(s, 0), let value = Self.text(s, 1) else { return }
            tagged[id, default: []].append((sqlite3_column_int64(s, 2), value))
        }
        return tagged.mapValues { $0.count > 1 ? $0.sorted { $0.ord < $1.ord }.map(\.value) : $0.map(\.value) }
    }

    private func readRatings() throws -> [String: PlaceRatings] {
        var out: [String: PlaceRatings] = [:]
        try forEachRow("SELECT scope, country, grp, place_id, score FROM rps") { s in
            guard let country = Self.text(s, 1), let group = Self.text(s, 2), let id = Self.text(s, 3) else { return }
            let score = sqlite3_column_double(s, 4)
            guard score.isFinite, (0.0...10.0).contains(score) else { return }
            var r = out[id] ?? PlaceRatings()
            switch sqlite3_column_int64(s, 0) {
            case 0: r.global = score
            case 1: r.country[country] = score
            case 2:
                guard let g = Category(rawValue: group) else { return }
                r.interest[g] = score
            case 3:
                guard let g = Category(rawValue: group) else { return }
                r.countryInterest[country, default: [:]][g] = score
            default: return
            }
            out[id] = r
        }
        return out
    }

    private func readPlaces(codes: [String: [String]], interests: [String: [String]],
                            ratings: [String: PlaceRatings]) throws -> [Place] {
        let sql = """
        SELECT id, name, kind, subtype, biome, lat, lon, pop, city_region, city, rps_featured, ai_featured, ai_rating, ai_confidence,
               ai_review, retired, umbrella, country_only, extra FROM places ORDER BY ord
        """
        var places: [Place] = []
        places.reserveCapacity(23_000)
        let decoder = JSONDecoder()
        try forEachRow(sql) { s in
            guard let id = Self.text(s, 0), let name = Self.text(s, 1) else { throw CatalogDatabaseError.notADatabase }
            guard let kind = Self.text(s, 2).flatMap(PlaceKind.init(rawValue:)) else {
                throw CatalogDatabaseError.invalidValue(placeID: id, column: "kind")
            }
            guard let biome = Self.text(s, 4).flatMap(Biome.init(rawValue:)) else {
                throw CatalogDatabaseError.invalidValue(placeID: id, column: "biome")
            }
            var extra: Extra?
            if let json = Self.text(s, 18) { extra = try? decoder.decode(Extra.self, from: Data(json.utf8)) }
            var films: [String] = [], years: [Int] = []
            if let extra {
                // Missing titles go together with their years, like the JSON path (years of the wrong length mean unknown).
                let aligned = extra.filmYears.flatMap { $0.count == extra.films.count ? $0 : nil } ?? Array(repeating: 0, count: extra.films.count)
                for (title, year) in zip(extra.films, aligned) {
                    guard let title else { continue }
                    films.append(title)
                    years.append(year)
                }
            }
            places.append(Place(
                id: id, name: name, countryCodes: codes[id] ?? [], kind: kind, subtype: Self.text(s, 3) ?? "", biome: biome,
                latitude: sqlite3_column_double(s, 5), longitude: sqlite3_column_double(s, 6),
                retired: Self.bool(s, 15) ?? false, region: Self.text(s, 8),
                popularity: Self.isNull(s, 7) ? 0 : Int(sqlite3_column_int64(s, 7)),
                regions: extra?.regions ?? [], isFeatured: Self.bool(s, 10) ?? true,
                interests: (interests[id] ?? []).compactMap(Category.init(rawValue:)),
                regionCountries: extra?.regionCountries ?? [:], opinions: extra?.opinions ?? PlaceOpinions(),
                aiFeatured: Self.bool(s, 11), aiRating: Self.double(s, 12), aiConfidence: Self.double(s, 13),
                needsReview: Self.bool(s, 14) ?? false, countryOnly: Self.bool(s, 17) ?? false,
                umbrella: Self.bool(s, 16) ?? false, films: films, filmYears: years, city: Self.text(s, 9),
                rps: ratings[id], formerNames: extra?.formerNames ?? [],
                noLandmarks: extra?.noLandmarks ?? false))
        }
        return places
    }

    private func readCountries() throws -> [CountryProfile] {
        var out: [CountryProfile] = []
        try forEachRow("SELECT code, name, regional_label, has_national_parks FROM countries ORDER BY code") { s in
            guard let code = Self.text(s, 0), let name = Self.text(s, 1), let label = Self.text(s, 2) else { return }
            out.append(CountryProfile(countryCode: code, name: name, regionalLabel: label, hasNationalParks: sqlite3_column_int64(s, 3) != 0))
        }
        return out
    }

    private func readAliases() throws -> [String: String] {
        var out: [String: String] = [:]
        try forEachRow("SELECT dropped_id, kept_id FROM aliases") { s in
            if let d = Self.text(s, 0), let k = Self.text(s, 1) { out[d] = k }
        }
        return out
    }
}
