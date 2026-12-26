import Testing
import Foundation
import SQLite3
@testable import RoampassCore

// Owner task 2026-12-25, FOURTH package (catalog-fourth-20261225, fields7.csv): seven fixes by stable id. Six ski cards lose the
// `regions` list (the single `region` stays); Cottonwood Butte loses the wrong details `shortDescription`. Nothing else moves.
// The digests here were captured from the data BEFORE the change over the parts the change must not touch, so they are green before
// and after. Both shipped forms are tested: Scripts/data (catalog.json, details.sqlite) and Roampass/Resources/roampass.sqlite.

enum FourthPackage {
    struct Card: Sendable, CustomTestStringConvertible {
        let id: String
        let name: String
        let region: String
        let removed: [String]
        var testDescription: String { name }
    }

    static let cards: [Card] = [
        Card(id: "wd:Q4930619", name: "Ski Bluewood", region: "Washington", removed: ["Oregon"]),
        Card(id: "wd:Q6385971", name: "Kelly Canyon", region: "Idaho", removed: ["Utah", "Wyoming"]),
        Card(id: "wd:Q6730786", name: "Magic Mountain Resort", region: "Idaho", removed: ["Utah"]),
        Card(id: "wd:Q7158509", name: "Pebble Creek", region: "Idaho", removed: ["Utah", "Wyoming"]),
        Card(id: "wd:Q7227275", name: "Pomerelle", region: "Idaho", removed: ["Utah"]),
        Card(id: "wd:Q7804716", name: "Timberline Lodge ski area", region: "Oregon", removed: ["British Columbia", "Idaho", "Washington"]),
    ]
    static let catalogChanged = Set(cards.map(\.id))
    static let cottonwood = "wd:Q5175791"
    static let allIDs = catalogChanged.union([cottonwood])
}

private func shipped(_ source: FinalCatalogSource) throws -> Catalog {
    switch source {
    case .json: return try CatalogDataTests.loadRaw()
    case .sqlite: return try BundledRpsCatalog.load()
    }
}

private struct FourthSQLError: Error { let message: String }

private func rows(_ url: URL, _ sql: String) throws -> [[String]] {
    var db: OpaquePointer?
    guard sqlite3_open_v2("file:\(url.path)?mode=ro&immutable=1", &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI, nil) == SQLITE_OK else {
        throw FourthSQLError(message: "open \(url.path)")
    }
    defer { sqlite3_close(db) }
    var stmt: OpaquePointer?
    guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let s = stmt else {
        throw FourthSQLError(message: String(cString: sqlite3_errmsg(db)))
    }
    defer { sqlite3_finalize(s) }
    var out: [[String]] = []
    while sqlite3_step(s) == SQLITE_ROW {
        out.append((0..<sqlite3_column_count(s)).map { i in sqlite3_column_text(s, i).map { String(cString: $0) } ?? "" })
    }
    return out
}

private func object(_ text: String) throws -> [String: Any] {
    try #require(try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
}

private func canonical(_ value: [String: Any]) throws -> String {
    String(decoding: try JSONSerialization.data(withJSONObject: value, options: [.sortedKeys]), as: UTF8.self)
}

private func rawCatalogCards() throws -> [String: [String: Any]] {
    let data = try Data(contentsOf: RepoPaths.scriptsData("catalog.json"))
    let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    let places = try #require(root["places"] as? [[String: Any]])
    return Dictionary(uniqueKeysWithValues: places.compactMap { p in (p["id"] as? String).map { ($0, p) } })
}

// MARK: - The six cards

struct CatalogFourth20261225RegionTests {
    @Test(arguments: FourthPackage.cards, FinalCatalogSource.allCases)
    func theCardHasOnlyItsMainRegion(_ card: FourthPackage.Card, _ source: FinalCatalogSource) throws {
        let p = try #require(try shipped(source).place(id: card.id))
        #expect(p.name == card.name && p.region == card.region, "\(p.name) / \(p.region ?? "-")")
        #expect(p.regions.isEmpty, "\(card.id): \(p.regions)")
        #expect(p.allRegions == [card.region], "\(p.allRegions)")
        #expect(p.primaryRegion(home: "US") == card.region)
        #expect(p.regionCountries.isEmpty)
    }

