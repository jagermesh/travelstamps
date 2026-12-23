import Foundation
import SQLite3

/// One outline: polygons (each an outer ring plus hole rings) in a 0...quant box normalised to the
/// shape's bounding box, y from the north. `ar` is width / height.
struct OutlineShape: Codable, Sendable, Equatable {
    let ar: Double
    let p: [[[Int]]]
    let tiny: Bool?
    let c: [Double]?

    var isTiny: Bool { tiny ?? false }
}

/// The bundled outlines (built by `Scripts/build_outlines.py`): the `outlines` table of `roampass.sqlite`; `outlines.json` is the same
/// data as a file for the scripts and the tests.
struct OutlineGeometry: Codable, Sendable {
    let version: Int
    let quant: Int
    let countries: [String: OutlineShape]
    let continents: [String: OutlineShape]
    let subdivisions: [String: [String: OutlineShape]]

    /// Read once on first use. A missing or damaged database gives nil, never a crash.
    static let shared: OutlineGeometry? = load()

    static func load(bundle: Bundle = .main) -> OutlineGeometry? {
        guard let url = bundle.url(forResource: "roampass", withExtension: "sqlite") else { return nil }
        return try? OutlineGeometry(databaseAt: url)
    }

    func country(_ iso2: String) -> OutlineShape? { countries[iso2.uppercased()] }
    func continent(_ name: String) -> OutlineShape? { continents[name] }
    func subdivision(country: String, region: String) -> OutlineShape? { subdivisions[country.uppercased()]?[region] }
}

extension OutlineGeometry {
    /// Reads the `outlines` table (`kind`, `country`, `name`, `ar`, `p`, `tiny`, `c`) and the meta rows `outlines_version` and
    /// `outlines_quant` of the bundled database. A malformed row or meta value is `invalidValue`: `placeID` is `meta` or
    /// `kind|country|name` of the row, `column` the column or meta key.
    init(databaseAt url: URL) throws {
        let reader = try CatalogDatabaseReader.open(url, requiring: ["outlines"])
        func metaInt(_ key: String) throws -> Int {
            guard let text = try reader.metaValue(key), let value = Int(text) else {
                throw CatalogDatabaseError.invalidValue(placeID: "meta", column: key)
            }
            return value
        }
        let version = try metaInt("outlines_version"), quant = try metaInt("outlines_quant")
        var countries: [String: OutlineShape] = [:], continents: [String: OutlineShape] = [:]
        var subdivisions: [String: [String: OutlineShape]] = [:]
        let decoder = JSONDecoder()
        try reader.forEachRow("SELECT kind, country, name, ar, p, tiny, c FROM outlines") { s in
            guard let kind = CatalogDatabaseReader.text(s, 0), let country = CatalogDatabaseReader.text(s, 1),
                  let name = CatalogDatabaseReader.text(s, 2) else { throw CatalogDatabaseError.notADatabase }
            let key = "\(kind)|\(country)|\(name)"
            guard kind == "country" || kind == "continent" || kind == "subdivision" else {
                throw CatalogDatabaseError.invalidValue(placeID: key, column: "kind")
            }
            guard let pText = CatalogDatabaseReader.text(s, 4),
                  let p = try? decoder.decode([[[Int]]].self, from: Data(pText.utf8)) else {
                throw CatalogDatabaseError.invalidValue(placeID: key, column: "p")
            }
            var centre: [Double]?
            if let cText = CatalogDatabaseReader.text(s, 6) {
                guard let c = try? decoder.decode([Double].self, from: Data(cText.utf8)), c.count == 2, c.allSatisfy(\.isFinite) else {
                    throw CatalogDatabaseError.invalidValue(placeID: key, column: "c")
                }
                centre = c
            }
            let shape = OutlineShape(ar: sqlite3_column_double(s, 3), p: p, tiny: CatalogDatabaseReader.bool(s, 5), c: centre)
            switch kind {
            case "country": countries[country] = shape
            case "continent": continents[name] = shape
            default: subdivisions[country, default: [:]][name] = shape
            }
        }
        self.init(version: version, quant: quant, countries: countries, continents: continents, subdivisions: subdivisions)
    }
}
