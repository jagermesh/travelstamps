import Testing
import Foundation
@testable import RoampassCore

// History: the app moved from the old featured flag to the AI featured flag (preset balanced-7500). Owner decisions 2026-12-23: the old
// `feat` flag is deleted, and `ai_featured` / `ai_rating` / `ai_confidence` stay in the data but nothing uses them: `Place.isFeatured`
// is the per-place `rps_featured` flag only (JSON key absent = featured). This file now pins (a) that the AI fields are still read
// but never decide anything, and (b) the AI data itself (real catalog), read through `Place.aiIsFeatured` below.
// Catalog keys on every place: "ai_featured" (bool, always present), "ai_rating" (number, 2 decimals), "ai_confidence" (0...1),
// "ai_review" (true only when the place needs review; omitted otherwise). The old "feat" key is unchanged and means "old featured"
// (absent = true).
// Assumed Core API (names are mine):
//   Place.isFeatured: Bool        // the single flag all screens use: ai_featured when present and a Bool, else the old feat
//                                 // (legacy catalogs without ai_featured keep working)
//   Place.aiRating: Double?       // "ai_rating"; nil when absent or not a number
//   Place.aiConfidence: Double?   // "ai_confidence"; nil when absent, not a number or outside 0...1
//   Place.needsReview: Bool       // "ai_review" == true; false when absent or malformed
// Malformed values (non-bool ai_featured, non-number ai_rating, ai_confidence outside 0...1, non-bool ai_review) are treated as ABSENT and never fail the
// place or the catalog. Existing tests with plain "feat" fixtures stay valid because they are legacy catalogs (no ai_featured).
// Visits are never rewritten: stats and the Journey still count visits to non-featured places.
struct AIFeaturedFlagTests {
    typealias I = InterestFixture
    typealias A = AwardFixture

    /// `extra` is spliced in verbatim after the fixed keys, e.g. `,"ai_featured":true,"feat":false`.
    private static func place(_ id: String, name: String? = nil, codes: [String] = ["US"], kind: String = "landmark", subtype: String = "tower",
                              pop: Int = 50, extra: String = "") -> String {
        let cc = codes.map { "\"\($0)\"" }.joined(separator: ",")
        return "{\"id\":\"\(id)\",\"name\":\"\(name ?? "Name \(id)")\",\"countryCodes\":[\(cc)],\"kind\":\"\(kind)\",\"subtype\":\"\(subtype)\","
            + "\"biome\":\"forest\",\"latitude\":10,\"longitude\":20,\"pop\":\(pop)\(extra)}"
    }
    private func one(_ extra: String) throws -> Place {
        try #require(try TestFixtures.catalog(places: [Self.place("p", extra: extra)]).place(id: "p"))
    }

    // MARK: Flag resolution

    /// (extra JSON, expected isFeatured): only `rps_featured` decides; `feat` and every `ai_*` key are ignored for the status.
    @Test(arguments: [
        (",\"ai_featured\":true,\"feat\":false", true), (",\"ai_featured\":true", true), (",\"ai_featured\":false,\"feat\":true", true),
        (",\"ai_featured\":false", true), (",\"feat\":false", true), ("", true), (",\"rps_featured\":true,\"ai_featured\":false", true),
        (",\"rps_featured\":false,\"ai_featured\":true", false), (",\"rps_featured\":false,\"feat\":true,\"ai_rating\":9.9", false),
        (",\"rps_featured\":false", false)])
    func onlyTheRpsFlagDecidesTheFeaturedStatus(_ row: (String, Bool)) throws {
        let p = try one(row.0)
        #expect(p.isFeatured == row.1, "isFeatured for \(row.0)")
    }

    @Test(arguments: [",\"ai_featured\":\"yes\"", ",\"ai_featured\":1", ",\"ai_featured\":0", ",\"ai_featured\":null", ",\"ai_featured\":[]", ",\"ai_featured\":{}", ",\"ai_featured\":\"true\""])
    func aMalformedAfeatIsAbsentAndNeverFailsThePlace(_ bad: String) throws {
        let notFeatured = try one(bad + ",\"rps_featured\":false")
        #expect(!notFeatured.isFeatured && notFeatured.aiFeatured == nil, "\(bad)")
        let absent = try one(bad)
        #expect(absent.isFeatured && absent.aiFeatured == nil, "\(bad)")
    }

    // MARK: ai_rating, ai_confidence, ai_review

    @Test func ratingConfidenceAndReviewDecode() throws {
        let p = try one(",\"ai_featured\":true,\"ai_rating\":7.25,\"ai_confidence\":0.85,\"ai_review\":true")
        #expect(p.aiRating == 7.25 && p.aiConfidence == 0.85 && p.needsReview)
        let bare = try one(",\"ai_featured\":true")
        #expect(bare.aiRating == nil && bare.aiConfidence == nil && !bare.needsReview)
        let notReview = try one(",\"ai_featured\":true,\"ai_review\":false")
        #expect(!notReview.needsReview)
    }

