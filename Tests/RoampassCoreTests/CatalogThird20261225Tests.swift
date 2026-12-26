import Testing
import Foundation
import SQLite3
@testable import RoampassCore

// Owner task 2026-12-25, THIRD package (catalog-third-current): six field fixes by stable id. Nothing else moves; the four
// "conditional" candidates stay active; no rating is recomputed (only the rows of a removed group disappear).
// The digests here were captured from the data BEFORE the change over the parts the change must not touch, so they are green before
// and after. Both shipped forms are tested: Scripts/data (catalog.json, details.sqlite) and Roampass/Resources/roampass.sqlite.

enum ThirdPackage {
    static let riverGambia = "wd:Q492185"
    static let raineIsland = "wd:Q116155241"
    static let palenque = "wd:Q692174"
    static let cityGate = "wd:Q2044535"
    static let seaLife = "wd:Q3312744"
    static let tanner = "wd:Q5661721"
    static let ids = [riverGambia, raineIsland, palenque, cityGate, seaLife, tanner]
    /// The only two whose catalog card changes.
    static let catalogChanged: Set<String> = [palenque, tanner]
    static let candidates = ["wd:Q63751", "wd:Q1625335", "wd:Q1898465", "wd:Q8031892"]
    static let oldName = "John Tanner State Park"
    static let newName = "John Tanner Park"
}

private let bundled = RepoPaths.bundledDatabase

/// The catalog as shipped, without the AI view (which rebuilds every `Place`).
private func shipped(_ source: FinalCatalogSource) throws -> Catalog {
    switch source {
    case .json: return try CatalogDataTests.loadRaw()
    case .sqlite: return try BundledRpsCatalog.load()
    }
}

// MARK: - Raw reads

private struct ThirdSQLError: Error { let message: String }

private func rows(_ url: URL, _ sql: String) throws -> [[String]] {
    var db: OpaquePointer?
    guard sqlite3_open_v2("file:\(url.path)?mode=ro&immutable=1", &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI, nil) == SQLITE_OK else {
        throw ThirdSQLError(message: "open \(url.path)")
    }
    defer { sqlite3_close(db) }
    var stmt: OpaquePointer?
    guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let s = stmt else {
        throw ThirdSQLError(message: String(cString: sqlite3_errmsg(db)))
    }
    defer { sqlite3_finalize(s) }
    var out: [[String]] = []
    while sqlite3_step(s) == SQLITE_ROW {
        out.append((0..<sqlite3_column_count(s)).map { i in sqlite3_column_text(s, i).map { String(cString: $0) } ?? "" })
    }
    return out
}

enum ThirdDetailsStore: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case source, bundledDatabase
    var testDescription: String { rawValue }
    var url: URL { self == .source ? RepoPaths.scriptsData("details.sqlite") : RepoPaths.bundledDatabase }
    private var select: String { self == .source ? "SELECT id, json FROM details" : "SELECT place_id, json FROM details" }

    /// id -> the stored JSON object.
    func records() throws -> [String: [String: Any]] {
        var out: [String: [String: Any]] = [:]
        for r in try rows(url, select) {
            out[r[0]] = try #require(try JSONSerialization.jsonObject(with: Data(r[1].utf8)) as? [String: Any], "\(r[0])")
        }
        return out
    }

    func record(_ id: String) throws -> [String: Any] { try #require(try records()[id], "\(id) has no details in \(self)") }

    func catalog() throws -> DetailsCatalog {
        self == .source ? try DetailsCatalog(sqliteURL: url) : try DetailsCatalog(combinedDatabaseURL: url)
    }
}

private func canonical(_ object: [String: Any]) throws -> String {
    String(decoding: try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]), as: UTF8.self)
}

// MARK: - Details (fixes 1, 2, 4, 5)

struct CatalogThird20261225DetailsTests {
    @Test(arguments: [ThirdPackage.riverGambia, ThirdPackage.raineIsland], ThirdDetailsStore.allCases)
    func theDisputedAreaKeyIsAbsent(_ id: String, _ store: ThirdDetailsStore) throws {
        let r = try store.record(id)
        #expect(r["areaSquareKm"] == nil, "\(id): no zero and no substitute, got \(String(describing: r["areaSquareKm"]))")
        #expect(try store.catalog().details(for: id)?.areaSquareKm == nil)
    }

