import Testing
import Foundation
@testable import RoampassCore

// Shared helpers for the tests of the owner's catalog package of 2026-12-23 (18 cards change, Rockefeller Museum is kept).
// The package data is embedded in CatalogFinal20261223Data.swift.

/// A JSON value, only for comparing the package's field values with a decoded `Place`.
indirect enum JSONValue: Decodable, Equatable, Sendable, CustomStringConvertible {
    case null, bool(Bool), number(Double), string(String), array([JSONValue]), object([String: JSONValue])

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let v = try? c.decode(Bool.self) { self = .bool(v) }
        else if let v = try? c.decode(Double.self) { self = .number(v) }
        else if let v = try? c.decode(String.self) { self = .string(v) }
        else if let v = try? c.decode([JSONValue].self) { self = .array(v) }
        else { self = .object(try c.decode([String: JSONValue].self)) }
    }

    var description: String {
        switch self {
        case .null: return "null"
        case .bool(let b): return "\(b)"
        case .number(let n): return "\(n)"
        case .string(let s): return "\"\(s)\""
        case .array(let a): return "[" + a.map(\.description).joined(separator: ", ") + "]"
        case .object(let o): return "{" + o.keys.sorted().map { "\($0): \(o[$0]!)" }.joined(separator: ", ") + "}"
        }
    }

    subscript(key: String) -> JSONValue? {
        if case .object(let o) = self { return o[key] }
        return nil
    }

    var objectKeys: [String] {
        if case .object(let o) = self { return o.keys.sorted() }
        return []
    }
}

enum FinalCatalogSource: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case json, sqlite
    var testDescription: String { rawValue }
}

/// The bundled catalog from both of its shipped forms: `Scripts/data/catalog.json` and `Roampass/Resources/roampass.sqlite`
/// (the app reads the SQLite file; it is rebuilt from catalog.json by `python3 Scripts/build_app_db.py`).
enum FinalCatalog {
    static let sqliteURL: URL = RepoPaths.bundledDatabase

    private static let loaded: [FinalCatalogSource: Result<Catalog, any Error>] = [
        .json: Result { try CatalogDataTests.load().aiFeaturedView },
        .sqlite: Result { try Catalog(databaseAt: sqliteURL).aiFeaturedView },
    ]

    static func catalog(_ source: FinalCatalogSource) throws -> Catalog {
        try #require(loaded[source]).get()
    }

    /// A lookup built the way `Catalog` builds its own (without the series umbrellas), to test the bucket path directly.
    private static let lookups: [FinalCatalogSource: Result<CatalogLookup, any Error>] = [
        .json: Result { CatalogLookup(places: try catalog(.json).places.filter { !$0.umbrella }) },
        .sqlite: Result { CatalogLookup(places: try catalog(.sqlite).places.filter { !$0.umbrella }) },
    ]

    static func lookup(_ source: FinalCatalogSource) throws -> CatalogLookup {
        try #require(lookups[source]).get()
    }

    static func place(_ id: String, _ source: FinalCatalogSource) throws -> Place {
        try #require(try catalog(source).place(id: id), "\(id) is missing from the \(source.rawValue) catalog")
    }
}

/// What the package says, parsed from the embedded files.
enum FinalExpect {
    struct Card: Sendable {
        let id: String
        let action: String
        let current: JSONValue
        let proposed: JSONValue
        /// Fields of deltas.json: field name -> (proposed_present, proposed). Empty for the kept card.
        let delta: [String: (present: Bool, value: JSONValue)]
    }

    private struct ImpactRow: Decodable { let id: String; let action: String; let current: JSONValue; let proposed: JSONValue }
    private struct DeltaRow: Decodable { let id: String; let action: String; let delta: JSONValue }

