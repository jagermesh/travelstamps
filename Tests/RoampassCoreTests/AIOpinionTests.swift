import Testing
import Foundation
@testable import RoampassCore

// "AI opinion ratings" stored in the catalog (display and data only; nothing in the app's behaviour uses them yet).
// Data format: each place has an optional key "ai": {"claude": [f, rg, rgc, rc, rcc], "gpt": [f, rg, rgc, rc, rcc]}; exactly 5
// numbers per model in that order: f (0 or 1), rg global rating 0-10, rgc global within category, rc within country, rcc country
// within category; at most one decimal. A model key may be missing, the whole "ai" key may be missing.
// Assumed Core API (names are mine):
//   struct AIOpinion: Hashable, Sendable, Codable { let featured: Bool; let globalRating, categoryRating, countryRating,
//                                                    countryCategoryRating: Double }   // f, rg, rgc, rc, rcc
//   struct PlaceOpinions: Hashable, Sendable, Codable { let claude: AIOpinion?; let gpt: AIOpinion? }
//   Place.opinions: PlaceOpinions            // never nil itself; both models nil when "ai" is absent
// Malformed input (an array that does not hold exactly 5 numbers, a non-array, a non-number, f not 0/1) is treated as nil FOR THAT
// MODEL and never fails the decode of the place or of the catalog.
struct AIOpinionTests {
    private static func place(id: String = "p", ai: String?, feat: Bool = true) -> String {
        "{\"id\":\"\(id)\",\"name\":\"Name \(id)\",\"countryCodes\":[\"US\"],\"kind\":\"landmark\",\"subtype\":\"tower\","
            + "\"biome\":\"forest\",\"latitude\":10,\"longitude\":20,\"pop\":50"
            + (feat ? "" : ",\"rps_featured\":false") + (ai.map { ",\"ai\":\($0)" } ?? "") + "}"
    }
    private func load(_ ai: String?, feat: Bool = true) throws -> Place {
        let c = try TestFixtures.catalog(places: [Self.place(ai: ai, feat: feat)])
        return try #require(c.place(id: "p"))
    }

    // MARK: Decoding

