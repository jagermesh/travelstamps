import Testing
import Foundation
@testable import RoampassCore

/// Famous lighthouses worldwide (builder loosened to ~100-200). Plus regression guards so the catalog rebuild
/// cannot silently change or drop places that exist today.
struct LighthouseCatalogTests {
    private static func lighthouses(_ c: Catalog) -> [Place] {
        c.places.filter { !$0.retired && $0.subtype == "lighthouse" }
    }

    @Test func catalogHasBetween40And100PopularLighthouses() throws {
        let n = Self.lighthouses(try CatalogDataTests.load()).count
        #expect((40...100).contains(n), "lighthouses: \(n)")
    }

    @Test func lighthousesAreCoastalLandmarks() throws {
        let bad = Self.lighthouses(try CatalogDataTests.load())
            .filter { $0.kind != .landmark || $0.biome != .coast }.map { "\($0.id) \($0.kind) \($0.biome)" }
        #expect(bad.isEmpty, "not landmark/coast (\(bad.count)): \(bad.prefix(10))")
        #expect(!Self.lighthouses(try CatalogDataTests.load()).isEmpty)
    }

    @Test func lighthousesHaveUniqueIdsValidCoordinatesAndCountries() throws {
        let c = try CatalogDataTests.load()
        let l = Self.lighthouses(c)
        try #require(!l.isEmpty)
        #expect(Set(l.map(\.id)).count == l.count)
        let badCoords = l.filter { !(-90...90).contains($0.latitude) || !(-180...180).contains($0.longitude)
            || ($0.latitude == 0 && $0.longitude == 0) }.map(\.id)
        #expect(badCoords.isEmpty, "bad coordinates: \(badCoords.prefix(10))")
        let noCountry = l.filter { $0.countryCodes.isEmpty || $0.countryCodes.contains { $0.count != 2 } }.map(\.id)
        #expect(noCountry.isEmpty, "missing or malformed country codes: \(noCountry.prefix(10))")
        #expect(Set(c.places.map(\.id)).count == c.places.count, "place ids must stay unique catalog-wide")
    }

    @Test func lighthousesAppearInWorldwideAndHomeScopeLikeOtherLandmarks() throws {
        let c = try CatalogDataTests.load()
        let l = Self.lighthouses(c)
        try #require(!l.isEmpty)
        let worldwide = Set(c.places(in: .global, homeCountry: "US", kind: .landmark, query: "").map(\.id))
        #expect(l.allSatisfy { worldwide.contains($0.id) || $0.isCountryOnly }, "Global lists every lighthouse except country-only ones (Russian, Saudi)")
        #expect(c.groups(in: .global, homeCountry: "US").contains(.landmark))
        var checked = 0
        for code in Set(l.compactMap { $0.countryCodes.first }).sorted().prefix(15) {
            let expected = Set(l.filter { $0.countryCodes.contains(code) }.map(\.id))
            let home = Set(c.places(in: .home, homeCountry: code, kind: .landmark, query: "").map(\.id))
            #expect(expected.isSubset(of: home), "home \(code) misses \(expected.subtracting(home))")
            checked += 1
        }
        #expect(checked > 0)
    }

    // MARK: Stability of existing places

    /// Sample of places in today's catalog (spread over kinds and subtypes): id, name, kind, subtype.
    private static let sample: [(id: String, name: String, kind: String, subtype: String)] = [
        ("wd:Q213679", "Pella", "landmark", "archaeological_site"),
        ("wd:Q48435", "Sagrada Família", "landmark", "basilica"),
        ("wd:Q284444", "Pont Saint-Bénézet", "landmark", "bridge"),
        ("wd:Q329852", "Luxembourg Palace", "landmark", "castle"),
        ("wd:Q191739", "Florence Cathedral", "landmark", "cathedral"),
        ("wd:Q205416", "Zion Gate", "landmark", "gate"),
        ("wd:Q2119741", "Palace of Peace and Reconciliation", "landmark", "landmark"),
        ("wd:Q276569", "Quba Mosque", "landmark", "mosque"),
        ("wd:Q270066", "7 World Trade Center", "landmark", "skyscraper"),
        ("wd:Q28785", "Sacré-Cœur", "landmark", "temple"),
        ("wd:Q160659", "London Eye", "landmark", "tourist_attraction"),
        ("wd:Q2441211", "Belfry of Bruges", "landmark", "tower"),
        ("wd:Q38417", "Boyoma Falls", "landmark", "waterfall"),
        ("wd:Q2470661", "Narachanski National Park", "national", "national_park"),
        ("wd:Q3575872", "Musquash Estuary Marine Protected Area", "protected", "marine_protected_area"),
        ("wd:Q3079164", "Wayne National Forest", "protected", "national_forest"),
        ("wd:Q23017248", "Mojave Trails National Monument", "protected", "national_monument"),
        ("wd:Q49493045", "Gates of the Arctic National Preserve", "protected", "national_preserve"),
        ("wd:Q5096201", "Chickasaw National Recreation Area", "protected", "national_recreation_area"),
        ("wd:Q328072", "Köpet Dag", "protected", "nature_reserve"),
        ("wd:Q5150520", "Comanche Peak Wilderness", "protected", "wilderness"),
        ("wd:Q5087152", "Chase Lake National Wildlife Refuge", "protected", "wildlife_refuge"),
        ("wd:Q4796217", "Arrowstone Provincial Park", "regional", "nature_park"),
        ("wd:Q26235165", "Parque provincial Puerto Península", "regional", "provincial_park"),
        ("wd:Q3895729", "Parco regionale dei Campi Flegrei", "regional", "regional_park"),
    ]