    static let cards: [Card] = {
        let impact = try! JSONDecoder().decode([ImpactRow].self, from: Data(CatalogFinal20261223Data.impactJSON.utf8))
        let deltas = try! JSONDecoder().decode([DeltaRow].self, from: Data(CatalogFinal20261223Data.deltasJSON.utf8))
        let byID = Dictionary(uniqueKeysWithValues: deltas.map { ($0.id, $0) })
        return impact.map { row in
            var fields: [String: (present: Bool, value: JSONValue)] = [:]
            if let d = byID[row.id] {
                for f in d.delta.objectKeys {
                    let entry = d.delta[f]!
                    if case .bool(let present)? = entry["proposed_present"] {
                        fields[f] = (present, present ? (entry["proposed"] ?? .null) : .null)
                    }
                }
            }
            return Card(id: row.id, action: row.action, current: row.current, proposed: row.proposed, delta: fields)
        }
    }()

    static let ids: [String] = cards.map(\.id)
    static let idSet = Set(ids)
    static let rockefeller = "wd:Q1430185"
    static let changedIDs: [String] = cards.filter { $0.action == "change" }.map(\.id)
    /// The five US places that move into historicSites, with the new subtype.
    static let usFive: [(id: String, subtype: String)] = [
        ("wd:Q1626072", "historical_park"), ("wd:Q5027451", "historical_monument"), ("wd:Q73122275", "historical_monument"),
        ("wd:Q7458146", "historical_monument"), ("wd:Q29641897", "historical_monument"),
    ]

    /// The five plus Tule Lake wd:Q5944942 (second package, depends on the same Place.swift support).
    static let usHistoric: [(id: String, subtype: String)] = usFive + [("wd:Q5944942", "historical_monument")]

    static func card(_ id: String) -> Card { cards.first { $0.id == id }! }

    /// Every field the package states about a card (the union over before and after).
    static let compared = ["name", "countryCodes", "latitude", "longitude", "kind", "subtype", "biome", "region", "regions",
                           "interests", "city", "regionCountries", "ai_featured", "retired"]

    /// The value of a catalog field as the package writes it; nil = the key is absent (empty interests / regions, no region, no city).
    static func value(of field: String, in p: Place) -> JSONValue? {
        switch field {
        case "name": return .string(p.name)
        case "countryCodes": return .array(p.countryCodes.map { .string($0) })
        case "latitude": return .number(p.latitude)
        case "longitude": return .number(p.longitude)
        case "kind": return .string(p.kind.rawValue)
        case "subtype": return .string(p.subtype)
        case "biome": return .string(p.biome.rawValue)
        case "region": return p.region.map { .string($0) }
        case "regions": return p.regions.isEmpty ? nil : .array(p.regions.map { .string($0) })
        case "interests": return p.interests.isEmpty ? nil : .array(p.interests.map { .string($0.rawValue) })
        case "city": return p.city.map { .string($0) }
        case "regionCountries": return p.regionCountries.isEmpty ? nil : .object(p.regionCountries.mapValues { .string($0) })
        case "ai_featured": return p.aiFeatured.map { .bool($0) }
        case "retired": return .bool(p.retired)
        default: return nil
        }
    }

    /// The package's value of a field of a state (`current` or `proposed`); nil = absent. (The package's legacy `feat` field is not compared any more.)
    static func value(of field: String, in state: JSONValue) -> JSONValue? {
        if let v = state[field] { return v }
        if field == "retired" { return .bool(false) }
        return nil
    }

    /// Equality with a tolerance for coordinates only.
    static func same(_ a: JSONValue?, _ b: JSONValue?) -> Bool {
        if case .number(let x)? = a, case .number(let y)? = b { return abs(x - y) < 1e-9 }
        return a == b
    }

    static func describe(_ v: JSONValue?) -> String { v?.description ?? "<absent>" }
}

/// Stable digests for "nothing else moved" (FNV-1a 64 over canonical text; no hashValue, which is seeded per process).
enum FinalFingerprint {
    static func fnv(_ s: String) -> String {
        var h: UInt64 = 0xcbf29ce484222325
        for b in s.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        return String(h, radix: 16)
    }