    @Test(arguments: FourthPackage.cards) func catalogJSONHasNoRegionsKey(_ card: FourthPackage.Card) throws {
        let p = try #require(try rawCatalogCards()[card.id])
        #expect(p["regions"] == nil, "no null and no one-element list: \(String(describing: p["regions"]))")
        #expect(p["region"] as? String == card.region)
    }

    @Test(arguments: FourthPackage.cards) func theDatabaseHasNoRegionsKey(_ card: FourthPackage.Card) throws {
        let row = try #require(try rows(RepoPaths.bundledDatabase, "SELECT city_region, extra FROM places WHERE id = '\(card.id)'").first)
        #expect(row[0] == card.region)
        let extra = row[1].isEmpty ? [:] : try object(row[1])
        #expect(extra["regions"] == nil, "\(row[1])")
    }

    /// The region text of the search (Catalog.places query) is the app's region filter.
    @Test(arguments: FourthPackage.cards, FinalCatalogSource.allCases)
    func searchByRegionFindsTheCardOnlyUnderItsMainRegion(_ card: FourthPackage.Card, _ source: FinalCatalogSource) throws {
        let c = try shipped(source)
        let enabled = Enabled.of(Set(CategorySets.stored))
        for scope in [Scope.global, .home] {
            func found(_ query: String) -> (kinds: Bool, group: Bool) {
                let all = c.places(in: scope, homeCountry: "US", kind: nil, query: query, featuredOnly: false, enabled: enabled)
                let ski = c.places(in: scope, homeCountry: "US", group: .skiResorts, query: query, featuredOnly: false, enabled: enabled)
                return (all.contains { $0.id == card.id }, ski.contains { $0.id == card.id })
            }
            let main = found(card.region)
            #expect(main.kinds && main.group, "\(scope): missing under \(card.region)")
            for region in card.removed {
                let other = found(region)
                #expect(!other.kinds && !other.group, "\(scope): still listed under \(region)")
            }
        }
    }

    /// Every other key of the six stored cards is as before, in both forms.
    @Test func theOtherFieldsOfTheSixCardsAreUnchanged() throws {
        let raw = try rawCatalogCards()
        let json = try FourthPackage.cards.map { card -> String in
            var p = try #require(raw[card.id])
            p["regions"] = nil
            return try canonical(p)
        }
        let got = FinalFingerprint.fnv(json.joined(separator: "\n"))
        #expect(got == "14b67b72f5b38ac5", "catalog.json digest \(got)")

        let database = try FourthPackage.cards.map { card -> String in
            var row = try #require(try rows(RepoPaths.bundledDatabase, "SELECT * FROM places WHERE id = '\(card.id)'").first)
            let extraColumn = row.count - 1
            var extra = row[extraColumn].isEmpty ? [:] : try object(row[extraColumn])
            extra["regions"] = nil
            row[extraColumn] = try canonical(extra)
            let interests = try rows(RepoPaths.bundledDatabase, "SELECT interest FROM place_interest WHERE place_id = '\(card.id)' ORDER BY ord")
            let countries = try rows(RepoPaths.bundledDatabase, "SELECT country FROM place_country WHERE place_id = '\(card.id)' ORDER BY ord")
            return (row + interests.flatMap { $0 } + countries.flatMap { $0 }).joined(separator: "|")
        }
        let gotDatabase = FinalFingerprint.fnv(database.joined(separator: "\n"))
        #expect(gotDatabase == "b0a506eda264445b", "roampass.sqlite digest \(gotDatabase)")
    }
}

// MARK: - Cottonwood Butte

struct CatalogFourth20261225DetailsTests {
    @Test(arguments: ThirdDetailsStore.allCases) func cottonwoodButteHasNoShortDescription(_ store: ThirdDetailsStore) throws {
        let r = try store.record(FourthPackage.cottonwood)
        #expect(r["shortDescription"] == nil, "no empty string and no substitute: \(String(describing: r["shortDescription"]))")
        #expect(try store.catalog().details(for: FourthPackage.cottonwood)?.shortDescription == nil)
    }

