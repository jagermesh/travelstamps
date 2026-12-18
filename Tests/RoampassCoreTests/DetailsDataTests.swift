import Testing
import Foundation
@testable import RoampassCore

/// Validates the bundled details database as data. Expected path: Roampass/Resources/details.sqlite
/// (schema 1, see DetailsSQLiteTests; built from Wikidata CC0 and English Wikipedia intros CC BY-SA 4.0;
/// loaded by path relative to the package root, not via Bundle). details.sqlite is the single source: nothing here reads details.json.
struct DetailsDataTests {
    static let packageRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // RoampassCoreTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // package root
    static let sqliteURL: URL = packageRoot.appendingPathComponent("Roampass/Resources/details.sqlite")
    static var fileURL: URL { sqliteURL }

    /// All records keyed by place ID, read from the SQLite file (a malformed row fails the test that asks for them).
    static func records() throws -> [String: PlaceDetails] {
        let catalog = try DetailsCatalog(sqliteURL: sqliteURL)
        var out: [String: PlaceDetails] = [:]
        var malformed: [String] = []
        catalog.forEachRecord { id, d in if let d { out[id] = d } else { malformed.append(id) } }
        try #require(malformed.isEmpty, "malformed rows: \(malformed.prefix(5))")
        return out
    }

    static func summaries() throws -> [(id: String, text: String, d: PlaceDetails)] {
        try records().compactMap { id, d in
            guard let s = d.summary, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return (id, s, d)
        }
    }

    // MARK: file and structure

    /// Replaces fileExistsAndIsUnder15MB (the 15 MiB limit was for details.json). Measured 17,514,496 bytes (page_size 8192, 20,508 rows);
    /// the bounds leave room for the catalog to grow or shrink by about a third.
    @Test func sqliteFileExistsAndHasAReasonableSize() throws {
        let attrs = try FileManager.default.attributesOfItem(atPath: Self.sqliteURL.path)
        let size = try #require(attrs[.size] as? Int)
        #expect(size > 12_000_000, "details.sqlite size \(size)")
        #expect(size < 24_000_000, "details.sqlite size \(size)")
    }