    private static func line(_ p: Place) -> String {
        let regionCountries = p.regionCountries.keys.sorted().map { "\($0)=\(p.regionCountries[$0]!)" }.joined(separator: ",")
        return [p.id, p.name, p.countryCodes.joined(separator: ","), p.kind.rawValue, p.subtype, p.biome.rawValue,
                p.region ?? "-", p.regions.joined(separator: ","), p.interests.map(\.rawValue).joined(separator: ","),
                "\(p.latitude)", "\(p.longitude)", "\(p.retired)", "\(String(describing: p.aiFeatured))",
                "\(p.countryOnly)", "\(p.umbrella)", p.city ?? "-", regionCountries].joined(separator: "|")
    }

    /// Classification and place data of every place except `excluding`.
    static func classification(_ places: [Place], excluding: Set<String>) -> String {
        fnv(places.filter { !excluding.contains($0.id) }.map(line).sorted().joined(separator: "\n"))
    }

    /// The featured set: every featured id (retired or not).
    static func featuredSet(_ places: [Place]) -> String {
        fnv(places.filter(\.isFeatured).map(\.id).sorted().joined(separator: "\n"))
    }

    /// Popularity and the model opinions (the old, not RPS, ratings) of the chosen places.
    static func opinions(_ places: [Place], only ids: Set<String>? = nil, excluding: Set<String> = []) -> String {
        fnv(places.filter { (ids?.contains($0.id) ?? true) && !excluding.contains($0.id) }.map {
            "\($0.id)|\($0.popularity)|\(String(describing: $0.aiRating))|\(String(describing: $0.aiConfidence))|\(String(describing: $0.opinions))"
        }.sorted().joined(separator: "\n"))
    }

    /// The stored RPS ratings (sqlite only) in a canonical order; places without ratings are listed as "-".
    static func rps(_ places: [Place], only ids: Set<String>? = nil, excluding: Set<String> = []) -> String {
        func r(_ p: Place) -> String {
            guard let x = p.rps else { return "-" }
            let country = x.country.keys.sorted().map { "\($0)=\(x.country[$0]!)" }.joined(separator: ",")
            let interest = x.interest.keys.map(\.rawValue).sorted().map { "\($0)=\(x.interest[Category(rawValue: $0)!]!)" }.joined(separator: ",")
            let ci = x.countryInterest.keys.sorted().map { c in
                c + ":" + x.countryInterest[c]!.keys.map(\.rawValue).sorted().map { "\($0)=\(x.countryInterest[c]![Category(rawValue: $0)!]!)" }.joined(separator: ",")
            }.joined(separator: ";")
            return "\(String(describing: x.global))|\(country)|\(interest)|\(ci)"
        }
        return fnv(places.filter { (ids?.contains($0.id) ?? true) && !excluding.contains($0.id) }.map { "\($0.id)|\(r($0))" }
            .sorted().joined(separator: "\n"))
    }
}

/// The second package (catalog-second-20261223): 9 changes (one deferred) and 2 controls. Does not overlap the first package.
enum SecondExpect {
    struct Card: Sendable {
        let id: String
        let gate: String
        let current: JSONValue
        let proposed: JSONValue
        let delta: [String: (present: Bool, value: JSONValue)]
        /// What the catalog must hold now: the proposed state, except the deferred (map_check) card, which keeps its current state.
        var target: JSONValue { gate == "map_check" ? current : proposed }
    }

    private struct ImpactRow: Decodable { let id: String; let gate: String; let current: JSONValue; let proposed: JSONValue }
    private struct DeltaRow: Decodable { let id: String; let gate: String; let delta: JSONValue }