    @Test(arguments: ["0", "1", "0.0", "1.0", "0.5"])
    func confidenceInsideTheUnitIntervalIsKept(_ v: String) throws {
        #expect(try one(",\"ai_confidence\":\(v)").aiConfidence == Double(v))
    }

    @Test(arguments: ["-0.1", "1.01", "2", "-5", "\"0.5\"", "null", "[]", "true"])
    func confidenceOutsideTheIntervalOrNotANumberIsAbsent(_ v: String) throws {
        let p = try one(",\"ai_featured\":true,\"ai_confidence\":\(v)")
        #expect(p.aiConfidence == nil && p.isFeatured, "ai_confidence \(v)")
    }

    @Test(arguments: ["\"high\"", "null", "[]", "{}", "true"])
    func aRatingThatIsNotANumberIsAbsent(_ v: String) throws {
        let p = try one(",\"ai_featured\":true,\"ai_rating\":\(v)")
        #expect(p.aiRating == nil && p.isFeatured, "ai_rating \(v)")
    }

    @Test(arguments: ["\"true\"", "1", "null", "[]"])
    func aMalformedReviewFlagIsFalse(_ v: String) throws {
        #expect(try !one(",\"ai_review\":\(v)").needsReview, "ai_review \(v)")
    }

    @Test func malformedValuesNeverFailTheCatalog() throws {
        let c = try TestFixtures.catalog(places: [
            Self.place("a", extra: ",\"ai_featured\":\"x\",\"ai_rating\":\"y\",\"ai_confidence\":9,\"ai_review\":3"), Self.place("b", extra: ",\"ai_featured\":true,\"ai_rating\":3.5,\"ai_confidence\":0.2")])
        #expect(c.places.count == 2 && c.place(id: "b")?.aiRating == 3.5)
    }