    @Test(arguments: ThirdDetailsStore.allCases) func cityGateNamesTheArchitectOfThe2014Gate(_ store: ThirdDetailsStore) throws {
        let r = try store.record(ThirdPackage.cityGate)
        #expect(r["architect"] as? String == "Renzo Piano", "\(String(describing: r["architect"]))")
        #expect(try store.catalog().details(for: ThirdPackage.cityGate)?.architect == "Renzo Piano")
        let sources = r["sources"] as? [[String: String]] ?? []
        #expect(sources.contains { $0["name"] == "Wikidata" && $0["license"] == "CC0 1.0" }, "the CC0 source stays: \(sources)")
        #expect(sources.contains { $0["name"] == "Wikipedia" && $0["license"] == "CC BY-SA 4.0" }, "the summary attribution stays")
    }

    @Test(arguments: ThirdDetailsStore.allCases) func seaLifeHasNoInceptionAndNoSubstituteOpeningYear(_ store: ThirdDetailsStore) throws {
        let r = try store.record(ThirdPackage.seaLife)
        for key in ["inceptionYear", "inceptionPrecision", "openedYear"] {
            #expect(r[key] == nil, "\(key) = \(String(describing: r[key]))")
        }
        let d = try #require(try store.catalog().details(for: ThirdPackage.seaLife))
        #expect(d.inceptionYear == nil && d.inceptionPrecision == nil && d.openedYear == nil)
    }

    /// Every other key of the six records is as before (City Gate may also gain a source entry, so `sources` is checked above).
    @Test(arguments: ThirdDetailsStore.allCases) func theOtherFieldsOfTheSixRecordsAreUnchanged(_ store: ThirdDetailsStore) throws {
        let changed: [String: [String]] = [
            ThirdPackage.riverGambia: ["areaSquareKm"], ThirdPackage.raineIsland: ["areaSquareKm"], ThirdPackage.palenque: [],
            ThirdPackage.cityGate: ["architect", "sources"], ThirdPackage.seaLife: ["inceptionYear", "inceptionPrecision"],
            ThirdPackage.tanner: [],
        ]
        var text: [String] = []
        for id in ThirdPackage.ids {
            var r = try store.record(id)
            for key in changed[id]! { r[key] = nil }
            text.append("\(id)|\(try canonical(r))")
        }
        let got = FinalFingerprint.fnv(text.joined(separator: "\n"))
        #expect(got == "f6e2a9024ff44df4", "digest \(got)")
    }

    @Test(arguments: ThirdDetailsStore.allCases) func noOtherDetailsRecordChanged(_ store: ThirdDetailsStore) throws {
        let records = try store.records()
        #expect(records.count == 22_839)
        let got = FinalFingerprint.fnv(try records.filter { !ThirdPackage.ids.contains($0.key) && $0.key != FourthPackage.cottonwood }
            .map { "\($0.key)|\(try canonical($0.value))" }.sorted().joined(separator: "\n"))
        #expect(got == "cdde6c7a5b7dfd30", "digest \(got)")
    }
}

// MARK: - CheckIn after the areas are gone

struct CatalogThird20261225CheckInTests {
    @Test(arguments: [ThirdPackage.riverGambia, ThirdPackage.raineIsland], ThirdDetailsStore.allCases)
    func withoutAnAreaTheParkIsCheckedInWithinTenKilometres(_ id: String, _ store: ThirdDetailsStore) throws {
        let catalog = try shipped(.sqlite)
        let boundaries = try GeoBoundaries(databaseAt: bundled)
        #expect(boundaries.boundary(for: id) == nil, "no boundary: the radius decides")
        let areas = CheckInAreas.table(from: try store.catalog(), placeIDs: catalog.places.map(\.id))
        #expect(areas[id] == nil, "area \(String(describing: areas[id]))")
        let p = try #require(catalog.place(id: id))
        let r = CheckInMatcher.radius(subtype: p.subtype, areaKm2: areas[id])
        #expect(r.meters == 10_000 && r.basis == .typeRadius, "\(r)")
        let matcher = CheckInMatcher(catalog: catalog, boundaries: boundaries, areasKm2: areas)
        func offered(northMeters: Double) -> Bool {
            let pos = GeoPosition(latitude: p.latitude + northMeters / GeoFixture.metersPerDegree, longitude: p.longitude, horizontalAccuracy: 0)
            return matcher.matches(at: pos).contains { $0.place.id == id }
        }
        #expect(offered(northMeters: 9_000), "\(id) at 9 km")
        #expect(!offered(northMeters: 11_000), "\(id) at 11 km")
    }
}

// MARK: - Catalog (fixes 3 and 6)

