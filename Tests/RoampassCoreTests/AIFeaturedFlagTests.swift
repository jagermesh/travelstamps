import Testing
import Foundation
@testable import RoampassCore

// The app moves from the old featured flag to the AI featured flag (preset balanced-7500).
// Catalog keys on every place: "ai_featured" (bool, always present), "ai_rating" (number, 2 decimals), "ai_confidence" (0...1),
// "ai_review" (true only when the place needs review; omitted otherwise). The old "feat" key is unchanged and means "old featured"
// (absent = true).
// Assumed Core API (names are mine):
//   Place.isFeatured: Bool        // the single flag all screens use: ai_featured when present and a Bool, else the old feat
//                                 // (legacy catalogs without ai_featured keep working)
//   Place.oldFeatured: Bool       // the old "feat" key, absent = true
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

    @Test(arguments: [
        (",\"ai_featured\":true,\"feat\":false", true, false), (",\"ai_featured\":true", true, true), (",\"ai_featured\":false,\"feat\":true", false, true),
        (",\"ai_featured\":false", false, true), (",\"ai_featured\":true,\"feat\":true", true, true), (",\"ai_featured\":false,\"feat\":false", false, false),
        ("", true, true), (",\"feat\":false", false, false), (",\"feat\":true", true, true)])
    func theNewFlagWinsAndTheOldKeyIsKept(_ row: (String, Bool, Bool)) throws {
        let p = try one(row.0)
        #expect(p.isFeatured == row.1, "isFeatured for \(row.0)")
        #expect(p.oldFeatured == row.2, "oldFeatured for \(row.0)")
    }

    @Test(arguments: [",\"ai_featured\":\"yes\"", ",\"ai_featured\":1", ",\"ai_featured\":0", ",\"ai_featured\":null", ",\"ai_featured\":[]", ",\"ai_featured\":{}", ",\"ai_featured\":\"true\""])
    func aMalformedAfeatIsAbsentAndTheOldFlagDecides(_ bad: String) throws {
        let withOldFalse = try one(bad + ",\"feat\":false")
        #expect(!withOldFalse.isFeatured && !withOldFalse.oldFeatured, "\(bad)")
        let withOldAbsent = try one(bad)
        #expect(withOldAbsent.isFeatured && withOldAbsent.oldFeatured, "\(bad)")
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
        let p = try one(",\"ai_featured\":true,\"feat\":false,\"ai_rating\":7.25,\"ai_confidence\":0.85,\"ai_review\":true")
        let back = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(p))
        #expect(back == p && back.isFeatured && !back.oldFeatured && back.aiRating == 7.25 && back.aiConfidence == 0.85 && back.needsReview)
        let legacy = try one(",\"feat\":false")
        let legacyBack = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(legacy))
        #expect(!legacyBack.isFeatured && !legacyBack.oldFeatured)
    }

    // MARK: Everything that depends on featured follows the new flag

    /// n1 ai_featured true (old false), n2 ai_featured false (old true), n3 legacy (no ai_featured, old feat false), n4 legacy featured.
    private func catalog() throws -> Catalog {
        try TestFixtures.catalog(places: [
            Self.place("n1", name: "Zed New", codes: ["US"], pop: 10, extra: ",\"ai_featured\":true,\"feat\":false"),
            Self.place("n2", name: "Zed Old", codes: ["US"], pop: 99, extra: ",\"ai_featured\":false"),
            Self.place("n3", name: "Zed Legacy Off", codes: ["US"], pop: 80, extra: ",\"feat\":false"),
            Self.place("n4", name: "Zed Legacy On", codes: ["FR"], pop: 20),
            Self.place("n5", name: "Zed Park", codes: ["US"], kind: "national", subtype: "national_park", pop: 5, extra: ",\"ai_featured\":true"),
        ])
    }

    @Test func listsCountsAndScopeFollowTheNewFlag() throws {
        let c = try catalog()
        func ids(_ scope: Scope, _ home: String, _ kind: PlaceKind? = nil) -> Set<String> {
            Set(I.ids(c.places(in: scope, homeCountry: home, kind: kind, query: "", featuredOnly: true)))
        }
        #expect(ids(.global, "US") == ["n1", "n4", "n5"])
        #expect(ids(.home, "US") == ["n1", "n5"] && ids(.home, "FR") == ["n4"])
        #expect(ids(.global, "US", .landmark) == ["n1", "n4"])
        #expect(c.featuredCount(in: .global, homeCountry: "US", kind: .landmark) == 2)
        #expect(c.featuredCount(in: .home, homeCountry: "US", kind: .landmark) == 1)
        #expect(c.featuredCount(in: .global, homeCountry: "US", group: .landmarks) == 2)
        #expect(c.featuredCount(in: .global, homeCountry: "US", group: .nationalParks) == 1)
        // Unfiltered lists still hold every place.
        #expect(Set(I.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: ""))) == ["n1", "n2", "n3", "n4", "n5"])
    }

    @Test func suggestionsAndTheRestFollowTheNewFlag() throws {
        let c = try catalog()
        #expect(I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [])) == ["n4", "n1", "n5"])
        let rest = c.restOfPlaces(in: .global, homeCountry: "US", kind: nil, interests: [], hiddenBase: [], excluding: ["n4"], offset: 0, limit: 10).map(\.id)
        #expect(rest == ["n1", "n5"], "featured by the new flag only, ordered by popularity: \(rest)")
    }

    @Test func theFeaturedFlagStillRanksAheadOfPopularityInSearch() throws {
        let c = try catalog()
        let r = I.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "Zed"))
        #expect(Array(r.prefix(3)) == ["n4", "n1", "n5"], "featured (new flag) first, then popularity: \(r)")
        #expect(Array(r.suffix(2)) == ["n2", "n3"], "non-featured by popularity: \(r)")
    }

    @Test func progressTotalsUseTheNewFlagAndVisitsToNonFeaturedPlacesStillCount() throws {
        let c = try catalog()
        let none = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US")
        #expect(none.total == 3, "n1, n4, n5 are featured")
        let v = [A.visit("n1", day: 1), A.visit("n2", day: 2), A.visit("n3", day: 3)]
        let s = Progress.summary(catalog: c, visits: v, scope: .global, homeCountry: "US")
        #expect(s.visited == 1 && s.total == 3 && s.extraVisited == 2, "n2 and n3 are extra visits, never dropped")
        // The Journey and the awards still see all three visits.
        #expect(Set(ActivityJournal.build(visits: v, catalog: c, homeCountry: "US").map(\.id)).isSuperset(of: ["visited:n1", "visited:n2", "visited:n3"]))
        let places = try A.series(Awards.compute(visits: v, catalog: c, homeCountry: "US"), .places)
        #expect(places.earned.first?.id == "places.1")
        #expect(PassportPages.build(visits: v, catalog: c, homeCountry: "US").visitedCount == 3)
    }

    @Test func memberAndGroupMembershipUseTheNewFlag() throws {
        let c = try catalog()
        #expect(try #require(c.place(id: "n1")).groups(enabled: [], hiddenBase: []) == [.landmarks])
        #expect(try #require(c.place(id: "n2")).groups(enabled: [], hiddenBase: []).isEmpty)
        #expect(!(try #require(c.place(id: "n2")).isShown(enabled: [], hiddenBase: [])))
        #expect(try #require(c.place(id: "n1")).isShown(enabled: []))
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
        let badConf = raw.filter { p in (p["ai_confidence"] as? Double).map { !(0...1).contains($0) } ?? true }.compactMap { $0["id"] as? String }
        #expect(badConf.isEmpty, "\(badConf.count) places with a missing or invalid ai_confidence, e.g. \(badConf.prefix(3))")
        let badRate = raw.filter { !(($0["ai_rating"] as? Double) != nil || ($0["ai_rating"] as? Int) != nil) }.compactMap { $0["id"] as? String }
        #expect(badRate.isEmpty, "\(badRate.count) places without a numeric ai_rating")
        #expect(raw.allSatisfy { $0["ai_review"] == nil || ($0["ai_review"] as? Bool) == true }, "ai_review is only present as true")
    }

    @Test func theRealCatalogCountsMatchThePreset() throws {
        let c = try CatalogDataTests.load()
        let live = c.places.filter { !$0.retired }
        let featured = live.filter { $0.isFeatured }.count
        #expect((9_030...9_580).contains(featured), "ai_featured true: \(featured)")   // measured 9,303 after audit phase 3 (8,871 after phase 2; 8,364 after phase 1). Owner 2026-12-22: no limits, all good places are in Explore; the old 7,000..8,000 bound is lifted.
        let review = live.filter { $0.needsReview }.count
        #expect((3_900...4_150).contains(review), "needs review: \(review)")      // measured 4,019
        #expect((9_690...9_730).contains(live.filter { $0.oldFeatured }.count), "old feat count: \(live.filter { $0.oldFeatured }.count)")   // measured 9,709 after audit phase 3 (9,385 after phase 1; places without a feat key count as old-featured)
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

    @Test func thePlacesWithNamedArtAreFeaturedByTheOverridesWhereTheScoreLeavesThemOut() throws {
        let o = try overrides()
        let namedAll = try namedArtIDs()
        let c = try CatalogDataTests.load()
        // Art left under the id of a merged duplicate (a catalog alias) is information, not a failure: the kept place carries the rule.
        let named = namedAll.filter { c.aliases[$0] == nil }
        let preview = try JSONDecoder().decode(PreviewFile.self, from: Data(contentsOf: Self.repoRoot.appendingPathComponent("Scripts/opinions/ai_featured-preview.json")))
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
            #expect(c.place(id: id) != nil && c.place(id: id)?.isFeatured == false, "exception \(id) must exist and not be featured")
            #expect((o[id]?["feat"] as? Bool) != true, "exception \(id) must have no feat:true override")
        }
        let notFeatured = named.subtracting(exceptions).filter { c.place(id: $0)?.isFeatured != true }.sorted()
        #expect(notFeatured.isEmpty, "named-art places not featured: \(notFeatured.prefix(5)) (\(notFeatured.count))")

        // 2. The ones the score leaves out are overridden to featured.
        // The preview's ai_featured includes the overrides; score_featured is the score alone (before overrides).
        let scoreLeavesOut = named.subtracting(exceptions).filter { preview.places[$0]?.score_featured != true }
        // A wide sanity band, not a pin: each art batch adds cities the score leaves out (149 at 1,133 named art, 169 at 1,151 after the Ukrainian cities).
        #expect((100...400).contains(scoreLeavesOut.count) && scoreLeavesOut.count < named.count, "named art left out by the score alone: \(scoreLeavesOut.count) of \(named.count)")
        let unrescued = scoreLeavesOut.filter { (o[$0]?["feat"] as? Bool) != true }.sorted()
        #expect(unrescued.isEmpty, "named-art places the score does not feature and no override rescues: \(unrescued.prefix(5)) (\(unrescued.count))")

        // 3. No stray overrides: each one is a named-art place or an owner-forced include, and each forced include exists and is featured.
        // Owner rule (audit phase 1, 2026-12-22): overrides may also hold editorial feat true/false (and subtype, interests, retired
        // entries), all marked by a note that starts with "external audit".
        let editorial = Set(o.filter { (($0.value["note"] as? String) ?? "").hasPrefix("external audit") }.keys)
        let stray = Set(o.keys).subtracting(namedAll).subtracting(Self.ownerForcedIncludes).subtracting(editorial).sorted()
        #expect(stray.isEmpty, "overrides that are neither named art, a forced include nor an editorial audit entry: \(stray.prefix(5))")
        for id in Self.ownerForcedIncludes {
            #expect((o[id]?["feat"] as? Bool) == true, "forced include \(id) has no feat:true override")
            #expect(c.place(id: id)?.isFeatured == true, "forced include \(id) is not a featured catalog place")
        }

        // 4. The expected count follows from the data.
        let expected = scoreLeavesOut.count + Self.ownerForcedIncludes.count
        #expect(o.count >= expected, "override places: \(o.count), at least \(expected) needed (\(scoreLeavesOut.count) named art left out by the score + \(Self.ownerForcedIncludes.count) forced)")
        #expect(o.count - editorial.count <= expected + 100, "override places: \(o.count - editorial.count) without the \(editorial.count) editorial ones: many overrides rescue places the score already features")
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
                    || p.opinions == PlaceOpinions() {
                    bad.append("\(id) \(p.name) (list: \(item.name)): kind \(p.kind) subtype \(p.subtype) (want \(wantSubtype)) interests \(p.interests) (want \(wantInterests))")
                }
                continue
            }
            if Self.scoredNotFeatured.contains(id) {   // blog canyons scored by the model, not featured on merit
                if p.retired || p.name != item.name || p.kind != .landmark || p.subtype != "landmark" || !p.interests.isEmpty || p.opinions == PlaceOpinions() {
                    bad.append("\(id) \(p.name): expected a plain scored landmark; kind \(p.kind) subtype \(p.subtype) interests \(p.interests) featured \(p.isFeatured)")
                }
                continue
            }
            let expectedSubtype = Self.fourLandmarks.first { $0.id == id }?.subtypes ?? ["landmark"]   // Chichen Itza, Persepolis, Teotihuacan are archaeological sites
            if p.retired || p.kind != .landmark || !expectedSubtype.contains(p.subtype) || !p.interests.isEmpty || !p.isFeatured || p.opinions == PlaceOpinions() {
                bad.append("\(id) \(p.name): kind \(p.kind) subtype \(p.subtype) interests \(p.interests) featured \(p.isFeatured)")
            }
        }
        #expect(bad.isEmpty, "\(bad.count) owner landmarks off: \(bad.prefix(3))")
        let redSquare = try #require(c.place(id: "wd:Q41116"))
        #expect(redSquare.countryCodes == ["RU"] && redSquare.isFeatured && (redSquare.aiRating ?? 0) > 9, "Red Square: RU only, featured on merit (9.52)")
        for id in ["wd:Q11259", "wd:Q160409", "wd:Q11277"] {
            #expect(c.place(id: id)?.isFeatured == true, "\(id) is featured by score")
            #expect(o[id] != nil, "\(id) stays an owner override")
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
            #expect(p.isFeatured, "\(name) is featured (ai_featured, or a feat:true override)")
            #expect(p.opinions != PlaceOpinions() && p.opinions.claude != nil, "\(name) has an opinion")
        }
        #expect(c.places.allSatisfy { $0.opinions != PlaceOpinions() }, "every place has ai")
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

    @Test func tokyoAndAlKhaznehAreNewlyFeaturedAndWereNotOld() throws {
        let c = try CatalogDataTests.load()
        for (id, name) in [("wd:Q7473516", "Tokyo"), ("wd:Q1259626", "Al Khazneh")] {
            let p = try #require(c.place(id: id), "\(name) missing")
            #expect(p.isFeatured && !p.oldFeatured, "\(name): ai_featured \(p.isFeatured), old \(p.oldFeatured)")
        }
    }

    /// Owner rule (reversed): Russian places are scored like every other place. No manual rule excludes them: the share of
    /// featured places among RU places is of the same order as elsewhere, and at least 150 of them are featured.
    @Test func russianPlacesAreScoredOnMeritLikeTheRest() throws {
        let c = try CatalogDataTests.load()
        let russian = c.places.filter { !$0.retired && $0.countryCodes.contains("RU") }
        try #require((450...480).contains(russian.count), "places listing RU: \(russian.count)")   // measured 462 after audit phase 2 (428 before)
        try #require(russian.contains { $0.countryCodes.count > 1 }, "no multi-country RU place found (10 expected)")
        let featured = russian.filter(\.isFeatured)
        #expect((180...230).contains(featured.count), "featured Russian places: \(featured.count)")   // measured 202 after audit phase 1 (174 before)
        // Merit, not a rule: every RU place has a rating, and the featured ones rate at least as high as the non-featured ones (a
        // manual override aside), so no place is held back by its country.
        #expect(russian.allSatisfy { $0.aiRating != nil })
        let skip = Set(try overrides().keys)
        let lowestFeatured = featured.filter { !skip.contains($0.id) }.compactMap(\.aiRating).min() ?? 0
        #expect(lowestFeatured > 4, "the featured floor of RU places (no override): \(lowestFeatured)")   // measured 4.9, so the check below has teeth
        let held = russian.filter { !$0.isFeatured && ($0.aiRating ?? 0) > lowestFeatured + 0.5 }
        #expect(held.isEmpty, "RU places rated well above the featured floor but not featured: \(held.prefix(5).map(\.name))")
        // Of the 174 featured, 89 were not featured by the old flag: the AI flag now adds Russian places the old one missed.
        #expect(featured.filter { !$0.oldFeatured }.count >= 60, "RU places newly featured: \(featured.filter { !$0.oldFeatured }.count)")   // measured 89
    }

    @Test(arguments: [("wd:Q5484", "Caspian Sea"), ("wd:Q5595", "Curonian Spit"), ("wd:Q19253", "Lake Peipus"), ("wd:Q81150", "Uvs Lake"),
                      ("wd:Q217457", "Shkhara"), ("wd:Q725591", "Mount Bazarduzu"), ("wd:Q1997495", "Ubsunur"), ("wd:Q649", "Moscow"),
                      ("wd:Q132783", "Hermitage Museum")])
    func namedRussianPlacesAreAIFeaturedOnMerit(_ row: (String, String)) throws {
        let p = try #require(try CatalogDataTests.load().place(id: row.0), "\(row.1) missing")
        // Measured: all nine are featured (the nine rows were the ones the old Russia exclusion held back).
        #expect(p.countryCodes.contains("RU") && p.isFeatured, "\(row.1): countries \(p.countryCodes), featured \(p.isFeatured)")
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
    @Test func everyManualOverrideWinsInTheCatalog() throws {
        let o = try overrides()
        let c = try CatalogDataTests.load()
        let values = Set(o.values.compactMap { $0["feat"] as? Bool })
        #expect(values == [true, false], "override feat values: \(values) (feat:true named art and editorial promotes, feat:false editorial demotes: each must win)")
        let wrongTrue = o.filter { ($0.value["feat"] as? Bool) == true }.keys.filter { c.place(id: $0)?.isFeatured != true }
        #expect(wrongTrue.isEmpty, "feat:true overrides that are not ai_featured: \(wrongTrue.sorted())")
        let wrongFalse = o.filter { ($0.value["feat"] as? Bool) == false }.keys.filter { c.place(id: $0)?.isFeatured != false }
        #expect(wrongFalse.isEmpty, "feat:false overrides that are ai_featured: \(wrongFalse.sorted())")
        // Editorial promotes can sit in Russia (it is scored like any country): a Russian override still wins, true or false.
        let inRussia = o.filter { c.place(id: $0.key)?.countryCodes.contains("RU") == true && $0.value["feat"] is Bool }
        let russiaWrong = inRussia.filter { c.place(id: $0.key)?.isFeatured != ($0.value["feat"] as? Bool) }.keys.sorted()
        #expect(russiaWrong.isEmpty, "overrides inside Russia that do not win: \(russiaWrong)")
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
            #expect(p?.isFeatured != true, "\(id) is retired and not featured")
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
        // Every place carries model opinions now (the film-location places and the owner's landmarks were scored too), so every place is
        // compared with the preview. A place without opinions would be a data hole.
        let withoutAI = c.places.filter { $0.opinions == PlaceOpinions() }
        #expect(withoutAI.isEmpty, "places without `ai`: \(withoutAI.count), e.g. \(withoutAI.prefix(3).map(\.id))")
        for p in c.places {
            guard let r = preview.places[p.id] else { missing.append(p.id); continue }
            if !skip.contains(p.id) && p.isFeatured != r.ai_featured { feat.append(p.id) }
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
        // Exception (audit phase 1): the places an override demotes (feat:false) are featured by score and dropped by the override.
        let demoted = Set(try overrides().filter { ($0.value["feat"] as? Bool) == false }.keys)
        let scoreOnly = preview.places.filter { $0.value.score_featured && !$0.value.ai_featured }.keys.filter { !demoted.contains($0) }.sorted()
        #expect(scoreOnly.isEmpty, "score_featured but not ai_featured, and not demoted by an override: \(scoreOnly.prefix(3)) (\(scoreOnly.count))")
        #expect(demoted.allSatisfy { c.place(id: $0)?.isFeatured == false }, "every demoted place is not featured in the catalog")
        // The generator reads the live catalog, so the preview holds exactly the catalog's places; the 4 duplicates that were aliased away are in neither.
        #expect(preview.places.count == c.places.count && Set(preview.places.keys) == Set(c.places.map(\.id)), "preview \(preview.places.count) vs catalog \(c.places.count)")
        for id in ["wd:Q23696223", "wd:Q33707919", "wd:Q64617589", "wd:Q65130425"] {
            #expect(preview.places[id] == nil && !c.places.contains { $0.id == id } && c.aliases[id] != nil, "\(id): aliased away, in neither the catalog nor the preview")
        }
    }
}
