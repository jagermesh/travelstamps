import Testing
import Foundation
@testable import TrailstampCore

/// Validates the bundled details file as data. Expected path: Trailstamp/Resources/details.json
/// (built by Scripts/build_details.py from Wikidata CC0 and English Wikipedia intros CC BY-SA 4.0;
/// loaded by path relative to the package root, not via Bundle).
struct DetailsDataTests {
    static let fileURL: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // TrailstampCoreTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // package root
        .appendingPathComponent("Trailstamp/Resources/details.json")

    private struct Root: Decodable { let details: [String: PlaceDetails] }

    /// All records keyed by place ID (the catalog type does not expose its keys).
    static func records() throws -> [String: PlaceDetails] {
        try JSONDecoder().decode(Root.self, from: Data(contentsOf: fileURL)).details
    }

    static func summaries() throws -> [(id: String, text: String, d: PlaceDetails)] {
        try records().compactMap { id, d in
            guard let s = d.summary, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return (id, s, d)
        }
    }

    // MARK: file and structure

    @Test func fileExistsAndIsUnder15MB() throws {
        let attrs = try FileManager.default.attributesOfItem(atPath: Self.fileURL.path)
        let size = try #require(attrs[.size] as? Int)
        #expect(size > 0)
        #expect(size < 15 * 1024 * 1024)
    }

    @Test func fileDecodesWithDetailsCatalogDecode() throws {
        let cat = try DetailsCatalog.decode(from: Data(contentsOf: Self.fileURL))
        let ids = try Self.records().keys
        #expect(!ids.isEmpty)
        for id in ids.prefix(50) { #expect(cat.details(for: id) != nil) }
    }

    @Test func everyDetailsIDIsAnActivePlaceInTheCatalog() throws {
        let active = Set(try CatalogDataTests.load().places.filter { !$0.retired }.map(\.id))
        let bad = try Self.records().keys.filter { !active.contains($0) }.sorted()
        #expect(bad.isEmpty, "unknown or retired ids (\(bad.count)): \(bad.prefix(8))")
    }

    // MARK: coverage thresholds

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

    @Test func summariesAreAtMost1200Characters() throws {
        let bad = try Self.summaries().filter { $0.text.count > 1200 }.map(\.id)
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