struct CatalogThird20261225CatalogTests {
    @Test(arguments: FinalCatalogSource.allCases) func palenqueLosesTheUnescoTagAndStaysAHistoricSite(_ source: FinalCatalogSource) throws {
        let c = try shipped(source)
        let p = try #require(c.place(id: ThirdPackage.palenque))
        #expect(p.interests.isEmpty, "\(p.interests)")
        #expect(p.categories == [.historicSites], "\(p.categories)")
        #expect(p.kind == .landmark && p.subtype == "historic_town" && p.countryCodes == ["CO"] && !p.retired)
        for scope in [Scope.global, .home] {
            let listed = c.categoryPlaces(in: scope, homeCountry: "CO", group: .unesco, enabled: Enabled.of([.unesco]), visitedIDs: [p.id])
            #expect(!listed.contains { $0.id == p.id }, "still in the UNESCO list of \(scope)")
        }
    }

    @Test func palenqueHasNoInterestsKeyInCatalogJSONAndNoInterestRowInTheDatabase() throws {
        let data = try Data(contentsOf: RepoPaths.scriptsData("catalog.json"))
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let places = try #require(root["places"] as? [[String: Any]])
        let p = try #require(places.first { $0["id"] as? String == ThirdPackage.palenque })
        #expect(p["interests"] == nil && p["interest"] == nil, "\(p)")
        #expect(try rows(bundled, "SELECT interest FROM place_interest WHERE place_id = '\(ThirdPackage.palenque)'").isEmpty)
    }

    @Test func palenqueKeepsItsFourOtherRatingRowsUnchanged() throws {
        let got = try rows(bundled, "SELECT scope, country, grp, printf('%.2f', score) FROM rps WHERE place_id = '\(ThirdPackage.palenque)' ORDER BY scope, grp")
        #expect(got == [["0", "", "", "5.63"], ["1", "CO", "", "7.08"], ["2", "", "historicSites", "6.28"], ["3", "CO", "historicSites", "7.40"]], "\(got)")
    }

    @Test(arguments: FinalCatalogSource.allCases) func tannerIsRenamedAndKeepsItsClassification(_ source: FinalCatalogSource) throws {
        let c = try shipped(source)
        let p = try #require(c.place(id: ThirdPackage.tanner))
        #expect(p.name == ThirdPackage.newName, "\(p.name)")
        #expect(p.id == ThirdPackage.tanner && c.canonicalID(p.id) == p.id)
        #expect(p.kind == .regional && p.subtype == "state_park" && p.countryCodes == ["US"] && p.region == "Georgia" && !p.retired)
        #expect(p.categories == [.stateAndRegionalParks])
    }

    @Test(arguments: [ThirdPackage.newName, ThirdPackage.oldName, "john tanner state park", "  John Tanner State Park "], FinalCatalogSource.allCases)
    func tannerIsFoundByTheNewAndTheOldName(_ query: String, _ source: FinalCatalogSource) throws {
        let c = try shipped(source)
        let enabled = Enabled.of(Set(CategorySets.stored))
        for (scope, home) in [(Scope.global, "US"), (.home, "US")] {
            let byKind = c.places(in: scope, homeCountry: home, kind: nil, query: query, featuredOnly: false, enabled: enabled)
            #expect(byKind.filter { $0.id == ThirdPackage.tanner }.count == 1, "\(scope) all kinds, '\(query)': \(byKind.map(\.name))")
            let byGroup = c.places(in: scope, homeCountry: home, group: .stateAndRegionalParks, query: query, featuredOnly: false, enabled: enabled)
            #expect(byGroup.filter { $0.id == ThirdPackage.tanner }.count == 1, "\(scope) group, '\(query)': \(byGroup.map(\.name))")
        }
    }

    /// The old name is only another way to search: Home scope still applies.
    @Test(arguments: FinalCatalogSource.allCases) func theOldNameDoesNotCrossTheHomeScope(_ source: FinalCatalogSource) throws {
        let c = try shipped(source)
        let found = c.places(in: .home, homeCountry: "GB", kind: nil, query: ThirdPackage.oldName, featuredOnly: false, enabled: Enabled.of())
        #expect(!found.contains { $0.id == ThirdPackage.tanner })
    }
}

// MARK: - Nothing else moved