    static let cards: [Card] = {
        let impact = try! JSONDecoder().decode([ImpactRow].self, from: Data(CatalogSecond20261223Data.impactJSON.utf8))
        let deltas = try! JSONDecoder().decode([DeltaRow].self, from: Data(CatalogSecond20261223Data.deltasJSON.utf8))
        let byID = Dictionary(uniqueKeysWithValues: deltas.map { ($0.id, $0) })
        return impact.map { row in
            var fields: [String: (present: Bool, value: JSONValue)] = [:]
            if let d = byID[row.id] {
                for f in d.delta.objectKeys {
                    let entry = d.delta[f]!
                    if case .bool(let present)? = entry["proposed_present"] {
                        fields[f] = (present, present ? (entry["proposed"] ?? .null) : .null)
                    }
                }
            }
            return Card(id: row.id, gate: row.gate, current: row.current, proposed: row.proposed, delta: fields)
        }
    }()

    static let ids: [String] = cards.map(\.id)
    static let idSet = Set(ids)
    /// Cards whose change applies now (everything but the controls and the deferred Hjalparfoss).
    static let appliedIDs: [String] = cards.filter { $0.gate == "apply" || $0.gate == "first_package" }.map(\.id)
    static let controlIDs = ["wd:Q393878", "wd:Q7021532"]
    static let hjalparfoss = "wd:Q1621383"
    static let stoneBridge = "wd:Q12367079"
    static func card(_ id: String) -> Card { cards.first { $0.id == id }! }
}

/// The 327 US ski resorts added on 2026-12-23 (owner decision: all US ski resorts, tag `skiResorts`, EMPTY ratings and no AI opinions).
/// A place is one of them when it is a US `ski_resort` with no model opinions at all (every older place has opinions).
enum NewUSSkiPlaces {
    static let count = 327
    /// FNV digest of the sorted ids joined by newlines (captured from Scripts/data/catalog.json: the ids that are not in the pre-change catalog).
    static let idDigest = "975377cb8348cc7c"
    /// FNV digest of the sorted ids of the 22,634 places that existed before the US ski resorts (same format as `idDigest`).
    static let preExistingIDDigest = "2a02a9a97437741e"

    /// Eleven OLDER US places (all real ski resorts; Boyce Park wd:Q4952256 was removed from this set on 2026-12-24) (they have opinions and ratings) that gained the `skiResorts` tag from the US ski rule and nothing else:
    /// their classification line (which includes interests) differs from the old pinned digest, so that digest excludes them.
    static let retaggedOlder: Set<String> = ["wd:Q606131", "wd:Q813483", "wd:Q1547750", "wd:Q1548153", "wd:Q1624333", "wd:Q2027196", "wd:Q2362338", "wd:Q2665933", "wd:Q3021172", "wd:Q3285029", "wd:Q3821979"]

    static func ids(_ places: [Place]) -> Set<String> {
        Set(places.filter { $0.subtype == "ski_resort" && $0.countryCodes == ["US"] && $0.opinions == PlaceOpinions() }.map(\.id))
    }
}

/// Both packages together: 19 + 11 ids, no overlap.
enum AllPackageIDs {
    static let set: Set<String> = FinalExpect.idSet.union(SecondExpect.idSet)
}

/// The preview ratings (normalized-preview.json, null = unknown) and the rule which rating paths are valid for a card of the NEW
/// catalog. Independent of the importer: a path is valid when the card is active, the country is one of its countryCodes and the group is
/// its base group (when it has one: `Place.group` / `hasBaseGroup`) or one of its interests.
enum PreviewRPS {
    struct Entry: Decodable {
        let rps: Double?
        let rps_country: [String: Double?]?
        let rps_interest: [String: Double?]?
        let rps_country_interest: [String: [String: Double?]?]?
    }

    static let url: URL = RepoPaths.root
        .appendingPathComponent("support/rps-v2/full-20261222/deliver/normalized-preview.json")

    static func load() throws -> [String: Entry] {
        try JSONDecoder().decode([String: Entry].self, from: Data(contentsOf: url))
    }