    @Test func fileOpensWithDetailsCatalogSQLiteInit() throws {
        let cat = try DetailsCatalog(sqliteURL: Self.sqliteURL)
        let ids = try Self.records().keys
        #expect(!ids.isEmpty && cat.count == ids.count)
        for id in ids.prefix(50) { #expect(cat.details(for: id) != nil) }
    }

    @Test func everyDetailsIDIsAnActivePlaceInTheCatalog() throws {
        let active = Set(try CatalogDataTests.load().places.filter { !$0.retired }.map(\.id))
        let bad = try Self.records().keys.filter { !active.contains($0) }.sorted()
        #expect(bad.isEmpty, "unknown or retired ids (\(bad.count)): \(bad.prefix(8))")
    }

    // MARK: coverage thresholds

    /// 21,312 records (+460 big cities; 20,852 with the three Richmond museums; 20,562 before the museum batch; 20,508 after the duplicate cleanup; 95 places still have no record).
    @Test func theDetailsDatabaseHasTheExpectedRecordCount() throws {
        let n = try Self.records().count
        #expect(n == 21_312, "records = \(n)")
    }

    /// The four owner landmarks (Chichen Itza, Persepolis, Teotihuacan, Hagia Sophia) each have Wikidata (CC0 1.0) and Wikipedia
    /// (CC BY-SA 4.0) sources.
    @Test func theFourNewOwnerLandmarksHaveDetailsWithWikidataAndWikipediaSources() throws {
        let recs = try Self.records()
        for (id, name) in [("wd:Q5859", "Chichen Itza"), ("wd:Q129072", "Persepolis"), ("wd:Q172613", "Teotihuacan"), ("wd:Q12506", "Hagia Sophia")] {
            let d = try #require(recs[id], "\(name) \(id) has no details record")
            #expect(d.sources.contains { $0.name == "Wikidata" && $0.license == "CC0 1.0" }, "\(name): sources \(d.sources.map(\.name))")
            #expect(d.sources.contains { $0.name.contains("Wikipedia") && $0.license == "CC BY-SA 4.0" }, "\(name): sources \(d.sources.map(\.name))")
        }
    }

    @Test func atLeast4000PlacesHaveDetails() throws {
        let n = try Self.records().count
        #expect(n >= 4000, "records = \(n)")
    }

    @Test func atLeast2500RecordsHaveASummary() throws {
        let n = try Self.summaries().count
        #expect(n >= 2500, "summaries = \(n)")
    }

    @Test func atLeast2000RecordsHaveAWebsite() throws {
        let n = try Self.records().values.filter { !($0.website ?? "").isEmpty }.count
        #expect(n >= 2000, "websites = \(n)")
    }

    @Test func atLeast1500RecordsHaveInceptionYear() throws {
        let n = try Self.records().values.filter { $0.inceptionYear != nil }.count
        #expect(n >= 1500, "inceptionYear = \(n)")
    }

    @Test func atLeast1000RecordsHaveArea() throws {
        let n = try Self.records().values.filter { $0.areaSquareKm != nil }.count
        #expect(n >= 1000, "areaSquareKm = \(n)")
    }

    // MARK: attribution

    @Test func everySummaryCarriesAWikipediaAttribution() throws {
        let bad = try Self.summaries().filter { item in
            !item.d.sources.contains {
                $0.name.contains("Wikipedia") && $0.license == "CC BY-SA 4.0"
                    && $0.url.hasPrefix("https://en.wikipedia.org/wiki/")
            }
        }.map(\.id)
        #expect(bad.isEmpty, "summaries without Wikipedia attribution (\(bad.count)): \(bad.prefix(8))")
    }

    @Test func everyWikidataDerivedFieldSetCarriesAWikidataAttribution() throws {
        let bad = try Self.records().filter { _, d in
            let derived = d.inceptionYear != nil || d.website != nil || d.areaSquareKm != nil
                || d.elevationMeters != nil || d.annualVisitors != nil || d.unescoYear != nil
                || d.managedBy != nil || d.shortDescription != nil || d.phone != nil || d.email != nil
            guard derived else { return false }
            return !d.sources.contains { $0.name == "Wikidata" && $0.license == "CC0 1.0" }
        }.map(\.key)
        #expect(bad.isEmpty, "missing Wikidata attribution (\(bad.count)): \(bad.sorted().prefix(8))")
    }

    // MARK: summary text

    /// Was summariesAreAtMost1200Characters (the old 450-character cut). Summaries are full Wikipedia lead text now; the ceiling is
    /// a sanity bound over the measured maximum of 1,359 characters (p99 877, 143 over 900, 10 over 1,200).
    @Test func summariesAreAtMost1500Characters() throws {
        let bad = try Self.summaries().filter { $0.text.count > 1500 }.map(\.id)
        #expect(bad.isEmpty, "too long (\(bad.count)): \(bad.prefix(8))")
    }

    @Test func summariesEndWithSentencePunctuation() throws {
        let closers = CharacterSet(charactersIn: "\"')]”’»")
        let bad = try Self.summaries().filter { item in
            var scalars = Array(item.text.trimmingCharacters(in: .whitespacesAndNewlines).unicodeScalars)
            while let l = scalars.last, closers.contains(l) { scalars.removeLast() }
            guard let last = scalars.last else { return true }
            return !".!?".unicodeScalars.contains(last)
        }.map(\.id)
        #expect(bad.isEmpty, "no sentence end (\(bad.count)): \(bad.prefix(8))")
    }

    @Test func summariesHaveNoCitationMarkersOrNewlines() throws {
        let marker = try Regex(#"\[\s*(\d+|[a-z]|citation needed|note \d+)\s*\]"#).ignoresCase()
        let bad = try Self.summaries().filter {
            $0.text.contains("\n") || $0.text.contains("\r") || $0.text.contains(marker)
        }.map(\.id)
        #expect(bad.isEmpty, "markers/newlines (\(bad.count)): \(bad.prefix(8))")
    }

    // MARK: links and contacts

    @Test func websitesAreHTTPOrHTTPSWithAHost() throws {
        let bad = try Self.records().filter { _, d in
            guard let w = d.website else { return false }
            guard let c = URLComponents(string: w), let s = c.scheme?.lowercased(),
                  s == "http" || s == "https", let h = c.host, !h.isEmpty else { return true }
            return false
        }.map(\.key)
        #expect(bad.isEmpty, "bad websites (\(bad.count)): \(bad.sorted().prefix(8))")
    }

    @Test func phonesHaveAtLeastSixDigits() throws {
        let bad = try Self.records().filter { _, d in
            guard let p = d.phone else { return false }
            return p.filter(\.isNumber).count < 6
        }.map(\.key)
        #expect(bad.isEmpty, "bad phones (\(bad.count)): \(bad.sorted().prefix(8))")
    }

    @Test func emailsHaveLocalPartAndDomainWithDot() throws {
        let bad = try Self.records().filter { _, d in
            guard let e = d.email else { return false }
            let parts = e.split(separator: "@", omittingEmptySubsequences: false)
            return parts.count != 2 || parts[0].isEmpty || !parts[1].contains(".") || e.contains(where: \.isWhitespace)
        }.map(\.key)
        #expect(bad.isEmpty, "bad emails (\(bad.count)): \(bad.sorted().prefix(8))")
    }

    // MARK: well-known places

    @Test func everyOfficialUSNationalParkHasASummaryAndAWebsite() throws {
        let recs = try Self.records()
        let parks = try CatalogQualityTests.active().filter { $0.kind == .national && $0.countryCodes.contains("US") }
        var missing: [String] = []
        for base in CatalogQualityTests.usParkBases {
            let names = CatalogQualityTests.acceptedNames(for: base)
            let ok = parks.filter { names.contains($0.name) }.contains { p in
                guard let d = recs[p.id] else { return false }
                return !(d.summary ?? "").isEmpty && !(d.website ?? "").isEmpty
            }
            if !ok { missing.append(base) }
        }
        #expect(missing.isEmpty, "parks without summary+website (\(missing.count)): \(missing)")
    }

    @Test func eiffelTowerAndTajMahalHaveASummary() throws {
        let recs = try Self.records()
        let places = try CatalogQualityTests.active()
        for name in ["Eiffel Tower", "Taj Mahal"] {
            let candidates = places.filter { $0.name == name }
            #expect(!candidates.isEmpty, "\(name) not in catalog")
            let ok = candidates.contains { !(recs[$0.id]?.summary ?? "").isEmpty }
            #expect(ok, "\(name) has no summary")
        }
    }
}