struct CatalogThird20261225NothingElseMovedTests {
    @Test(arguments: FinalCatalogSource.allCases) func countsIDsAliasesAndRetiredPlacesAreUnchanged(_ source: FinalCatalogSource) throws {
        let c = try shipped(source)
        #expect(c.places.count == 22_961 && c.aliases.count == 59)
        #expect(c.places.filter(\.retired).count == 24)
        let ids = FinalFingerprint.fnv(c.places.map(\.id).joined(separator: "\n"))
        #expect(ids == "fe3bd490fbe59821", "digest \(ids)")
        let aliases = FinalFingerprint.fnv(c.aliases.map { "\($0.key)=\($0.value)" }.sorted().joined(separator: "\n"))
        #expect(aliases == "d8a703165ad425ef", "digest \(aliases)")
    }

    @Test(arguments: FinalCatalogSource.allCases) func everyOtherCardIsUnchanged(_ source: FinalCatalogSource) throws {
        let got = FinalFingerprint.classification(try shipped(source).places, excluding: ThirdPackage.catalogChanged
            .union(FourthPackage.catalogChanged).union(SkiAddition.idSet))
        // Fourth package: its six region cards and the 78 new ski resorts are pinned in CatalogFourth20261225Tests; value captured before it.
        #expect(got == "526d479333d1ee6f", "digest \(got)")
    }

    /// Both featured flags of every place, the six included (`rps_featured` of Palenque stays although its unesco rows go).
    @Test func noFeaturedFlagMoved() throws {
        let places = try shipped(.sqlite).places
        let rps = FinalFingerprint.featuredSet(places)
        #expect(rps == "dee0437532aa5ae1", "rps_featured digest \(rps)")
        let ai = FinalFingerprint.fnv(places.filter { $0.aiFeatured == true }.map(\.id).sorted().joined(separator: "\n"))
        #expect(ai == "2f17293b4edb9b97", "ai_featured digest \(ai)")
        #expect(places.first { $0.id == ThirdPackage.palenque }?.isFeatured == true)
    }

    @Test(arguments: ThirdPackage.candidates, FinalCatalogSource.allCases)
    func theFourCandidatesStayActive(_ id: String, _ source: FinalCatalogSource) throws {
        let p = try #require(try shipped(source).place(id: id))
        #expect(!p.retired)
    }

    @Test func onlyTheTwoUnescoRatingRowsAreGone() throws {
        #expect(try rows(bundled, "SELECT COUNT(*) FROM rps") == [["65595"]])
        #expect(try rows(bundled, "SELECT value FROM meta WHERE key = 'ratings_count'") == [["65595"]])
        let others = try rows(bundled, "SELECT scope, country, grp, place_id, score FROM rps WHERE place_id != '\(ThirdPackage.palenque)'")
        let got = FinalFingerprint.fnv(others.map { $0.joined(separator: "|") }.sorted().joined(separator: "\n"))
        #expect(got == "35acac6af9c1b1f4", "digest \(got)")
    }
}

// MARK: - A rebuild does not restore the old values

/// The correction tables the build applies (the assignment names them: Scripts/catalog_fixes_20261223.json for cards,
/// Scripts/details_blocklist.json for details fields that must not be bundled).
struct CatalogThird20261225RebuildTests {
    private func json(_ path: String) throws -> [String: Any] {
        let data = try Data(contentsOf: RepoPaths.root.appendingPathComponent(path))
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func fields(_ id: String) throws -> [String: [String: Any]] {
        let places = try #require(try json("Scripts/catalog_fixes_20261223.json")["places"] as? [String: [String: Any]])
        return places[id]?["fields"] as? [String: [String: Any]] ?? [:]
    }

    @Test func theCatalogCorrectionsRemoveTheUnescoTagForGood() throws {
        let change = try #require(try fields(ThirdPackage.palenque)["interests"], "no durable correction for Palenque")
        let after = change["after"]
        #expect(after is NSNull || (after as? [String])?.isEmpty == true, "\(String(describing: after))")
    }

    @Test func theCatalogCorrectionsKeepTheNewTannerName() throws {
        let change = try #require(try fields(ThirdPackage.tanner)["name"], "no durable correction for John Tanner")
        #expect(change["after"] as? String == ThirdPackage.newName)
    }

    @Test(arguments: [(ThirdPackage.riverGambia, "areaSquareKm"), (ThirdPackage.raineIsland, "areaSquareKm"), (ThirdPackage.seaLife, "inceptionYear")])
    func theDetailsBlocklistDropsTheRemovedField(_ id: String, _ field: String) throws {
        let drop = try #require(try json("Scripts/details_blocklist.json")["drop"] as? [String: [String]])
        #expect(drop[id]?.contains(field) == true, "\(id) \(field): \(drop[id] ?? [])")
    }
}