    /// summary, sources (attribution) and the Wikipedia link stay.
    @Test(arguments: ThirdDetailsStore.allCases) func theOtherDetailsFieldsOfCottonwoodButteAreUnchanged(_ store: ThirdDetailsStore) throws {
        var r = try store.record(FourthPackage.cottonwood)
        r["shortDescription"] = nil
        let got = FinalFingerprint.fnv(try canonical(r))
        #expect(got == "9c0233cc3271daff", "digest \(got)")
    }

    @Test(arguments: FinalCatalogSource.allCases) func cottonwoodButteStaysInIdaho(_ source: FinalCatalogSource) throws {
        let p = try #require(try shipped(source).place(id: FourthPackage.cottonwood))
        #expect(p.region == "Idaho" && p.allRegions == ["Idaho"] && !p.retired)
    }
}

// MARK: - The 78 ski resorts (owner decision 2026-12-25: all candidates.csv ids join skiResorts, no per-country cap)

enum SkiAddition {
    static let ids: [String] = [
        "wd:Q1003394", "wd:Q1005993", "wd:Q1058626", "wd:Q1073123", "wd:Q1137200", "wd:Q1206060",
        "wd:Q1231413", "wd:Q13231225", "wd:Q1335490", "wd:Q1411685", "wd:Q1414722", "wd:Q1502252",
        "wd:Q1540224", "wd:Q1588256", "wd:Q1629394", "wd:Q16602030", "wd:Q16953614", "wd:Q1806472",
        "wd:Q18180984", "wd:Q2048727", "wd:Q2180837", "wd:Q2274046", "wd:Q2292116", "wd:Q2366796",
        "wd:Q2367178", "wd:Q2509456", "wd:Q256064", "wd:Q257350", "wd:Q259613", "wd:Q2603685",
        "wd:Q265487", "wd:Q2717359", "wd:Q2717381", "wd:Q2747063", "wd:Q2859512", "wd:Q2963663",
        "wd:Q3051592", "wd:Q3107623", "wd:Q3224379", "wd:Q3320514", "wd:Q3355386", "wd:Q3397857",
        "wd:Q3398641", "wd:Q3497349", "wd:Q3497463", "wd:Q3541511", "wd:Q3553510", "wd:Q3750961",
        "wd:Q3830853", "wd:Q383744", "wd:Q4251293", "wd:Q433534", "wd:Q485409", "wd:Q4929499",
        "wd:Q498303", "wd:Q5038784", "wd:Q55639779", "wd:Q562341", "wd:Q5875140", "wd:Q588136",
        "wd:Q625867", "wd:Q688964", "wd:Q693610", "wd:Q7461503", "wd:Q746545", "wd:Q752368",
        "wd:Q762945", "wd:Q764229", "wd:Q787069", "wd:Q791858", "wd:Q844809", "wd:Q859485",
        "wd:Q875914", "wd:Q894120", "wd:Q969723", "wd:Q974478", "wd:Q980500", "wd:Q995986",
    ]
    static let idSet = Set(ids)
    /// The two in Russia: hidden in Global by the one scope rule, listed under Home = RU.
    static let russian: Set<String> = ["wd:Q1335490", "wd:Q3541511"]
    /// No rating row of any kind: the map shows such a place only when visited (owner decision 2026-12-23), the list shows it.
    static let unrated: Set<String> = ["wd:Q1005993", "wd:Q3398641", "wd:Q3541511", "wd:Q55639779", "wd:Q5875140", "wd:Q791858"]
    /// skiResorts places before this change.
    static let previousCount = 429
}

struct CatalogFourth20261225SkiTagTests {
    @Test func theListIsSeventyEightUniqueIDs() {
        #expect(SkiAddition.ids.count == 78 && SkiAddition.idSet.count == 78)
    }

    @Test(arguments: FinalCatalogSource.allCases) func allSeventyEightAreActiveSkiResortsAndStayLandmarks(_ source: FinalCatalogSource) throws {
        let c = try shipped(source)
        for id in SkiAddition.ids {
            let p = try #require(c.place(id: id), "\(id)")
            #expect(p.id == id && !p.retired && !p.umbrella, "\(id)")
            #expect(p.interests == [.skiResorts], "\(id) \(p.name): \(p.interests)")
            #expect(Set(p.categories) == [.skiResorts, .landmarks], "\(id) \(p.name): \(p.categories)")
        }
    }