    /// Path -> score, nulls dropped, unknown group names dropped.
    static func rows(_ e: Entry) -> [String: Double] {
        var out: [String: Double] = [:]
        if let v = e.rps { out["/rps"] = v }
        for (c, v) in e.rps_country ?? [:] { if let v { out["/rps_country/\(c)"] = v } }
        for (g, v) in e.rps_interest ?? [:] { if let v, Category(rawValue: g) != nil { out["/rps_interest/\(g)"] = v } }
        for (c, m) in e.rps_country_interest ?? [:] {
            for (g, v) in m ?? [:] { if let v, Category(rawValue: g) != nil { out["/rps_country_interest/\(c)/\(g)"] = v } }
        }
        return out
    }

    static func rows(_ r: PlaceRatings?) -> [String: Double] {
        guard let r else { return [:] }
        var out: [String: Double] = [:]
        if let v = r.global { out["/rps"] = v }
        for (c, v) in r.country { out["/rps_country/\(c)"] = v }
        for (g, v) in r.interest { out["/rps_interest/\(g.rawValue)"] = v }
        for (c, m) in r.countryInterest { for (g, v) in m { out["/rps_country_interest/\(c)/\(g.rawValue)"] = v } }
        return out
    }

    static func groups(of p: Place) -> Set<Category> {
        var g = Set(p.interests.compactMap { Category(rawValue: $0.rawValue) })
        if p.hasKindCategory { g.insert(p.kindCategory!) }
        return g
    }

    static func isValid(_ path: String, for p: Place) -> Bool {
        if p.retired { return false }
        let parts = path.split(separator: "/").map(String.init)
        switch parts.first {
        case "rps": return true
        case "rps_country": return p.countryCodes.contains(parts[1])
        case "rps_interest": return Category(rawValue: parts[1]).map(groups(of: p).contains) ?? false
        case "rps_country_interest":
            return p.countryCodes.contains(parts[1]) && (Category(rawValue: parts[2]).map(groups(of: p).contains) ?? false)
        default: return false
        }
    }

    /// What the database must hold for a card: the preview rows whose path is valid for the card of the new catalog.
    static func expected(_ e: Entry?, for p: Place) -> [String: Double] {
        guard let e else { return [:] }
        return rows(e).filter { isValid($0.key, for: p) }
    }

    /// The 40 rows the owner's package no longer allows (id + path), as listed by the developer after the rebuild.
    static let droppedRows: Set<String> = {
        var s = Set<String>()
        func add(_ id: String, _ paths: String...) { for p in paths { s.insert("\(id) \(p)") } }
        add("wd:Q12367079", "/rps", "/rps_country/EE", "/rps_country_interest/EE/landmarks", "/rps_interest/landmarks")
        add("wd:Q1340624", "/rps_country_interest/CL/historicSites", "/rps_interest/historicSites")
        add("wd:Q1360456", "/rps_country_interest/PE/landmarks", "/rps_interest/landmarks")
        add("wd:Q1516096", "/rps_country_interest/IR/skiResorts", "/rps_interest/skiResorts")
        add("wd:Q155246", "/rps_country_interest/MX/waterfalls", "/rps_interest/waterfalls")
        add("wd:Q185672", "/rps_interest/regionalCities")
        add("wd:Q207680", "/rps_country/RU", "/rps_country_interest/RU/landmarks", "/rps_country_interest/RU/mountains")
        for id in ["wd:Q216993", "wd:Q527809"] { add(id, "/rps_country_interest/GR/regionalCities", "/rps_interest/regionalCities") }
        for id in ["wd:Q1626072", "wd:Q5027451", "wd:Q5944942", "wd:Q7458146", "wd:Q29641897", "wd:Q73122275"] {
            add(id, "/rps_country_interest/US/natureReserves", "/rps_interest/natureReserves")
        }
        add("wd:Q6978237", "/rps_country_interest/UA/natureReserves", "/rps_interest/natureReserves")
        add("wd:Q42171362", "/rps_country_interest/TR/nationalParks", "/rps_interest/nationalParks")
        add("wd:Q753162", "/rps_country_interest/IT/historicSites", "/rps_interest/historicSites")
        add("wd:Q804144", "/rps_country_interest/PA/landmarks", "/rps_interest/landmarks")
        return s
    }()
}