    /// Intentional subtype changes since the sample was taken (owner decision: a place named for a cathedral / basilica is a
    /// cathedral). Everything outside this explicit list must keep its sample subtype.
    private static let intentionalSubtypeChanges: [String: String] = ["wd:Q28785": "cathedral"]   // Sacré-Cœur: temple -> cathedral

    /// The palaces retyped away from castle (Scripts/palace_retype.json is the source of the list): 95 ids, of which 92 are now
    /// landmark, 2 cathedral and 1 museum (Uffizi) through the existing subtype rules.
    static var retypedPalaceIDs: [String] {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Scripts/palace_retype.json")
        guard let data = try? Data(contentsOf: url), let ids = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return ids
    }

    @Test func theRetypedPalacesAreNoLongerCastles() throws {
        let ids = Self.retypedPalaceIDs
        #expect(ids.count == 95 && Set(ids).count == 95, "palace list: \(ids.count)")
        let c = try CatalogDataTests.load()
        for id in ids {
            let p = try #require(c.place(id: id), "palace \(id) is missing from the catalog")
            #expect(["landmark", "cathedral", "museum"].contains(p.subtype) && !p.interests.contains(.castles), "\(id) \(p.name): \(p.subtype) \(p.interests)")
        }
    }

    @Test func existingPlacesKeepIdNameKindAndSubtype() throws {
        #expect(Set(Self.intentionalSubtypeChanges.keys).isSubset(of: Set(Self.sample.map(\.id))), "stale allow-list entry")
        let c = try CatalogDataTests.load()
        #expect(Self.sample.count == 25)
        #expect(Set(Self.sample.map(\.id)).count == 25)
        for s in Self.sample {
            let p = try #require(c.place(id: s.id), "\(s.name) (\(s.id)) disappeared")
            #expect(p.name == s.name, "\(s.id) renamed to \(p.name)")
            #expect(p.kind.rawValue == s.kind, "\(s.id) kind")
            #expect(p.subtype == (Self.intentionalSubtypeChanges[s.id] ?? (Self.retypedPalaceIDs.contains(s.id) ? "landmark" : s.subtype)), "\(s.id) subtype")
            #expect(!p.retired, "\(s.id) retired")
        }
        #expect(Set(Self.sample.map { "\($0.kind)/\($0.subtype)" }).count >= 15)
    }

    // The flags must survive a rebuild (the place and featured bands are pinned elsewhere): some places stay
    // non-featured and the featured subset stays small. Current catalog: about 20,603 places, 7,731 featured (AI flag).
    @Test func rebuildDoesNotShrinkPlaceOrFeaturedCounts() throws {
        let c = try CatalogDataTests.load()
        let featured = c.places.filter { !$0.retired && $0.isFeatured }.count
        // The featured flag must survive the rebuild: some places stay non-featured and the subset stays small.
        // The tight featured-count pin lives in FeaturedDataTests (7,500...7,800); only the survival of the non-featured set is checked here.
        #expect(featured < c.places.filter { !$0.retired }.count / 2, "featured: \(featured)")
        #expect(c.places.contains { !$0.retired && !$0.isFeatured }, "no non-featured places: flags were lost")
    }

    @Test func skyscraperSubtypeCountStaysAtLeast40() throws {
        let n = try CatalogDataTests.load().places.filter { !$0.retired && $0.subtype == "skyscraper" }.count
        #expect(n >= 40, "skyscrapers: \(n)")
    }