    @Test func theDatabaseHasOneSkiResortsInterestRowForEach() throws {
        for id in SkiAddition.ids {
            let got = try rows(RepoPaths.bundledDatabase, "SELECT interest FROM place_interest WHERE place_id = '\(id)'")
            #expect(got == [["skiResorts"]], "\(id): \(got)")
        }
    }

    /// The 429 earlier members stay and nobody else joins.
    @Test(arguments: FinalCatalogSource.allCases) func theCategoryIsThePreviousMembersPlusTheSeventyEight(_ source: FinalCatalogSource) throws {
        let tagged = Set(try shipped(source).places.filter { $0.interests.contains(.skiResorts) }.map(\.id))
        #expect(tagged.count == SkiAddition.previousCount + 78, "\(tagged.count)")
        #expect(SkiAddition.idSet.isSubset(of: tagged), "missing \(SkiAddition.idSet.subtracting(tagged).count)")
        let previous = tagged.subtracting(SkiAddition.idSet)
        #expect(previous.count == SkiAddition.previousCount, "\(previous.count)")
        let got = FinalFingerprint.fnv(previous.sorted().joined(separator: "\n"))
        #expect(got == "b8f134e2d6881733", "digest \(got)")
    }

    /// The Explore category list (`categoryPlaces`, also `places(group:)` for search), with only skiResorts switched on.
    @Test(arguments: FinalCatalogSource.allCases) func theCategoryFilterListsAllOfThemInScope(_ source: FinalCatalogSource) throws {
        let c = try shipped(source)
        let enabled: Set<Category> = [.skiResorts]
        let global = c.categoryPlaces(in: .global, homeCountry: "US", group: .skiResorts, enabled: enabled).map(\.id)
        #expect(SkiAddition.idSet.subtracting(global) == SkiAddition.russian, "global is missing \(SkiAddition.idSet.subtracting(global).sorted())")
        #expect(global.count == Set(global).count, "no duplicates")
        var homeLists: [String: Set<String>] = [:]
        var searchLists: [String: Set<String>] = [:]
        for id in SkiAddition.ids {
            let home = try #require(c.place(id: id)?.countryCodes.first)
            if homeLists[home] == nil {
                homeLists[home] = Set(c.categoryPlaces(in: .home, homeCountry: home, group: .skiResorts, enabled: enabled).map(\.id))
                searchLists[home] = Set(c.places(in: .home, homeCountry: home, group: .skiResorts, query: "", enabled: enabled).map(\.id))
            }
            #expect(homeLists[home]!.contains(id), "\(id) is not in the home list of \(home)")
            #expect(searchLists[home]!.contains(id), "\(id) is not in the home search list of \(home)")
        }
    }

    /// The map shows rated places only; a rating of another category is enough.
    @Test(arguments: FinalCatalogSource.allCases.filter { $0 == .sqlite }) func theMapShowsTheRatedOnesUnderTheSkiChip(_ source: FinalCatalogSource) throws {
        let c = try shipped(source)
        for id in SkiAddition.ids where !SkiAddition.unrated.contains(id) {
            let p = try #require(c.place(id: id))
            let home = try #require(p.countryCodes.first)
            let rect = MapRect(minLat: p.latitude - 0.01, maxLat: p.latitude + 0.01, minLon: p.longitude - 0.01, maxLon: p.longitude + 0.01)
            let shown = c.mapPlaces(in: rect, scope: .home, homeCountry: home, enabled: [.skiResorts], selected: .skiResorts)
            #expect(shown.contains { $0.id == id }, "\(id) \(p.name) is not on the map")
        }
    }

    /// No thematic score yet: no zero and nothing copied from landmarks.
    @Test func noneOfThemHasASkiResortsRating() throws {
        let c = try shipped(.sqlite)
        for id in SkiAddition.ids {
            let rps = c.place(id: id)?.rps
            #expect(rps?.interest[.skiResorts] == nil, "\(id)")
            #expect(rps?.countryInterest.values.allSatisfy { $0[.skiResorts] == nil } ?? true, "\(id)")
            #expect(try rows(RepoPaths.bundledDatabase, "SELECT grp, score FROM rps WHERE place_id = '\(id)' AND grp = 'skiResorts'").isEmpty, "\(id)")
        }
    }

