import Testing
import Foundation
@testable import RoampassCore

/// Validates the bundled details database as data. Expected path: Scripts/data/details.sqlite
/// (schema 1, see DetailsSQLiteTests; built from Wikidata CC0 and English Wikipedia intros CC BY-SA 4.0;
/// loaded by path relative to the package root, not via Bundle). details.sqlite is the single source: nothing here reads details.json.
/// The one place that knows where repo files live. The catalog build sources (catalog.json, details.sqlite, geo.json, outlines.json,
/// stories.json) are in Scripts/data/; only the bundled database roampass.sqlite ships in Roampass/Resources/.
enum RepoPaths {
    static let root: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // RoampassCoreTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // package root
    /// A catalog build-source file under Scripts/data/.
    static func scriptsData(_ name: String) -> URL { root.appendingPathComponent("Scripts/data/\(name)") }
    /// The bundled app database (the only data file the app target ships).
    static let bundledDatabase: URL = root.appendingPathComponent("Roampass/Resources/roampass.sqlite")
    static let resourcesDirectory: URL = root.appendingPathComponent("Roampass/Resources", isDirectory: true)
}

struct DetailsDataTests {
    static let packageRoot: URL = RepoPaths.root
    static let sqliteURL: URL = RepoPaths.scriptsData("details.sqlite")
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

    /// Replaces fileExistsAndIsUnder15MB (the 15 MiB limit was for details.json). Measured 19,013,632 bytes (page_size 8192, 21,312 rows, with the fun-facts fields);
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

    /// 22,839 records (22,512 plus the 326 US ski resorts of 2026-12-23 that have a record, and the older Volcan Mombacho) after audit phase 3 and the retirement of Stone Bridge wd:Q12367079 (22,513 before; 22,468 after phase 2; 21,752 after phase 1);
    /// retired and aliased places carry no record.
    @Test func theDetailsDatabaseHasTheExpectedRecordCount() throws {
        let n = try Self.records().count
        #expect(n == 22_839, "records = \(n)")
    }

    /// The archived Stone Bridge has no details record; the 22,839 others are all still there (22,513 before the retirement, plus the 326 new US ski resorts with a record and the older Parque nacional Volcan Mombacho, minus the retired one).
    @Test func theRetiredStoneBridgeHasNoDetailsRecordAndNoOtherRecordIsLost() throws {
        let recs = try Self.records()
        #expect(recs["wd:Q12367079"] == nil)
        #expect(recs.count == 22_513 + 327 - 1)
        let catalog = try CatalogDataTests.load()
        #expect(catalog.place(id: "wd:Q12367079")?.retired == true)
        // Every record belongs to an active place, so exactly the retired card's record is gone.
        #expect(Set(recs.keys).isSubset(of: Set(catalog.places.filter { !$0.retired }.map(\.id))))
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
        #expect(n >= 12_000, "inceptionYear = \(n)")   // measured 12,256 (Wikidata inception, BCE and coarse years included)
    }

    @Test func atLeast1000RecordsHaveArea() throws {
        let n = try Self.records().values.filter { $0.areaSquareKm != nil }.count
        #expect(n >= 10_000, "areaSquareKm = \(n)")   // measured 10,471 with 1000 or more; areas under 0.05 km² are not stored
    }

    // MARK: attribution

    /// The credit of a text we wrote ourselves (owner decision 2026-12-25, `details` in Scripts/owner_landmarks.json).
    static let ownTextSource = Attribution(name: "Roampass", license: "Original text", url: "")
    /// The only record with our own text.
    static let ownTextID = "wd:Q1374774"

