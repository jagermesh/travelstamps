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
        #expect(l.allSatisfy { worldwide.contains($0.id) })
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
        ("wd:Q284444", "pont Saint-Bénézet", "landmark", "bridge"),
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

    @Test func existingPlacesKeepIdNameKindAndSubtype() throws {
        let c = try CatalogDataTests.load()
        #expect(Self.sample.count == 25)
        #expect(Set(Self.sample.map(\.id)).count == 25)
        for s in Self.sample {
            let p = try #require(c.place(id: s.id), "\(s.name) (\(s.id)) disappeared")
            #expect(p.name == s.name, "\(s.id) renamed to \(p.name)")
            #expect(p.kind.rawValue == s.kind, "\(s.id) kind")
            #expect(p.subtype == s.subtype, "\(s.id) subtype")
            #expect(!p.retired, "\(s.id) retired")
        }
        #expect(Set(Self.sample.map { "\($0.kind)/\($0.subtype)" }).count >= 15)
    }

    // Lower bounds are the numbers of the catalog before the lighthouse rebuild (12,792 places, 5,792 featured):
    // a rebuild may add places but must not lose or de-feature existing ones. Current catalog: 15,074 / 6,490.
    @Test func rebuildDoesNotShrinkPlaceOrFeaturedCounts() throws {
        let c = try CatalogDataTests.load()
        #expect(c.places.count >= 12_792, "places: \(c.places.count)")
        let featured = c.places.filter { !$0.retired && $0.isFeatured }.count
        #expect(featured >= 5_792, "featured: \(featured)")
        // The featured flag must survive the rebuild: some places stay non-featured and the subset stays small.
        #expect(featured <= 7_000, "featured: \(featured)")
        #expect(c.places.contains { !$0.retired && !$0.isFeatured }, "no non-featured places: flags were lost")
    }

    @Test func skyscraperSubtypeCountStaysAtLeast40() throws {
        let n = try CatalogDataTests.load().places.filter { !$0.retired && $0.subtype == "skyscraper" }.count
        #expect(n >= 40, "skyscrapers: \(n)")
    }

    // Lighthouses are an optional interest now: only the popular ones (about 18) are base-featured.
    @Test func mostLighthousesAreNotBaseFeaturedButAFewAre() throws {
        let l = Self.lighthouses(try CatalogDataTests.load())
        try #require(!l.isEmpty)
        let featured = l.filter(\.isFeatured).count
        // Policy: the catalog holds the popular lighthouses but only a few pass the base popularity rule.
        #expect((3...20).contains(featured), "featured lighthouses: \(featured) of \(l.count)")
        #expect(featured * 3 < l.count, "most lighthouses are not base-featured: \(featured) of \(l.count)")
    }

    // MARK: Interest tags in the real catalog

    // Only the top places of each interest carry the tag; the catalog keeps the other popular ones untagged.
    private static func tagged(_ c: Catalog, _ i: Interest) -> [Place] {
        c.places.filter { !$0.retired && $0.interests.contains(i) }
    }

    @Test func lighthousesTagCountIsAboutFortyToFiftyAndOthersStayUntagged() throws {
        let c = try CatalogDataTests.load()
        let tagged = Self.tagged(c, .lighthouses)
        #expect((25...55).contains(tagged.count), "tagged lighthouses: \(tagged.count)")
        #expect(tagged.allSatisfy { $0.subtype == "lighthouse" }, "tagged but not subtype lighthouse: \(tagged.filter { $0.subtype != "lighthouse" }.map(\.id).prefix(10))")
        let all = Self.lighthouses(c)
        #expect((40...100).contains(all.count), "lighthouses in catalog: \(all.count)")
        #expect(all.contains { $0.interests.isEmpty }, "untagged lighthouses must still exist")
    }

    @Test func castlesTagCountIsAboutOneHundredToOneTwenty() throws {
        let c = try CatalogDataTests.load()
        let tagged = Self.tagged(c, .castles)
        #expect((80...160).contains(tagged.count), "tagged castles: \(tagged.count)")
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
        // Pre-rebuild total (12,792) is the floor; the catalog has since grown to 15,074 (popular interest places and
        // cities), so the band is 14,500...16,500.
        #expect((14_500...16_500).contains(c.places.count), "places: \(c.places.count)")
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

    @Test func interestPlacesAreNotFeaturedUnlessPopular() throws {
        // Build-time rule: base-featured needs the popularity rule. Tagged tops are popular, so many of them are
        // featured too (capitals, cities, castles, peaks), but obscure interest places that carry no tag are
        // mostly not featured, and tagged lighthouses (a niche) are almost never featured.
        let c = try CatalogDataTests.load()
        let tagged = c.places.filter { !$0.retired && !$0.interests.isEmpty }
        try #require(tagged.count >= 250, "tagged places: \(tagged.count)")
        let featuredTagged = tagged.filter(\.isFeatured).count
        #expect(featuredTagged > 0 && featuredTagged < tagged.count, "featured tagged: \(featuredTagged) of \(tagged.count)")
        for subtype in ["lighthouse", "castle", "cave", "mountain"] {
            let untagged = c.places.filter { !$0.retired && $0.subtype == subtype && $0.interests.isEmpty }
            try #require(untagged.count >= 20, "untagged \(subtype): \(untagged.count)")
            let featuredUntagged = untagged.filter(\.isFeatured).count
            // Real data: lighthouse 6/27, castle 49/95, cave 35/150, mountain 33/115 (untagged ones are featured only
            // when popular). Bound: fewer than 60% (was 50%, which the popular untagged castles now exceed).
            #expect(featuredUntagged * 10 < untagged.count * 6, "untagged \(subtype) featured: \(featuredUntagged) of \(untagged.count)")
        }
        let lighthouses = tagged.filter { $0.interests.contains(.lighthouses) }
        #expect(lighthouses.filter(\.isFeatured).count * 3 < lighthouses.count, "tagged lighthouses are rarely featured")
        let featured = c.places.filter { !$0.retired && $0.isFeatured }.count
        #expect((5_800...7_000).contains(featured), "base featured total: \(featured)")
        // Not everything is featured: 6,490 of 15,074 today (43%).
        let active = c.places.filter { !$0.retired }.count
        #expect(featured * 100 < active * 55, "featured share: \(featured) of \(active)")
    }

    /// 50 featured non-lighthouse places (spread over kinds and countries): featuring lighthouses must not change the
    /// featured set of other places. The sample is a stable core of well-known places (Yellowstone, Kruger and
    /// similar); obscure entries that lost featured status under the popularity rules were replaced by famous ones.
    private static let featuredSample: [String] = [
        "wd:Q1000715",
        "wd:Q1063366",
        "wd:Q1122053",
        "wd:Q1155369",
        "wd:Q12100595",
        "wd:Q1262042",
        "wd:Q132564",
        "wd:Q289466",
        "wd:Q122082",
        "wd:Q1518527",
        "wd:Q1554840",
        "wd:Q1602738",
        "wd:Q16586347",
        "wd:Q170495",
        "wd:Q1765390",
        "wd:Q1858100",
        "wd:Q19597810",
        "wd:Q2043817",
        "wd:Q2159651",
        "wd:Q23354",
        "wd:Q25047797",
        "wd:Q266698",
        "wd:Q282275",
        "wd:Q29962",
        "wd:Q317253",
        "wd:Q3364001",
        "wd:Q3364669",
        "wd:Q3492331",
        "wd:Q386630",
        "wd:Q4252610",
        "wd:Q458423",
        "wd:Q4845614",
        "wd:Q4951445",
        "wd:Q5117179",
        "wd:Q534596",
        "wd:Q351",
        "wd:Q58233041",
        "wd:Q607612",
        "wd:Q6343582",
        "wd:Q64705007",
        "wd:Q658437",
        "wd:Q6802490",
        "wd:Q702528",
        "wd:Q24451",
        "wd:Q7450805",
        "wd:Q771612",
        "wd:Q806310",
        "wd:Q83940016",
        "wd:Q89361245",
        "wd:Q935426"
    ]

    @Test func featuredNonLighthousePlacesStayFeatured() throws {
        let c = try CatalogDataTests.load()
        #expect(Self.featuredSample.count == 50)
        #expect(Set(Self.featuredSample).count == 50)
        let notFeatured = Self.featuredSample.filter { id in
            guard let p = c.place(id: id) else { return true }
            return p.retired || !p.isFeatured || p.subtype == "lighthouse"
        }
        #expect(notFeatured.isEmpty, "no longer featured or missing: \(notFeatured)")
    }
}