    /// Everything but `interests` (countries, kind, region, coordinates, featured flags ...) is as before.
    @Test func theOtherFieldsOfTheSeventyEightAreUnchanged() throws {
        let raw = try rawCatalogCards()
        let json = try SkiAddition.ids.map { id -> String in
            var p = try #require(raw[id])
            p["interests"] = nil
            return try canonical(p)
        }
        let got = FinalFingerprint.fnv(json.joined(separator: "\n"))
        #expect(got == "bae74fa97ef32464", "catalog.json digest \(got)")

        let database = try SkiAddition.ids.map { id -> String in
            let row = try #require(try rows(RepoPaths.bundledDatabase, "SELECT * FROM places WHERE id = '\(id)'").first)
            let countries = try rows(RepoPaths.bundledDatabase, "SELECT country FROM place_country WHERE place_id = '\(id)' ORDER BY ord")
            return (row + countries.flatMap { $0 }).joined(separator: "|")
        }
        let gotDatabase = FinalFingerprint.fnv(database.joined(separator: "\n"))
        #expect(gotDatabase == "aa479f52240801a6", "roampass.sqlite digest \(gotDatabase)")
    }

    /// The durable source of the tag: the explicit id list `SKI_CURATED` of Scripts/interest_sets.py (50 ids before, none of these).
    @Test func theCuratedListOfTheBuildNamesAllOfThem() throws {
        let text = String(decoding: try Data(contentsOf: RepoPaths.root.appendingPathComponent("Scripts/interest_sets.py")), as: UTF8.self)
        let start = try #require(text.range(of: "SKI_CURATED = {"))
        let end = try #require(text.range(of: "\n}", range: start.upperBound..<text.endIndex))
        let block = String(text[start.upperBound..<end.lowerBound])
        let curated = Set(block.matches(of: /"(Q\d+)"\s*:/).map { "wd:\($0.output.1)" })
        let missing = SkiAddition.idSet.subtracting(curated)
        #expect(missing.isEmpty, "not in SKI_CURATED (\(missing.count)): \(missing.sorted().prefix(10))")
        #expect(curated.count == 50 + 78, "\(curated.count)")
    }
}

// MARK: - Nothing else moved

/// Other cards, ids, aliases, counts, retired places and details records are pinned by the third package's tests (which exclude
/// this package's ids from their digests); here: the ratings, all of them.
struct CatalogFourth20261225RatingsTests {
    @Test func noRatingRowMoved() throws {
        let all = try rows(RepoPaths.bundledDatabase, "SELECT scope, country, grp, place_id, score FROM rps")
        #expect(all.count == 65_595)
        let got = FinalFingerprint.fnv(all.map { $0.joined(separator: "|") }.sorted().joined(separator: "\n"))
        #expect(got == "d20327fa1d6376a2", "digest \(got)")
    }
}

// MARK: - A rebuild does not restore the old values

struct CatalogFourth20261225RebuildTests {
    private func json(_ path: String) throws -> [String: Any] {
        try object(String(decoding: try Data(contentsOf: RepoPaths.root.appendingPathComponent(path)), as: UTF8.self))
    }

    @Test(arguments: FourthPackage.cards) func theCatalogCorrectionsRemoveTheRegionsListForGood(_ card: FourthPackage.Card) throws {
        let places = try #require(try json("Scripts/catalog_fixes_20261223.json")["places"] as? [String: [String: Any]])
        let fields = places[card.id]?["fields"] as? [String: [String: Any]]
        let change = try #require(fields?["regions"], "no durable correction for \(card.name)")
        #expect(change["after"] is NSNull, "null = the key is absent: \(String(describing: change["after"]))")
        #expect(change["before"] as? [String] == [card.region] + card.removed, "\(String(describing: change["before"]))")
    }

    @Test func theDetailsBlocklistDropsTheShortDescription() throws {
        let drop = try #require(try json("Scripts/details_blocklist.json")["drop"] as? [String: [String]])
        #expect(drop[FourthPackage.cottonwood]?.contains("shortDescription") == true, "\(drop[FourthPackage.cottonwood] ?? [])")
    }
}