    @Test func theNewKeysSurviveAnEncodeDecodeRoundTrip() throws {
        let p = try one(",\"ai_featured\":true,\"rps_featured\":false,\"ai_rating\":7.25,\"ai_confidence\":0.85,\"ai_review\":true")
        let back = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(p))
        #expect(back == p && !back.isFeatured && back.aiFeatured == true && back.aiRating == 7.25 && back.aiConfidence == 0.85 && back.needsReview)
        let legacy = try one(",\"rps_featured\":false")
        let legacyBack = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(legacy))
        #expect(!legacyBack.isFeatured)
    }

    // MARK: Everything that depends on featured follows the new flag

    /// n1 rps_featured true although ai_featured is false, n2 not rps_featured although ai_featured is true, n3 not rps_featured, n4 no keys (featured), n5 rps_featured true.
    private func catalog() throws -> Catalog {
        try TestFixtures.catalog(places: [
            Self.place("n1", name: "Zed New", codes: ["US"], pop: 10, extra: ",\"rps_featured\":true,\"ai_featured\":false"),
            Self.place("n2", name: "Zed Old", codes: ["US"], pop: 99, extra: ",\"rps_featured\":false,\"ai_featured\":true"),
            Self.place("n3", name: "Zed Legacy Off", codes: ["US"], pop: 80, extra: ",\"rps_featured\":false"),
            Self.place("n4", name: "Zed Legacy On", codes: ["FR"], pop: 20),
            Self.place("n5", name: "Zed Park", codes: ["US"], kind: "national", subtype: "national_park", pop: 5, extra: ",\"rps_featured\":true"),
        ])
    }

    @Test func listsCountsAndScopeFollowTheNewFlag() throws {
        let c = try catalog()
        func ids(_ scope: Scope, _ home: String, _ kind: PlaceKind? = nil) -> Set<String> {
            Set(I.ids(c.places(in: scope, homeCountry: home, kind: kind, query: "", featuredOnly: true, enabled: Enabled.of())))
        }
        #expect(ids(.global, "US") == ["n1", "n4", "n5"])
        #expect(ids(.home, "US") == ["n1", "n5"] && ids(.home, "FR") == ["n4"])
        #expect(ids(.global, "US", .landmark) == ["n1", "n4"])
        #expect(c.featuredCount(in: .global, homeCountry: "US", kind: .landmark, enabled: Enabled.of()) == 2)
        #expect(c.featuredCount(in: .home, homeCountry: "US", kind: .landmark, enabled: Enabled.of()) == 1)
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()) == 4, "the chip counts what it lists: n1, n2, n3, n4")
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .nationalParks, enabled: Enabled.of()) == 1)
        // Unfiltered lists still hold every place.
        #expect(Set(I.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()))) == ["n1", "n2", "n3", "n4", "n5"])
    }

    @Test func suggestionsFollowTheNewFlagAndTheRestListsEveryPlace() throws {
        let c = try catalog()
        #expect(I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of())) == ["n4", "n1", "n5"])
        let rest = c.restOfPlaces(in: .global, homeCountry: "US", kind: nil, enabled: Enabled.of([], hidden: []), excluding: ["n4"], offset: 0, limit: 10).map(\.id)
        // Owner decisions 2026-12-22/23: "More places" is not limited to the featured places; nothing here is rated, so folded name, then id:
        // Zed Legacy Off (n3), Zed New (n1), Zed Old (n2), Zed Park (n5); n4 is excluded.
        #expect(rest == ["n3", "n1", "n2", "n5"], "every listed place, by name: \(rest)")
    }

    @Test func theFeaturedFlagDoesNotRankInSearchAnyMore() throws {
        let c = try catalog()
        let r = I.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "Zed", enabled: Enabled.of()))
        #expect(r == ["n3", "n4", "n1", "n2", "n5"], "all one tier, nothing rated: folded name (legacy off, legacy on, new, old, park): \(r)")
    }

    @Test func progressTotalsUseTheNewFlagAndVisitsToNonFeaturedPlacesJoinBothSides() throws {
        let c = try catalog()
        let none = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(none.total == 3, "n1, n4, n5 are featured")
        let v = [A.visit("n1", day: 1), A.visit("n2", day: 2), A.visit("n3", day: 3)]
        let s = Progress.summary(catalog: c, visits: v, scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 3 && s.total == 5 && s.extraVisited == 0, "n2 and n3 join the numerator and the denominator, never dropped")
        // The Journey and the awards still see all three visits.
        #expect(Set(ActivityJournal.build(visits: v, catalog: c, homeCountry: "US").map(\.id)).isSuperset(of: ["visited:n1", "visited:n2", "visited:n3"]))
        let places = try A.series(Awards.compute(visits: v, catalog: c, homeCountry: "US"), .places)
        #expect(places.earned.first?.id == "places.1")
        #expect(PassportPages.build(visits: v, catalog: c, homeCountry: "US").visitedCount == 3)
    }

    @Test func memberAndGroupMembershipUseTheNewFlag() throws {
        let c = try catalog()
        #expect(try #require(c.place(id: "n1")).categories(in: Enabled.of([], hidden: [])) == [.landmarks])
        #expect(try #require(c.place(id: "n2")).categories(in: Enabled.of([], hidden: [])) == [.landmarks], "membership does not follow the featured flag")
        #expect(try #require(c.place(id: "n2")).isShown(in: Enabled.of([], hidden: [])))
        #expect(try #require(c.place(id: "n1")).isShown(in: Enabled.of([])))
    }

    // MARK: Real bundled catalog (DATA-BOUND until the catalog agent writes the new keys)

    private static let repoRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func rawPlaces() throws -> [[String: Any]] {
        let data = try Data(contentsOf: CatalogDataTests.fileURL)
        let root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        return try #require(root["places"] as? [[String: Any]])
    }

    @Test func everyRealPlaceHasAnExplicitAfeatAndValidAiKeys() throws {
        let raw = try rawPlaces()
        let missing = raw.filter { !($0["ai_featured"] is Bool) }.compactMap { $0["id"] as? String }
        #expect(missing.isEmpty, "\(missing.count) places without a Bool ai_featured, e.g. \(missing.prefix(3))")
        // The 327 new US ski resorts (2026-12-23) have empty ratings: no rating or confidence at all (Massanutten) or a placeholder 0.
        let newSki = NewUSSkiPlaces.ids(try CatalogDataTests.load().places)
        #expect(newSki.count == NewUSSkiPlaces.count)
        #expect(raw.filter { newSki.contains($0["id"] as? String ?? "") }.allSatisfy { ($0["ai_rating"] as? Double ?? 0) == 0 && ($0["ai_confidence"] as? Double ?? 0) == 0 && ($0["ai_featured"] as? Bool) == false },
                "a new ski resort carries a real rating")
        let old = raw.filter { !newSki.contains($0["id"] as? String ?? "") }
        let badConf = old.filter { p in (p["ai_confidence"] as? Double).map { !(0...1).contains($0) } ?? true }.compactMap { $0["id"] as? String }
        #expect(badConf.isEmpty, "\(badConf.count) places with a missing or invalid ai_confidence, e.g. \(badConf.prefix(3))")
        let badRate = old.filter { !(($0["ai_rating"] as? Double) != nil || ($0["ai_rating"] as? Int) != nil) }.compactMap { $0["id"] as? String }
        #expect(badRate.isEmpty, "\(badRate.count) places without a numeric ai_rating")
        #expect(old.allSatisfy { $0["ai_review"] == nil || ($0["ai_review"] as? Bool) == true }, "ai_review is only present as true")
    }

    @Test func theRealCatalogCountsMatchThePreset() throws {
        let c = try CatalogDataTests.load()
        let live = c.places.filter { !$0.retired }
        let featured = live.filter { $0.aiIsFeatured }.count
        #expect((9_030...9_580).contains(featured), "ai_featured true: \(featured)")   // measured 9,303 after audit phase 3 (8,871 after phase 2; 8,364 after phase 1). Owner 2026-12-22: no limits, all good places are in Explore; the old 7,000..8,000 bound is lifted.
        // The 327 US ski resorts of 2026-12-23 carry no opinion; the review flag is counted over the pre-existing places only, which keep their old range.
        let newSki = NewUSSkiPlaces.ids(c.places)
        let review = live.filter { $0.needsReview && !newSki.contains($0.id) }.count
        #expect((3_900...4_150).contains(review), "needs review: \(review)")      // measured 4,045 of the pre-existing places (4,371 with the new ski resorts)
    }

    /// Owner decision 2026-12-15: every place with named art (Art/places/wd_Q<id>.png) is featured. A named-art place that the score
    /// does not feature (the preview's ai_featured is false) must be rescued by a `feat: true` override; the owner's forced includes
    /// (Central Park, Rockefeller Center, Times Square) are overrides without named art. The number of overrides is derived from the
    /// data, not hard-coded: every override is either a named-art place or one of the forced includes, and every named-art place that
    /// the score leaves out has one.
    private static let ownerForcedIncludes: Set<String> = ["wd:Q160409", "wd:Q11277", "wd:Q11259"]   // Central Park, Rockefeller Center, Times Square

    private func namedArtIDs() throws -> Set<String> {
        let dir = Self.repoRoot.appendingPathComponent("Art/places")
        let names = try FileManager.default.contentsOfDirectory(atPath: dir.path)
        return Set(names.compactMap { name -> String? in
            guard name.hasPrefix("wd_Q"), name.hasSuffix(".png") else { return nil }
            let digits = name.dropFirst(4).dropLast(4)
            return !digits.isEmpty && digits.allSatisfy(\.isNumber) ? "wd:Q\(digits)" : nil
        })
    }

    @Test func thePlacesWithNamedArtAreInTheCatalogAndTheOverridesHoldNoFeaturedFlag() throws {
        let o = try overrides()
        let namedAll = try namedArtIDs()
        let c = try CatalogDataTests.load()
        // Art left under the id of a merged duplicate (a catalog alias) is information, not a failure: the kept place carries the rule.
        let named = namedAll.filter { c.aliases[$0] == nil }
        try #require(named.count > 600, "named art files: \(named.count)")   // measured 700

        // 1. Every named-art place is in the catalog and featured.
        let missing = named.filter { c.place(id: $0) == nil }.sorted()
        #expect(missing.isEmpty, "named art without a catalog place: \(missing.prefix(5))")
        // Owner exceptions (Scripts/art_not_featured.json): named art that is deliberately NOT featured. The list is pinned.
        struct Exceptions: Decodable { let ids: [String: String] }
        let exceptionList = try JSONDecoder().decode(Exceptions.self, from: Data(contentsOf: Self.repoRoot.appendingPathComponent("Scripts/art_not_featured.json")))
        let exceptions = Set(exceptionList.ids.keys)
        #expect(exceptions == ["wd:Q134279"], "art_not_featured.json must list exactly Luhansk: \(exceptions.sorted())")
        for id in exceptions {
            #expect(named.contains(id), "exception \(id) has no named art")
            #expect(c.place(id: id) != nil && c.place(id: id)?.aiIsFeatured == false, "exception \(id) must exist and not be featured")
            #expect(o[id]?["feat"] == nil, "exception \(id) must have no feat override (the key is gone)")
        }
        let notFeatured = named.subtracting(exceptions).filter { c.place(id: $0)?.aiIsFeatured != true }.sorted()
        #expect(notFeatured.isEmpty, "named-art places not featured: \(notFeatured.prefix(5)) (\(notFeatured.count))")

        // Owner decision 2026-12-23: the manual `feat` overrides and the "named art means featured" rule are gone (the app's featured status is
        // `rps_featured` only; `ai_featured` is inert data). What remains of the old sections 2 to 4: no override carries `feat`, and every
        // remaining override is an editorial audit entry (subtype / interests / retired / region), never a status flag.
        #expect(o.values.allSatisfy { $0["feat"] == nil }, "overrides with a feat key: \(o.filter { $0.value["feat"] != nil }.keys.sorted().prefix(5))")
        let stray = o.filter { (($0.value["note"] as? String) ?? "").isEmpty }.keys.sorted()
        #expect(stray.isEmpty, "overrides without a note (audit, owner decision or art): \(stray.prefix(5))")
        for id in Self.ownerForcedIncludes {
            #expect(c.place(id: id)?.aiIsFeatured == true, "forced include \(id) is not a featured catalog place")
        }
    }

    /// The owner's landmark list (squares, streets, ...; Scripts/owner_landmarks.json, 39 entries including Red Square, plus the 54 blog places, which carry their own subtype and interests): each is a
    /// plain landmark with no interest tag, scored by the model, present with its subtype and tags. Owner 2026-12-22: no limits, all good
    /// places are in Explore: the blog places and the owner landmarks may be featured by the rule now, so the featured flag is asserted only
    /// for the plain famous landmarks (featured on merit, no override needed), not for the blog places.
    @Test func theOwnersLandmarksArePresentWithTheirSubtypeAndTags() throws {
        struct List: Decodable { struct Item: Decodable { let qid: String; let name: String; let subtype: String?; let interests: [String]? }; let places: [Item] }
        let list = try JSONDecoder().decode(List.self, from: Data(contentsOf: Self.repoRoot.appendingPathComponent("Scripts/owner_landmarks.json")))
        let c = try CatalogDataTests.load()
        let o = try overrides()
        try #require(list.places.count >= 35, "owner landmarks: \(list.places.count)")
        var bad: [String] = []
        for item in list.places {
            let id = "wd:" + item.qid
            guard let p = c.place(id: id) else { bad.append("\(id) \(item.name): missing"); continue }
            if let wantSubtype = item.subtype {
                // The blog towns, peaks and similar entries added later carry their own subtype and interest tags in the list; they are scored like any place (featured or not).
                let wantInterests = item.interests ?? []
                // The list carries only qid, name, subtype and interests (no country, no coordinates). Featured on merit: exactly the ids of `blogPlacesFeaturedOnMerit` (the 7 blog places and Sedona), no other entry.
                if p.retired || p.name != item.name || p.kind != .landmark || p.subtype != wantSubtype || p.interests.map(\.rawValue).sorted() != wantInterests.sorted()
                    || (p.opinions == PlaceOpinions() && !NewUSSkiPlaces.ids(c.places).contains(id)) {   // Massanutten: a new ski place, empty ratings by owner decision
                    bad.append("\(id) \(p.name) (list: \(item.name)): kind \(p.kind) subtype \(p.subtype) (want \(wantSubtype)) interests \(p.interests) (want \(wantInterests))")
                }
                continue
            }
            if Self.scoredNotFeatured.contains(id) {   // blog canyons scored by the model, not featured on merit
                if p.retired || p.name != item.name || p.kind != .landmark || p.subtype != "landmark" || !p.interests.isEmpty || p.opinions == PlaceOpinions() {
                    bad.append("\(id) \(p.name): expected a plain scored landmark; kind \(p.kind) subtype \(p.subtype) interests \(p.interests) featured \(p.aiIsFeatured)")
                }
                continue
            }
            let expectedSubtype = Self.fourLandmarks.first { $0.id == id }?.subtypes ?? ["landmark"]   // Chichen Itza, Persepolis, Teotihuacan are archaeological sites
            if p.retired || p.kind != .landmark || !expectedSubtype.contains(p.subtype) || !p.interests.isEmpty || !p.aiIsFeatured || p.opinions == PlaceOpinions() {
                bad.append("\(id) \(p.name): kind \(p.kind) subtype \(p.subtype) interests \(p.interests) featured \(p.aiIsFeatured)")
            }
        }
        #expect(bad.isEmpty, "\(bad.count) owner landmarks off: \(bad.prefix(3))")
        let redSquare = try #require(c.place(id: "wd:Q41116"))
        #expect(redSquare.countryCodes == ["RU"] && redSquare.aiIsFeatured && (redSquare.aiRating ?? 0) > 9, "Red Square: RU only, featured on merit (9.52)")
        for id in ["wd:Q11259", "wd:Q160409", "wd:Q11277"] {
            #expect(c.place(id: id)?.aiIsFeatured == true, "\(id) is featured by score")
            #expect(o[id]?["feat"] == nil, "\(id) needs no feat override (the key is gone)")
        }
    }

    /// Owner landmarks added later: Chichen Itza, Persepolis, Teotihuacan and Hagia Sophia are plain featured landmarks (no interest
    /// tag) in the right countries. Their Wikidata + Wikipedia sources are asserted in DetailsDataTests (skipped by check.sh --skip).
    static let fourLandmarks: [(id: String, name: String, country: String, subtypes: Set<String>)] = [
        ("wd:Q5859", "Chichen Itza", "MX", ["archaeological_site"]), ("wd:Q129072", "Persepolis", "IR", ["archaeological_site"]),
        ("wd:Q172613", "Teotihuacan", "MX", ["archaeological_site"]),
        ("wd:Q12506", "Hagia Sophia", "TR", ["landmark"])]   // built data: landmark

    /// Tscheppaschlucht and Buky Canyon (blog entries without subtype or interest keys): scored by the model, below the featured line.
    static let scoredNotFeatured: Set<String> = ["wd:Q2457740", "wd:Q4098663"]
    /// The only blog places (of the 52 with their own subtype and interests) that the model features on merit: Bergamo, Deauville, Liverpool, Lugano,
    /// Manchester, Montreux, Nazare, Sedona (wd:Q80041, museum batch), and Buffalo (wd:Q40435), Rochester (wd:Q49218) and Yaremche (wd:Q146524), which are featured by feat:true overrides since the artist drew their own art (not on merit). All the other entries (and the two canyons above) are scored and not featured.
    static let blogPlacesFeaturedOnMerit: Set<String> = ["wd:Q628", "wd:Q209021", "wd:Q24826", "wd:Q7024", "wd:Q18125", "wd:Q69354", "wd:Q497179", "wd:Q80041", "wd:Q40435", "wd:Q49218", "wd:Q146524",
        // The six Ukrainian cities added at the artist's request (Mariupol, Horlivka, Kamianske, Kremenchuk, Bila Tserkva, Kerch): featured on merit, ratings 5.47-6.48.
        "wd:Q37133", "wd:Q157260", "wd:Q156719", "wd:Q156724", "wd:Q33342", "wd:Q157065"]

    @Test func theFourNewOwnerLandmarksAreFeaturedLandmarks() throws {
        let c = try CatalogDataTests.load()
        for (id, name, country, subtypes) in Self.fourLandmarks {
            let p = try #require(c.place(id: id), "\(name) \(id) missing")
            #expect(!p.retired && p.kind == .landmark && subtypes.contains(p.subtype) && p.interests.isEmpty, "\(name): expected one of \(subtypes.sorted()); kind \(p.kind) subtype \(p.subtype) interests \(p.interests)")
            #expect(p.countryCodes.contains(country), "\(name): countries \(p.countryCodes), expected \(country)")
            #expect(p.aiIsFeatured, "\(name) is featured (ai_featured, or a feat:true override)")
            #expect(p.opinions != PlaceOpinions() && p.opinions.claude != nil, "\(name) has an opinion")
        }
        #expect(c.places.filter { $0.opinions == PlaceOpinions() }.map(\.id).sorted() == NewUSSkiPlaces.ids(c.places).sorted(), "only the new US ski resorts have no ai")
    }

    /// Catalog names are capitalised like titles: the only names that start with a lowercase letter are these three, which really are
    /// written that way (iSimangaliso, al-Azhar, ...). "Palm forest of Vai" (wd:Q168548) was renamed with a capital at the owner's request: it must stay capitalised.
    @Test func realNamesStartWithACapitalExceptTheKnownThree() throws {
        let allowed: Set<String> = ["iSimangaliso Wetland Park", "al-Azhar Mosque", "encampment of Al Marj"]
        let c = try CatalogDataTests.load()
        let lower = Set(c.places.filter { !$0.retired }.map(\.name).filter { $0.first?.isLowercase == true })
        #expect(lower == allowed, "lowercase-initial names: \(lower.sorted())")
        #expect(c.place(id: "wd:Q168548")?.name == "Palm forest of Vai", "Vai keeps its capital")
    }

    /// Owner rule (reversed): Russian places are scored like every other place. No manual rule excludes them: the share of
    /// featured places among RU places is of the same order as elsewhere, and at least 150 of them are featured.
    @Test func russianPlacesAreScoredOnMeritLikeTheRest() throws {
        // The real flag lives in the bundled database (catalog.json has no `rps_featured`); the AI view only supplies ai_rating.
        let c = try BundledRpsCatalog.load()
        let ai = try CatalogDataTests.load()
        let russian = c.places.filter { !$0.retired && $0.countryCodes.contains("RU") }
        try #require((450...480).contains(russian.count), "places listing RU: \(russian.count)")   // measured 462 after audit phase 2 (428 before)
        try #require(russian.contains { $0.countryCodes.count > 1 }, "no multi-country RU place found (10 expected)")
        // Owner decision 2026-12-23: the featured status is `rps_featured` (best RPS >= 7), no override and no country rule. A Russian
        // place is featured exactly when its best RPS reaches the threshold, and the share is of the same order as everywhere else.
        let featured = russian.filter(\.isFeatured)
        #expect((100...200).contains(featured.count), "featured Russian places: \(featured.count)")   // measured 147 of 463
        let wrong = russian.filter { $0.isFeatured != BundledRpsCatalog.isRpsFeatured($0) }.map(\.id)
        #expect(wrong.isEmpty, "RU places whose flag disagrees with best RPS >= 7: \(wrong.prefix(5))")
        let live = c.places.filter { !$0.retired }
        let share = Double(featured.count) / Double(russian.count), overall = Double(live.filter(\.isFeatured).count) / Double(live.count)
        #expect(share > overall / 2 && share < overall * 2, "RU featured share \(share) vs overall \(overall)")
        #expect(russian.allSatisfy { ai.place(id: $0.id)?.aiRating != nil })
    }

    @Test(arguments: [("wd:Q5484", "Caspian Sea"), ("wd:Q5595", "Curonian Spit"), ("wd:Q19253", "Lake Peipus"), ("wd:Q81150", "Uvs Lake"),
                      ("wd:Q217457", "Shkhara"), ("wd:Q725591", "Mount Bazarduzu"), ("wd:Q1997495", "Ubsunur"), ("wd:Q649", "Moscow"),
                      ("wd:Q132783", "Hermitage Museum")])
    func namedRussianPlacesAreAIFeaturedOnMerit(_ row: (String, String)) throws {
        let p = try #require(try CatalogDataTests.load().place(id: row.0), "\(row.1) missing")
        // Measured: all nine are featured (the nine rows were the ones the old Russia exclusion held back).
        #expect(p.countryCodes.contains("RU") && p.aiIsFeatured, "\(row.1): countries \(p.countryCodes), featured \(p.aiIsFeatured)")
    }

    // MARK: Overrides and the preview source

    private func overrides() throws -> [String: [String: Any]] {
        let data = try Data(contentsOf: Self.repoRoot.appendingPathComponent("Scripts/overrides.json"))
        let root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        return try #require(root["places"] as? [String: [String: Any]])
    }

    /// A manual override always wins: feat:true -> ai_featured true, feat:false -> ai_featured false.
    /// The exclusion and override logic lives in the Python build (Scripts/ai_featured*.py), not in Core, so a synthetic Swift fixture
    /// of "a manual true beats the RU exclusion" is impossible; the rule is pinned on the real data instead. No override sits in
    /// Russia today (the exempt path of the RU test never runs), so this test also fails if one appears without winning.
    @Test func theOverridesCarryNoFeatKeyAndTheRemainingOnesStillWinInTheCatalog() throws {
        // Owner decision 2026-12-23: the manual `feat` overrides are gone (the whole subject of the old test). The overrides that remain
        // (subtype, interests, retired, region) must use only known keys, and a `retired` override must retire its place.
        let o = try overrides()
        let c = try CatalogDataTests.load()
        #expect(!o.isEmpty)
        #expect(o.values.allSatisfy { $0["feat"] == nil }, "overrides still carrying feat: \(o.filter { $0.value["feat"] != nil }.keys.sorted().prefix(5))")
        let known: Set<String> = ["note", "subtype", "interests", "retired", "region"]
        let unknownKeys = o.filter { !Set($0.value.keys).isSubset(of: known) }.keys.sorted()
        #expect(unknownKeys.isEmpty, "overrides with unknown keys: \(unknownKeys.prefix(5))")
        for (id, v) in o where v["retired"] as? Bool == true {
            #expect(c.place(id: id)?.retired == true || c.aliases[id] != nil, "\(id) is retired by an override")
        }
    }

    /// Every override id with a feat flag is an active catalog place or an alias that resolves to one; retired places never carry
    /// a feat:true override and are not featured; a `retired` override really retires its place.
    @Test func everyEditorialOverrideIdIsAnActiveOrAliasedPlaceAndRetiredOnesAreNotListed() throws {
        let o = try overrides()
        let c = try CatalogDataTests.load()
        let unknown = o.keys.filter { c.place(id: $0) == nil && c.aliases[$0] == nil }.sorted()
        #expect(unknown.isEmpty, "override ids that are neither places nor aliases: \(unknown.prefix(5))")
        let flagged = o.filter { $0.value["feat"] is Bool }
        let notActive = flagged.keys.filter { id in
            if let p = c.place(id: id) { return p.retired }
            return c.aliases[id] == nil
        }.sorted()
        #expect(notActive.isEmpty, "feat overrides on retired or unknown places: \(notActive.prefix(5))")
        let retiredOverrides = o.filter { $0.value["retired"] as? Bool == true }.keys.sorted()
        #expect(!retiredOverrides.isEmpty, "the audit retired places")
        for id in retiredOverrides {
            let p = c.place(id: id)
            #expect(p?.retired == true, "\(id) is retired by an override")
            #expect(p?.aiIsFeatured != true, "\(id) is retired and not featured")
        }
        let live = c.places.filter { !$0.retired }
        #expect(live.allSatisfy { !retiredOverrides.contains($0.id) }, "no retired place is live")
    }

    /// An alias id (a merged duplicate) never appears as an active place: it only resolves to the kept place.
    @Test func noAliasIdAppearsAsAnActivePlace() throws {
        let c = try CatalogDataTests.load()
        try #require(!c.aliases.isEmpty, "the catalog has aliases")
        let ids = Set(c.places.map(\.id))
        let clash = c.aliases.keys.filter { ids.contains($0) }.sorted()
        #expect(clash.isEmpty, "alias ids that are also places: \(clash.prefix(5))")
        let dangling = c.aliases.filter { c.place(id: $0.key) == nil }.keys.sorted()
        #expect(dangling.isEmpty, "alias ids that resolve to no place: \(dangling.prefix(5))")
    }

    private struct PreviewFile: Decodable {
        struct Row: Decodable { let ai_featured: Bool; let score_featured: Bool; let ai_rating: Double; let ai_confidence: Double; let needs_review: Bool }
        let places: [String: Row]
    }

    /// The catalog values come from Scripts/opinions/ai_featured-preview.json (preset balanced-7500). The preview has no Russia
    /// exclusion; the generator applies the feat:true overrides, but overridden places are still skipped for ai_featured, which is compared for every
    /// other place (Russia included). The catalog rounds
    /// ai_rating to 2 decimals (the preview keeps 3), so ratings match within half a hundredth. A missing file fails loudly.
    @Test func realValuesMatchThePreviewSource() throws {
        let url = Self.repoRoot.appendingPathComponent("Scripts/opinions/ai_featured-preview.json")
        let data = try Data(contentsOf: url)   // throws (fails the test) when the file is missing
        let preview = try JSONDecoder().decode(PreviewFile.self, from: data)
        let skip = Set(try overrides().keys)
        let c = try CatalogDataTests.load()
        var missing: [String] = [], feat: [String] = [], rate: [String] = [], conf: [String] = [], review: [String] = []
        // Every place carries model opinions (the film-location places and the owner's landmarks were scored too), so every place is
        // compared with the preview, except the 327 US ski resorts of 2026-12-23 (empty ratings by owner decision, not in the preview).
        // Any other place without opinions would be a data hole.
        let newSki = NewUSSkiPlaces.ids(c.places)
        let withoutAI = c.places.filter { $0.opinions == PlaceOpinions() && !newSki.contains($0.id) }
        #expect(withoutAI.isEmpty, "places without `ai`: \(withoutAI.count), e.g. \(withoutAI.prefix(3).map(\.id))")
        #expect(newSki.allSatisfy { preview.places[$0] == nil }, "a new ski resort is in the preview")
        for p in c.places where !newSki.contains(p.id) {
            guard let r = preview.places[p.id] else { missing.append(p.id); continue }
            if !skip.contains(p.id) && p.aiIsFeatured != r.ai_featured { feat.append(p.id) }
            if let v = p.aiRating { if abs(v - r.ai_rating) > 0.0051 { rate.append(p.id) } } else { rate.append(p.id) }
            if let v = p.aiConfidence { if abs(v - r.ai_confidence) > 0.0051 { conf.append(p.id) } } else { conf.append(p.id) }
            if p.needsReview != r.needs_review { review.append(p.id) }
        }
        #expect(missing.isEmpty, "\(missing.count) places missing from the preview, e.g. \(missing.prefix(3))")
        #expect(feat.isEmpty, "ai_featured differs from the preview for \(feat.count) places, e.g. \(feat.prefix(3))")
        #expect(rate.isEmpty, "ai_rating differs for \(rate.count) places, e.g. \(rate.prefix(3))")
        #expect(conf.isEmpty, "ai_confidence differs for \(conf.count) places, e.g. \(conf.prefix(3))")
        #expect(review.isEmpty, "ai_review differs for \(review.count) places, e.g. \(review.prefix(3))")
        // The score alone never features a place that the final flag drops: score_featured implies ai_featured.
        // Exception (audit phase 1): the 13 places the editorial audit demoted are featured by score and dropped in the preview. The
        // `feat:false` overrides that recorded them are gone (owner decision 2026-12-23), so the history is pinned here as a frozen list.
        let demoted: Set<String> = ["wd:Q1142729", "wd:Q131397", "wd:Q131626", "wd:Q1348082", "wd:Q145093", "wd:Q1570082", "wd:Q188624",
                                    "wd:Q216402", "wd:Q492760", "wd:Q510876", "wd:Q567833", "wd:Q619135", "wd:Q667124"]
        let scoreOnly = preview.places.filter { $0.value.score_featured && !$0.value.ai_featured }.keys.filter { !demoted.contains($0) }.sorted()
        #expect(scoreOnly.isEmpty, "score_featured but not ai_featured, and not one of the 13 frozen audit demotions: \(scoreOnly.prefix(3)) (\(scoreOnly.count))")
        #expect(preview.places.filter { $0.value.score_featured && !$0.value.ai_featured }.keys.sorted() == demoted.sorted(), "the demotions in the preview are exactly the frozen list")
        #expect(demoted.allSatisfy { c.place(id: $0)?.aiIsFeatured == false }, "every demoted place is not featured in the catalog")
        // The generator reads the live catalog, so the preview holds exactly the catalog's places; the 4 duplicates that were aliased away are in neither.
        #expect(preview.places.count == c.places.count - newSki.count && Set(preview.places.keys) == Set(c.places.map(\.id)).subtracting(newSki), "preview \(preview.places.count) vs catalog \(c.places.count) minus \(newSki.count) new ski resorts")
        for id in ["wd:Q23696223", "wd:Q33707919", "wd:Q64617589", "wd:Q65130425"] {
            #expect(preview.places[id] == nil && !c.places.contains { $0.id == id } && c.aliases[id] != nil, "\(id): aliased away, in neither the catalog nor the preview")
        }
    }
}