    /// Every summary is from Wikipedia and says so; the one exception is our own text, credited to us alone.
    @Test func everySummaryCarriesAWikipediaAttribution() throws {
        let summaries = try Self.summaries()
        let ours = summaries.filter { $0.d.sources == [Self.ownTextSource] }.map(\.id)
        #expect(ours == [Self.ownTextID], "records with our own text: \(ours.sorted().prefix(8))")
        let bad = summaries.filter { item in
            item.d.sources != [Self.ownTextSource] && !item.d.sources.contains {
                $0.name.contains("Wikipedia") && $0.license == "CC BY-SA 4.0"
                    && $0.url.hasPrefix("https://en.wikipedia.org/wiki/")
            }
        }.map(\.id)
        #expect(bad.isEmpty, "summaries without Wikipedia attribution (\(bad.count)): \(bad.prefix(8))")
    }

    /// A record credited to Roampass alone holds nothing from Wikipedia, so it links to no article.
    @Test func aRecordWhoseOnlySourceIsRoampassHasNoWikipediaURL() throws {
        let ours = try Self.records().filter { _, d in !d.sources.isEmpty && d.sources.allSatisfy { $0.name == "Roampass" } }
        #expect(ours.keys.sorted() == [Self.ownTextID])
        let bad = ours.filter { _, d in
            d.wikipediaURL != nil || d.sources.contains { $0.url.lowercased().contains("wikipedia.org") }
        }.map(\.key)
        #expect(bad.isEmpty, "our own records with a Wikipedia url: \(bad.sorted())")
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

    // MARK: fun facts

    private static func newFieldNames(_ d: PlaceDetails) -> [String] {
        var out: [String] = []
        if d.population != nil { out.append("population") }
        if d.populationYear != nil { out.append("populationYear") }
        if d.inceptionPrecision != nil { out.append("inceptionPrecision") }
        if d.openedYear != nil { out.append("openedYear") }
        if d.namedAfter != nil { out.append("namedAfter") }
        if d.architect != nil { out.append("architect") }
        if d.architecturalStyle != nil { out.append("architecturalStyle") }
        if d.heightMeters != nil { out.append("heightMeters") }
        if d.floors != nil { out.append("floors") }
        if d.lengthMeters != nil { out.append("lengthMeters") }
        if d.highestPoint != nil { out.append("highestPoint") }
        if d.prominenceMeters != nil { out.append("prominenceMeters") }
        if d.nickname != nil { out.append("nickname") }
        if d.motto != nil { out.append("motto") }
        return out
    }

    /// Records with a value per new field, measured 2026-12 (population 3,963, namedAfter 2,314, openedYear 1,410, architect 921, architecturalStyle 756,
    /// heightMeters 661, highestPoint 248, inceptionPrecision 232, prominenceMeters 188, lengthMeters 129, motto 95, floors 86, nickname 70);
    /// the bands leave room of about a quarter for data refreshes.
    @Test func everyFunFactFieldHasTheExpectedCoverage() throws {
        let all = try Self.records().values
        let bands: [(String, (PlaceDetails) -> Bool, ClosedRange<Int>)] = [
            ("population", { $0.population != nil }, 3_000...4_900), ("namedAfter", { $0.namedAfter != nil }, 1_750...2_900),
            ("openedYear", { $0.openedYear != nil }, 1_050...1_800), ("architect", { $0.architect != nil }, 690...1_150),
            ("architecturalStyle", { $0.architecturalStyle != nil }, 570...950), ("heightMeters", { $0.heightMeters != nil }, 500...830),
            ("highestPoint", { $0.highestPoint != nil }, 185...310), ("inceptionPrecision", { $0.inceptionPrecision != nil }, 175...290),
            ("prominenceMeters", { $0.prominenceMeters != nil }, 140...235), ("lengthMeters", { $0.lengthMeters != nil }, 95...165),
            ("motto", { $0.motto != nil }, 70...120), ("floors", { $0.floors != nil }, 65...110), ("nickname", { $0.nickname != nil }, 50...90),
        ]
        for (name, has, band) in bands {
            let n = all.filter(has).count
            #expect(band.contains(n), "\(name) = \(n), expected \(band)")
        }
    }

    @Test func everyPopulationHasItsYearAndTheOtherWayRound() throws {
        let bad = try Self.records().filter { _, d in (d.population == nil) != (d.populationYear == nil) }.map(\.key)
        #expect(bad.isEmpty, "population / populationYear mismatch (\(bad.count)): \(bad.sorted().prefix(8))")
    }

    @Test func populationAndYearsAreSane() throws {
        let year = Calendar.current.component(.year, from: Date())
        for (id, d) in try Self.records() {
            if let p = d.population { #expect(p > 0 && p < 100_000_000, "\(id) population \(p)") }
            if let y = d.populationYear { #expect((1800...year).contains(y), "\(id) populationYear \(y)") }
            if let y = d.openedYear { #expect((1...year).contains(y), "\(id) openedYear \(y)") }
            if let p = d.inceptionPrecision { #expect(p == "century" || p == "millennium", "\(id) precision \(p)") }
        }
    }

    @Test func inceptionYearsReachBackToBCE() throws {
        let years = try Self.records().values.compactMap(\.inceptionYear)
        let negative = years.filter { $0 < 0 }.count
        #expect((100...170).contains(negative), "negative inceptionYear = \(negative)")   // measured 133
        #expect(!years.contains(0), "there is no year 0")
        #expect(years.allSatisfy { $0 <= Calendar.current.component(.year, from: Date()) })
    }

    @Test func aCoarsePrecisionComesWithAYear() throws {
        let bad = try Self.records().filter { _, d in d.inceptionPrecision != nil && d.inceptionYear == nil }.map(\.key)
        #expect(bad.isEmpty, "precision without a year: \(bad.sorted().prefix(8))")
    }

    @Test func everyRecordWithAFunFactListsWikidataAsASource() throws {
        let bad = try Self.records().filter { _, d in
            !Self.newFieldNames(d).isEmpty && !d.sources.contains { $0.name == "Wikidata" && $0.license == "CC0 1.0" }
        }.map(\.key)
        #expect(bad.isEmpty, "fun facts without a Wikidata source (\(bad.count)): \(bad.sorted().prefix(8))")
    }

    @Test func funFactTextsAreCleanAndNicknamesAndMottosAreShort() throws {
        for (id, d) in try Self.records() {
            for (name, text) in [("namedAfter", d.namedAfter), ("architect", d.architect), ("architecturalStyle", d.architecturalStyle),
                                 ("highestPoint", d.highestPoint), ("nickname", d.nickname), ("motto", d.motto)] {
                guard let text else { continue }
                #expect(text == text.trimmingCharacters(in: .whitespacesAndNewlines) && !text.isEmpty, "\(id) \(name) '\(text)'")
                #expect(!text.contains("\n"), "\(id) \(name) has a line break")
            }
            if let n = d.nickname { #expect(n.count <= 80, "\(id) nickname has \(n.count) characters") }
            if let m = d.motto { #expect(m.count <= 80, "\(id) motto has \(m.count) characters") }
        }
    }

    @Test func noStoredAreaIsTiny() throws {
        let bad = try Self.records().filter { _, d in (d.areaSquareKm ?? 1) < 0.05 }.map(\.key)
        #expect(bad.isEmpty, "areas under 0.05 km² must be dropped (\(bad.count)): \(bad.sorted().prefix(8))")
    }

    @Test func thePisaAndNeuschwansteinAreasAreGoneAndTheirOtherFactsStay() throws {
        let records = try Self.records()
        for id in ["wd:Q39054", "wd:Q4152"] {
            let d = try #require(records[id], "\(id)")
            #expect(d.areaSquareKm == nil, "\(id)")
            #expect(d.heightMeters != nil, "\(id) height")
        }
    }

    @Test func everyRecordWithDisplayableDataShowsAtLeastOneRowInBothUnits() throws {
        for (id, d) in try Self.records() where !Self.newFieldNames(d).isEmpty && d.population != nil {
            #expect(d.facts(unit: .metric).contains { $0.label == "Population" }, "\(id)")
            #expect(d.facts(unit: .imperial).contains { $0.label == "Population" }, "\(id)")
        }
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