    @Test func bothModelsDecodeInTheFixedOrder() throws {
        let p = try load(#"{"claude":[1,8.5,9.0,9.8,10.0],"gpt":[0,3.0,4.0,1.5,2.5]}"#)
        #expect(p.opinions.claude == AIOpinion(featured: true, globalRating: 8.5, categoryRating: 9.0, countryRating: 9.8, countryCategoryRating: 10.0))
        #expect(p.opinions.gpt == AIOpinion(featured: false, globalRating: 3.0, categoryRating: 4.0, countryRating: 1.5, countryCategoryRating: 2.5))
    }

    @Test func absentKeysGiveNil() throws {
        let none = try load(nil)
        #expect(none.opinions.claude == nil && none.opinions.gpt == nil)
        let onlyClaude = try load(#"{"claude":[1,5,5,5,5]}"#)
        #expect(onlyClaude.opinions.claude != nil && onlyClaude.opinions.gpt == nil)
        let onlyGPT = try load(#"{"gpt":[0,1,1,1,1]}"#)
        #expect(onlyGPT.opinions.claude == nil && onlyGPT.opinions.gpt != nil)
        let empty = try load("{}")
        #expect(empty.opinions.claude == nil && empty.opinions.gpt == nil)
    }

    @Test(arguments: ["[]", "[1]", "[1,2,3,4]", "[1,2,3,4,5,6]", "\"x\"", "7", "null", "{}", "[1,\"a\",3,4,5]", "[2,5,5,5,5]", "[-1,5,5,5,5]", "[1,10.5,5,5,5]", "[1,5,5,5,11]"])
    func aMalformedModelIsNilAndNeverBreaksTheDecode(_ bad: String) throws {
        let p = try load("{\"claude\":\(bad),\"gpt\":[1,6.5,6.5,6.5,6.5]}")
        #expect(p.opinions.claude == nil, "claude: \(bad)")
        #expect(p.opinions.gpt?.globalRating == 6.5, "the other model is unaffected")
        #expect(p.name == "Name p")
    }

    @Test(arguments: ["\"nope\"", "[1,2,3]", "7", "null", "[]"])
    func aMalformedAiKeyIsNilAndNeverBreaksTheCatalog(_ bad: String) throws {
        let c = try TestFixtures.catalog(places: [Self.place(id: "a", ai: bad), Self.place(id: "b", ai: #"{"claude":[1,5,5,5,5]}"#)])
        #expect(c.places.count == 2)
        #expect(try #require(c.place(id: "a")).opinions == PlaceOpinions(claude: nil, gpt: nil))
        #expect(try #require(c.place(id: "b")).opinions.claude?.globalRating == 5)
    }

    @Test func ratingsKeepOneDecimalAndTheBoundaries() throws {
        let p = try load(#"{"claude":[0,0,0,0,0],"gpt":[1,10,10.0,0.1,9.9]}"#)
        #expect(p.opinions.claude == AIOpinion(featured: false, globalRating: 0, categoryRating: 0, countryRating: 0, countryCategoryRating: 0))
        #expect(p.opinions.gpt?.globalRating == 10 && p.opinions.gpt?.countryRating == 0.1 && p.opinions.gpt?.countryCategoryRating == 9.9)
    }

    @Test func theOpinionsSurviveAnEncodeDecodeRoundTrip() throws {
        let p = try load(#"{"claude":[1,8.5,9.0,9.8,10.0]}"#)
        let back = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(p))
        #expect(back.opinions == p.opinions && back == p)
    }

    // MARK: Existing behaviour does not change

    /// The same catalog with and without opinions (including opposite featured opinions) behaves identically.
    @Test func featuredSearchScopingAndStatsIgnoreTheOpinions() throws {
        let withAI = ["{\"id\":\"a\",\"name\":\"Alpha Tower\",\"countryCodes\":[\"US\"],\"kind\":\"landmark\",\"subtype\":\"tower\",\"biome\":\"forest\",\"latitude\":1,\"longitude\":2,\"pop\":90,\"ai\":{\"claude\":[0,1,1,1,1],\"gpt\":[0,1,1,1,1]}}",
                      "{\"id\":\"b\",\"name\":\"Beta Park\",\"countryCodes\":[\"FR\"],\"kind\":\"national\",\"subtype\":\"national_park\",\"biome\":\"forest\",\"latitude\":3,\"longitude\":4,\"pop\":10,\"rps_featured\":false,\"ai\":{\"claude\":[1,10,10,10,10],\"gpt\":[1,10,10,10,10]}}",
                      "{\"id\":\"c\",\"name\":\"Gamma Castle\",\"countryCodes\":[\"US\"],\"kind\":\"landmark\",\"subtype\":\"castle\",\"biome\":\"forest\",\"latitude\":5,\"longitude\":6,\"pop\":40}"]
        let withoutAI = withAI.map { s -> String in
            guard let r = s.range(of: ",\"ai\":") else { return s }
            return String(s[..<r.lowerBound]) + "}"
        }
        let a = try TestFixtures.catalog(places: withAI), b = try TestFixtures.catalog(places: withoutAI)
        #expect(a.places.map(\.id) == b.places.map(\.id) && a.places.map(\.isFeatured) == b.places.map(\.isFeatured))
        #expect(a.places.map(\.kindCategory) == b.places.map(\.kindCategory))
        for scope in [Scope.global, .home] {
            #expect(a.places(in: scope, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of()).map(\.id)
                    == b.places(in: scope, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of()).map(\.id))
            #expect(a.places(in: scope, homeCountry: "US", kind: nil, query: "a", enabled: Enabled.of()).map(\.id) == b.places(in: scope, homeCountry: "US", kind: nil, query: "a", enabled: Enabled.of()).map(\.id))
            #expect(a.popular(in: scope, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of()).map(\.id)
                    == b.popular(in: scope, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of()).map(\.id))
        }
        #expect(Progress.summary(catalog: a, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of()) == Progress.summary(catalog: b, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of()))
        #expect(try #require(a.place(id: "b")).isFeatured == false, "the model's featured opinion does not make a place featured")
    }

    // MARK: Real bundled catalog (DATA-BOUND: red until the catalog agent writes the "ai" key)

    private static let repoRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private struct OpinionFile: Decodable {
        struct Row: Decodable { let f: Double; let rg: Double; let rgc: Double; let rc: Double; let rcc: Double }
        let places: [String: Row]
    }
    private func file(_ name: String) throws -> OpinionFile {
        try JSONDecoder().decode(OpinionFile.self, from: Data(contentsOf: Self.repoRoot.appendingPathComponent("Scripts/opinions/\(name).json")))
    }

    /// Claude scored every place; GPT scored the first 20,339 of the original list (20,335 of them still in the catalog after 4 duplicates were aliased away). The 268 places added later (film locations and the owner's
    /// landmarks) have a Claude opinion only. Which places lack a GPT opinion is derived from the GPT file, not hard-coded.
    @Test func everyRealPlaceHasAClaudeOpinionAndAGPTOneExactlyWhereTheFileHasIt() throws {
        let c = try CatalogDataTests.load()
        let gptFile = try file("gpt-6.2").places
        // The 327 US ski resorts of 2026-12-23 are the only places without opinions (owner decision: empty ratings for now); see NewUSSkiPlacesTests.
        let newSki = NewUSSkiPlaces.ids(c.places)
        #expect(newSki.count == NewUSSkiPlaces.count)
        let missingClaude = c.places.filter { $0.opinions.claude == nil && !newSki.contains($0.id) }
        #expect(missingClaude.isEmpty, "\(missingClaude.count) places without a Claude opinion, e.g. \(missingClaude.prefix(3).map(\.id))")
        let wrongGPT = c.places.filter { !newSki.contains($0.id) && ($0.opinions.gpt != nil) != (gptFile[$0.id] != nil) }
        #expect(wrongGPT.isEmpty, "GPT opinion present iff the file has the place: \(wrongGPT.prefix(3).map(\.id)) (\(wrongGPT.count))")
        let withGPT = c.places.filter { $0.opinions.gpt != nil }.count
        #expect(c.places.filter { newSki.contains($0.id) && ($0.opinions.gpt != nil || gptFile[$0.id] != nil) }.isEmpty, "a new ski resort has a GPT opinion")
        // The opinion files still carry 24 ids the catalog dropped (all aliased: 16 from earlier batches and audit phase 1 plus 8 duplicate pairs merged in phase 2); every other place is in both.
        let dropped = Set(gptFile.keys).subtracting(c.places.map(\.id))
        #expect(dropped.count == 24 && dropped.isSubset(of: Set(c.aliases.keys)), "file ids not in the catalog: \(dropped.sorted())")
        let live = c.places.filter { !$0.retired }
        #expect(withGPT == gptFile.count - dropped.count, "places with a GPT opinion: \(withGPT), file \(gptFile.count), dropped \(dropped.count)")
        #expect((21_900...23_200).contains(live.count), "live places: \(live.count)")   // measured 22,566 after audit phase 2 (21,850 before)
        // Both models cover every live place now (GPT batch 0093 merged, audit phase 3): none is Claude-only any more.
        let withoutGPT = live.filter { $0.opinions.gpt == nil && !newSki.contains($0.id) }.map(\.id)
        #expect(withoutGPT.isEmpty, "live places without a GPT opinion: \(withoutGPT.prefix(3)) (\(withoutGPT.count))")
        // Every entry of `c.places` is checked here (retired ones included, if there were any); the counts above are of live places.
        for p in c.places where !newSki.contains(p.id) {
            for o in [p.opinions.claude, p.opinions.gpt].compactMap({ $0 }) {
                let r = [o.globalRating, o.categoryRating, o.countryRating, o.countryCategoryRating]
                guard r.allSatisfy({ (0...10).contains($0) && abs(($0 * 10).rounded() - $0 * 10) < 1e-9 }) else {
                    Issue.record("\(p.id) \(p.name): ratings out of range or with more than one decimal: \(r)"); return
                }
            }
        }
    }

    @Test(arguments: ["wd:Q1259626", "wd:Q7473516", "wd:Q13464", "wd:Q180402", "wd:Q649"])
    func pinnedPlacesMatchTheOpinionFiles(_ id: String) throws {
        let c = try CatalogDataTests.load()
        let p = try #require(c.place(id: id), "\(id) missing")
        for (key, name) in [("claude", "claude-sonnet"), ("gpt", "gpt-6.2")] {
            let row = try #require(try file(name).places[id], "\(id) missing in \(name).json")
            let o = try #require(key == "claude" ? p.opinions.claude : p.opinions.gpt, "\(id) has no \(key) opinion in the catalog")
            #expect(o.featured == (row.f == 1) && o.globalRating == row.rg && o.categoryRating == row.rgc
                    && o.countryRating == row.rc && o.countryCategoryRating == row.rcc, "\(id) \(key): \(o) vs \(row)")
        }
    }

    @Test func theCatalogMatchesTheOpinionFilesForEveryPlace() throws {
        let c = try CatalogDataTests.load()
        let claude = try file("claude-sonnet").places, gpt = try file("gpt-6.2").places
        var bad: [String] = []
        let newSki = NewUSSkiPlaces.ids(c.places)
        #expect(claude.keys.allSatisfy { !newSki.contains($0) } && gpt.keys.allSatisfy { !newSki.contains($0) }, "the opinion files know no new ski resort")
        for p in c.places where !newSki.contains(p.id) {
            // A place missing from the GPT file has no GPT opinion in the catalog either (checked above); only Claude is compared.
            guard let a = p.opinions.claude, let x = claude[p.id] else { bad.append(p.id); continue }
            if gpt[p.id] == nil {
                if p.opinions.gpt != nil || !(a.featured == (x.f == 1) && a.globalRating == x.rg && a.categoryRating == x.rgc
                    && a.countryRating == x.rc && a.countryCategoryRating == x.rcc) { bad.append(p.id) }
                continue
            }
            guard let b = p.opinions.gpt, let y = gpt[p.id] else { bad.append(p.id); continue }
            let sameClaude = a.featured == (x.f == 1) && a.globalRating == x.rg && a.categoryRating == x.rgc
                && a.countryRating == x.rc && a.countryCategoryRating == x.rcc
            let sameGPT = b.featured == (y.f == 1) && b.globalRating == y.rg && b.categoryRating == y.rgc
                && b.countryRating == y.rc && b.countryCategoryRating == y.rcc
            if !(sameClaude && sameGPT) { bad.append(p.id) }
        }
        #expect(bad.isEmpty, "\(bad.count) places differ from the opinion files, e.g. \(bad.prefix(5))")
    }
}