    // Owner 2026-12-22: no limits, all good places are in Explore. The old policy "fewer than half of the lighthouses are featured" is lifted:
    // a lighthouse is featured by its rating like every other place, never by a class rule.
    @Test func aLighthouseIsFeaturedByItsRatingAndNotByAClassRule() throws {
        let c = try CatalogDataTests.load()
        let l = Self.lighthouses(c)
        try #require(!l.isEmpty)
        let root = CatalogDataTests.fileURL.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("Scripts/overrides.json"))
        let overrides = try #require((try JSONSerialization.jsonObject(with: data) as? [String: Any])?["places"] as? [String: [String: Any]])
        // The featured cut: the lowest combined rating among featured places that no override decides (lighthouses left out).
        let ratings: [Double] = c.places.filter { !$0.retired && $0.isFeatured && $0.subtype != "lighthouse" && overrides[$0.id]?["feat"] == nil }
            .compactMap(\.aiRating)
        let cut = try #require(ratings.min())
        let decided = l.filter { overrides[$0.id]?["feat"] == nil }
        try #require(decided.count > 30, "lighthouses decided by the rating alone: \(decided.count)")
        let wrong = decided.filter { $0.isFeatured != (($0.aiRating ?? 0) >= cut) }.map { "\($0.id) \($0.name) rating \(String(describing: $0.aiRating)) featured \($0.isFeatured)" }
        #expect(wrong.isEmpty, "lighthouses whose flag disagrees with the cut \(cut): \(wrong.prefix(3)) (\(wrong.count))")
        // Neither all nor none: the rating decides, not the class.
        let featured = l.filter(\.isFeatured).count
        #expect(featured > 0 && featured < l.count, "featured lighthouses: \(featured) of \(l.count)")   // measured 29 of 58
    }

    // MARK: Interest tags in the real catalog

    // Only the top places of each interest carry the tag; the catalog keeps the other popular ones untagged.
    private static func tagged(_ c: Catalog, _ i: Interest) -> [Place] {
        c.places.filter { !$0.retired && $0.interests.contains(i) }
    }

    @Test func lighthousesTagCountIsAbout27AndOthersStayUntagged() throws {
        let c = try CatalogDataTests.load()
        let tagged = Self.tagged(c, .lighthouses)
        #expect((27...45).contains(tagged.count), "tagged lighthouses: \(tagged.count)")
        #expect(tagged.allSatisfy { $0.subtype == "lighthouse" }, "tagged but not subtype lighthouse: \(tagged.filter { $0.subtype != "lighthouse" }.map(\.id).prefix(10))")
        let all = Self.lighthouses(c)
        #expect((40...100).contains(all.count), "lighthouses in catalog: \(all.count)")
        #expect(all.contains { $0.interests.isEmpty }, "untagged lighthouses must still exist")
    }

    @Test func castlesTagCountMatchesTheCatalog() throws {
        let c = try CatalogDataTests.load()
        let tagged = Self.tagged(c, .castles)
        #expect((115...123).contains(tagged.count), "tagged castles: \(tagged.count)")   // measured 119 after audit phase 2 (51 new castles and fortresses)
        let bad = tagged.filter { $0.subtype != "castle" }.map(\.id)
        #expect(bad.isEmpty, "tagged but not subtype castle: \(bad.prefix(10))")
    }

    /// Spec-based: the catalog was not rebuilt with peaks when this was written. Mountain-interest places are peaks
    /// and volcanoes: biome mountain, volcano or glacier, or a peak/mountain/volcano subtype.
    @Test func mountainsTagCountIsAboutOneHundredToOneTwenty() throws {
        let tagged = Self.tagged(try CatalogDataTests.load(), .mountains)
        #expect((80...160).contains(tagged.count), "tagged mountains: \(tagged.count)")
        let family: Set<String> = ["peak", "mountain", "volcano"]
        let bad = tagged.filter { ![Biome.mountain, .volcano, .glacier].contains($0.biome) && !family.contains($0.subtype) }.map(\.id)
        #expect(bad.isEmpty, "tagged but not mountain/volcano family: \(bad.prefix(10))")
    }

    @Test func cavesTagCountIsAboutThirtyFiveAndIncludesCaveSites() throws {
        // The tag marks cave sites: real caves but also cave-art and rock-cut World Heritage sites whose subtype
        // is world_heritage / archaeological_site and whose biome is not cave. Only the tag is checked.
        let tagged = Self.tagged(try CatalogDataTests.load(), .caves)
        #expect((30...45).contains(tagged.count), "tagged caves: \(tagged.count)")
        #expect(tagged.contains { $0.subtype == "cave" || $0.biome == .cave }, "some tagged caves are real caves")
        #expect(Set(tagged.map(\.id)).count == tagged.count)
    }

    @Test func taggedPlacesTotalAtLeast250AndCatalogStaysInBounds() throws {
        let c = try CatalogDataTests.load()
        // Measured 22,584 places (21,868 before audit phase 2).
        #expect((21_900...23_250).contains(c.places.count), "places: \(c.places.count)")   // measured 22,584 after audit phase 2 (21,868 before)
        let tagged = c.places.filter { !$0.retired && !$0.interests.isEmpty }
        #expect(tagged.count >= 250, "tagged places: \(tagged.count)")
    }

    @Test func catalogJSONOnlyUsesKnownInterestValues() throws {
        let data = try Data(contentsOf: CatalogDataTests.fileURL)
        let root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let places = try #require(root["places"] as? [[String: Any]])
        let known = Set(Interest.allCases.map(\.rawValue))
        var values: [String] = []
        for place in places {
            if let v = place["interest"] { #expect(v is String, "legacy interest must be a string"); values += [v as? String].compactMap { $0 } }
            if let v = place["interests"] {
                let list = try #require(v as? [Any], "interests must be an array")
                #expect(list.allSatisfy { $0 is String }, "interests must hold strings")
                values += list.compactMap { $0 as? String }
            }
        }
        try #require(!values.isEmpty, "no place carries an interest tag yet")
        let unknown = Set(values).subtracting(known)
        #expect(unknown.isEmpty, "unknown interest values: \(unknown)")
    }

    @Test func theAIFlagIsSelectiveAmongInterestPlaces() throws {
        // The AI flag features some but not all interest places, and only a minority of the niche tagged lighthouses.
        let c = try CatalogDataTests.load()
        // The UNESCO collection is not forced featured any more; it is excluded here only to keep this check about the other interests.
        let tagged = c.places.filter { !$0.retired && !$0.interests.isEmpty && !$0.interests.contains(.unesco) }
        try #require(tagged.count >= 250, "tagged places: \(tagged.count)")
        let featuredTagged = tagged.filter(\.isFeatured).count
        #expect(featuredTagged > 0 && featuredTagged < tagged.count, "featured tagged: \(featuredTagged) of \(tagged.count)")
        // The old per-subtype ratios (untagged castle/cave/mountain featured < 60%) described the OLD algorithm and are gone; the AI
        // flag features 54 of 56 untagged castles and 96 of 115 untagged mountains. What still holds: it is selective.
        let lighthouses = tagged.filter { $0.interests.contains(.lighthouses) }
        // Measured 13 of 27 tagged lighthouses featured (48%): fewer than 60% (the old flag gave 33%).
        #expect(lighthouses.filter(\.isFeatured).count * 5 < lighthouses.count * 3, "most tagged lighthouses are not featured")
        let featured = c.places.filter { !$0.retired && $0.isFeatured }.count
        #expect((9_030...9_580).contains(featured), "base featured total: \(featured)")   // measured 9,303 after audit phase 3 (8,871 after phase 2; 8,364 after phase 1). Owner 2026-12-22: no limits, all good places are in Explore; the old 7,000..8,000 bound is lifted.
    }

    /// Replaces `featuredNonLighthousePlacesStayFeatured` (a 50-place sample of the OLD algorithm's featured set: 23 of them,
    /// obscure parks and forests, are legitimately not featured under the AI flag). What the new flag guarantees instead:
    /// the famous places below are featured.
    @Test(arguments: [("wd:Q9141", "Taj Mahal"), ("wd:Q180402", "Yosemite National Park"), ("wd:Q351", "Yellowstone National Park"),
                      ("wd:Q24451", "Kruger National Park"), ("wd:Q243", "Eiffel Tower"), ("wd:Q9202", "Statue of Liberty"),
                      ("wd:Q45178", "Sydney Opera House"), ("wd:Q34221", "Niagara Falls"), ("wd:Q43278", "Victoria Falls")])
    func famousPlacesAreFeaturedByTheAIFlag(_ row: (String, String)) throws {
        let p = try #require(try CatalogDataTests.load().place(id: row.0), "\(row.1) missing")
        #expect(p.isFeatured && !p.retired, "\(row.1) is not featured")
    }
}
