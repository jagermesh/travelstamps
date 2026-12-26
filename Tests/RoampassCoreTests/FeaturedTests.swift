import Testing
import Foundation
@testable import RoampassCore

private enum FeatFixture {
    static func place(_ id: String, _ name: String, _ codes: [String], _ kind: String,
                      feat: Bool? = nil, pop: Int? = nil, region: String? = nil,
                      retired: Bool = false, subtype: String = "x") -> String {
        var extra = ""
        if let feat { extra += ",\"rps_featured\":\(feat)" }   // owner decision 2026-12-23: the flag is `rps_featured` (the legacy `feat` is gone)
        if let pop { extra += ",\"pop\":\(pop)" }
        if let region { extra += ",\"region\":\"\(region)\"" }
        if retired { extra += ",\"retired\":true" }
        let c = codes.map { "\"\($0)\"" }.joined(separator: ",")
        return "{\"id\":\"\(id)\",\"name\":\"\(name)\",\"countryCodes\":[\(c)],\"kind\":\"\(kind)\","
            + "\"subtype\":\"\(subtype)\",\"biome\":\"forest\",\"latitude\":10,\"longitude\":20\(extra)}"
    }

    /// US: national Alpha (featured), Beta (not), Gamma (retired, featured); regional Delta (not), Echo (featured);
    /// protected Foxtrot (not, only non-featured protected); landmark Golf (featured).
    /// CH/FR Mont Blanc landmark (not); CH Zurich landmark (featured); AQ Ice Reserve protected (not).
    static func mixed() throws -> Catalog {
        try TestFixtures.catalog(places: [
            place("wd:1", "Alpha National", ["US"], "national", pop: 50),
            place("wd:2", "Beta National", ["US"], "national", feat: false, pop: 90),
            place("wd:3", "Gamma Old", ["US"], "national", pop: 99, retired: true),
            place("wd:4", "Delta State", ["US"], "regional", feat: false, pop: 10),
            place("wd:5", "Echo State", ["US"], "regional", feat: true, pop: 20),
            place("wd:6", "Foxtrot Reserve", ["US"], "protected", feat: false, region: "Alaska"),
            place("wd:7", "Golf Tower", ["US"], "landmark", pop: 30),
            place("wd:8", "Mont Blanc", ["CH", "FR"], "landmark", feat: false, pop: 70),
            place("wd:9", "Zürich Old Town", ["CH"], "landmark", feat: true, pop: 40),
            place("wd:10", "Ice Reserve", ["AQ"], "protected", feat: false),
        ])
    }

    static func visit(_ id: String) -> Visit {
        Visit(id: UUID(), placeID: id, visitedAt: nil, note: "", inscription: "", stampSeed: 1,
              createdAt: Date(timeIntervalSince1970: 0), updatedAt: Date(timeIntervalSince1970: 0))
    }

    static func ids(_ ps: [Place]) -> [String] { ps.map(\.id) }
}

struct FeaturedPlaceCodingTests {
    private func decode(_ json: String) throws -> Place {
        try JSONDecoder().decode(Place.self, from: Data(json.utf8))
    }
    private func encodedObject(_ p: Place) throws -> [String: Any] {
        let data = try JSONEncoder().encode(p)
        return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func absentFeatKeyMeansFeatured() throws {
        let p = try decode(FeatFixture.place("wd:1", "A", ["US"], "national"))
        #expect(p.isFeatured == true)
    }

    @Test func featFalseDecodesAsNotFeatured() throws {
        let p = try decode(FeatFixture.place("wd:1", "A", ["US"], "national", feat: false))
        #expect(p.isFeatured == false)
    }

    @Test func featTrueDecodesAsFeatured() throws {
        let p = try decode(FeatFixture.place("wd:1", "A", ["US"], "national", feat: true))
        #expect(p.isFeatured == true)
    }

    @Test func featuredPlaceDoesNotWriteFeatKey() throws {
        let absent = try decode(FeatFixture.place("wd:1", "A", ["US"], "national"))
        let explicit = try decode(FeatFixture.place("wd:2", "B", ["US"], "national", feat: true))
        #expect(try encodedObject(absent)["feat"] == nil)
        #expect(try encodedObject(explicit)["feat"] == nil)
    }

    @Test func nonFeaturedPlaceNeverWritesTheLegacyFeatKey() throws {
        let p = try decode(FeatFixture.place("wd:1", "A", ["US"], "national", feat: false))
        #expect(try encodedObject(p)["feat"] == nil)
    }

    @Test func legacyFeatKeyIsIgnoredWhenDecoding() throws {
        let json = "{\"id\":\"wd:1\",\"name\":\"A\",\"countryCodes\":[\"US\"],\"kind\":\"national\",\"subtype\":\"x\","
            + "\"biome\":\"forest\",\"latitude\":10,\"longitude\":20,\"feat\":false}"
        #expect(try decode(json).isFeatured == true)
    }

    @Test func nonFeaturedRoundTripKeepsFlagAndOtherFields() throws {
        let p = try decode(FeatFixture.place("wd:1", "A", ["US"], "regional", feat: false, pop: 7, region: "Utah"))
        let back = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(p))
        #expect(back == p)
        #expect(back.isFeatured == false)
        #expect(back.popularity == 7)
        #expect(back.region == "Utah")
    }

    @Test func featuredRoundTripStaysFeatured() throws {
        let p = try decode(FeatFixture.place("wd:1", "A", ["US"], "national"))
        let back = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(p))
        #expect(back == p)
        #expect(back.isFeatured)
    }

    @Test func catalogDecodeKeepsFlagPerPlace() throws {
        let c = try FeatFixture.mixed()
        #expect(c.place(id: "wd:1")?.isFeatured == true)
        #expect(c.place(id: "wd:2")?.isFeatured == false)
        #expect(c.place(id: "wd:5")?.isFeatured == true)
    }

    @Test func oldCatalogFixturesAreAllFeatured() throws {
        let c = try TestFixtures.standard()
        #expect(c.places.allSatisfy { $0.isFeatured })
    }
}

struct FeaturedPlacesTests {
    @Test func defaultCallStillReturnsNonFeaturedPlaces() throws {
        let c = try FeatFixture.mixed()
        let r = c.places(in: .home, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())
        #expect(FeatFixture.ids(r) == ["wd:1", "wd:2", "wd:4", "wd:5", "wd:6", "wd:7"])
    }

    @Test func featuredOnlyFalseEqualsDefault() throws {
        let c = try FeatFixture.mixed()
        let a = c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())
        let b = c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: false, enabled: Enabled.of())
        #expect(a == b)
    }

    @Test func featuredOnlyKeepsOnlyFeaturedHome() throws {
        let c = try FeatFixture.mixed()
        let r = c.places(in: .home, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of())
        #expect(FeatFixture.ids(r) == ["wd:1", "wd:5", "wd:7"])
    }

    @Test func featuredOnlyKeepsOnlyFeaturedGlobalInNameOrder() throws {
        let c = try FeatFixture.mixed()
        let r = c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of())
        #expect(FeatFixture.ids(r) == ["wd:1", "wd:5", "wd:7", "wd:9"])
    }

    @Test func featuredOnlyOrderIsSubsequenceOfFullOrder() throws {
        let c = try FeatFixture.mixed()
        let all = FeatFixture.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()))
        let feat = FeatFixture.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of()))
        #expect(feat == all.filter { feat.contains($0) })
        #expect(feat.count < all.count)
    }

    @Test func featuredOnlyWithKindFilter() throws {
        let c = try FeatFixture.mixed()
        let nat = c.places(in: .home, homeCountry: "US", kind: .national, query: "", featuredOnly: true, enabled: Enabled.of())
        #expect(FeatFixture.ids(nat) == ["wd:1"])
        let prot = c.places(in: .home, homeCountry: "US", kind: .protected, query: "", featuredOnly: true, enabled: Enabled.of())
        #expect(prot.isEmpty)
    }

    @Test func retiredStaysExcludedEvenWhenFeatured() throws {
        let c = try FeatFixture.mixed()
        #expect(c.place(id: "wd:3")?.isFeatured == true)
        for f in [true, false] {
            let r = c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: f, enabled: Enabled.of())
            #expect(!FeatFixture.ids(r).contains("wd:3"))
        }
    }

    @Test func searchFindsNonFeaturedWhenNotFeaturedOnly() throws {
        let c = try FeatFixture.mixed()
        let r = c.places(in: .home, homeCountry: "US", kind: nil, query: "beta", enabled: Enabled.of())
        #expect(FeatFixture.ids(r) == ["wd:2"])
        let r2 = c.places(in: .home, homeCountry: "US", kind: nil, query: "beta", featuredOnly: false, enabled: Enabled.of())
        #expect(FeatFixture.ids(r2) == ["wd:2"])
    }

    @Test func searchDoesNotFindNonFeaturedWhenFeaturedOnly() throws {
        let c = try FeatFixture.mixed()
        let r = c.places(in: .home, homeCountry: "US", kind: nil, query: "beta", featuredOnly: true, enabled: Enabled.of())
        #expect(r.isEmpty)
    }

    @Test func searchMixedResultsFilterOnlyNonFeatured() throws {
        let c = try FeatFixture.mixed()
        let all = c.places(in: .home, homeCountry: "US", kind: nil, query: "national", enabled: Enabled.of())
        #expect(FeatFixture.ids(all) == ["wd:1", "wd:2"], "both are word-start matches: by folded name (Alpha, Beta); the featured flag and popularity do not rank")
        let feat = c.places(in: .home, homeCountry: "US", kind: nil, query: "national", featuredOnly: true, enabled: Enabled.of())
        #expect(FeatFixture.ids(feat) == ["wd:1"])
    }

    @Test func regionSearchFindsNonFeaturedOnlyWithoutFeaturedOnly() throws {
        let c = try FeatFixture.mixed()
        #expect(FeatFixture.ids(c.places(in: .home, homeCountry: "US", kind: nil, query: "alaska", enabled: Enabled.of())) == ["wd:6"])
        #expect(c.places(in: .home, homeCountry: "US", kind: nil, query: "alaska", featuredOnly: true, enabled: Enabled.of()).isEmpty)
    }

    @Test func featuredOnlyQueryWithDiacriticsStillWorks() throws {
        let c = try FeatFixture.mixed()
        let r = c.places(in: .global, homeCountry: "US", kind: nil, query: "zurich", featuredOnly: true, enabled: Enabled.of())
        #expect(FeatFixture.ids(r) == ["wd:9"])
    }

    @Test func nonFeaturedMultiCountryPlaceFollowsScope() throws {
        let c = try FeatFixture.mixed()
        // Mont Blanc (wd:8) is non-featured and lists CH and FR: both homes see it, other homes do not.
        let fr = c.places(in: .home, homeCountry: "FR", kind: nil, query: "", enabled: Enabled.of())
        #expect(FeatFixture.ids(fr) == ["wd:8"])
        #expect(c.places(in: .home, homeCountry: "FR", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of()).isEmpty)
        let ch = c.places(in: .home, homeCountry: "CH", kind: nil, query: "", enabled: Enabled.of())
        #expect(Set(FeatFixture.ids(ch)) == ["wd:8", "wd:9"])
        #expect(FeatFixture.ids(c.places(in: .home, homeCountry: "CH", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of())) == ["wd:9"])
        #expect(!FeatFixture.ids(c.places(in: .home, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())).contains("wd:8"))
    }

    @Test func emptyCatalogGivesEmptyPlacesGroupsPopularAndSummary() throws {
        let c = try TestFixtures.catalog(places: [])
        for scope in [Scope.home, .global] {
            #expect(c.places(in: scope, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()).isEmpty)
            #expect(c.places(in: scope, homeCountry: "US", kind: nil, query: "park", featuredOnly: true, enabled: Enabled.of()).isEmpty)
            #expect(c.groups(in: scope, homeCountry: "US").isEmpty)
            #expect(c.groups(in: scope, homeCountry: "US", featuredOnly: true).isEmpty)
            #expect(c.popular(in: scope, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of()).isEmpty)
            let s = Progress.summary(catalog: c, visits: [FeatFixture.visit("wd:1")], scope: scope, homeCountry: "US", enabled: Enabled.of())
            #expect(s == ProgressSummary(visited: 0, total: 0, kinds: [], extraVisited: 0))
        }
    }
}

struct FeaturedGroupsTests {
    @Test func groupsDefaultCountsNonFeatured() throws {
        let c = try FeatFixture.mixed()
        #expect(c.groups(in: .home, homeCountry: "US") == [.national, .regional, .protected, .landmark])
    }

    @Test func groupsFeaturedOnlyHidesKindWithOnlyNonFeatured() throws {
        let c = try FeatFixture.mixed()
        #expect(c.groups(in: .home, homeCountry: "US", featuredOnly: true) == [.national, .regional, .landmark])
        #expect(c.groups(in: .home, homeCountry: "US", featuredOnly: false) == [.national, .regional, .protected, .landmark])
    }

    @Test func groupsFeaturedOnlyEmptyScopeWhenAllNonFeatured() throws {
        let c = try FeatFixture.mixed()
        #expect(c.groups(in: .home, homeCountry: "AQ", featuredOnly: true).isEmpty)
        #expect(c.groups(in: .home, homeCountry: "AQ") == [.protected])
    }

    @Test func groupsFeaturedOnlyIgnoresRetiredFeatured() throws {
        let c = try TestFixtures.catalog(places: [
            FeatFixture.place("wd:1", "Old", ["US"], "national", retired: true),
            FeatFixture.place("wd:2", "Other", ["US"], "landmark"),
        ])
        #expect(c.groups(in: .home, homeCountry: "US", featuredOnly: true) == [.landmark])
    }

    @Test func groupsGlobalFeaturedOnly() throws {
        let c = try FeatFixture.mixed()
        #expect(c.groups(in: .global, homeCountry: "US", featuredOnly: true) == [.national, .regional, .landmark])
    }
}

struct FeaturedPopularTests {
    @Test func popularReturnsOnlyFeatured() throws {
        let c = try FeatFixture.mixed()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 20, excluding: [], enabled: Enabled.of())
        // Nothing is rated, so the order is the folded name (Alpha, Echo, Golf, Zurich); popularity does not rank any more (2026-12-23).
        #expect(FeatFixture.ids(r) == ["wd:1", "wd:5", "wd:7", "wd:9"])
    }

    @Test func popularSkipsHigherPopularityNonFeatured() throws {
        let c = try FeatFixture.mixed()
        let r = c.popular(in: .home, homeCountry: "US", kind: .national, limit: 5, excluding: [], enabled: Enabled.of())
        #expect(FeatFixture.ids(r) == ["wd:1"])
    }

    @Test func popularLimitCountsOnlyFeatured() throws {
        let c = try FeatFixture.mixed()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 2, excluding: [], enabled: Enabled.of())
        #expect(FeatFixture.ids(r) == ["wd:1", "wd:5"])
    }

    @Test func popularExcludingStillWorksWithFeatured() throws {
        let c = try FeatFixture.mixed()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 20, excluding: ["wd:9"], enabled: Enabled.of())
        #expect(FeatFixture.ids(r) == ["wd:1", "wd:5", "wd:7"])
    }

    @Test func popularEmptyWhenOnlyNonFeaturedInScope() throws {
        let c = try FeatFixture.mixed()
        #expect(c.popular(in: .home, homeCountry: "AQ", kind: nil, limit: 5, excluding: [], enabled: Enabled.of()).isEmpty)
    }

    @Test func popularWithZeroOrNegativeLimitIsEmpty() throws {
        let c = try FeatFixture.mixed()
        #expect(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 0, excluding: [], enabled: Enabled.of()).isEmpty)
        #expect(c.popular(in: .global, homeCountry: "US", kind: nil, limit: -3, excluding: [], enabled: Enabled.of()).isEmpty)
        #expect(c.popular(in: .home, homeCountry: "US", kind: .national, limit: -1, excluding: [], enabled: Enabled.of()).isEmpty)
    }

    @Test func popularUnratedPlacesFollowFoldedNameThenIdNotPopularity() throws {
        let c = try TestFixtures.catalog(places: [
            FeatFixture.place("wd:3", "Same", ["US"], "national", pop: 50),
            FeatFixture.place("wd:2", "Same", ["US"], "national", pop: 50),
            FeatFixture.place("wd:1", "Zulu", ["US"], "national", pop: 50),
            FeatFixture.place("wd:4", "Äardvark", ["US"], "national", pop: 50),
            FeatFixture.place("wd:5", "Top", ["US"], "national", pop: 60),
        ])
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of())
        // No ratings: folded name (aardvark, same, same by id, top, zulu); the higher popularity of wd:5 no longer puts it first.
        #expect(FeatFixture.ids(r) == ["wd:4", "wd:2", "wd:3", "wd:5", "wd:1"])
    }

    @Test func popularStillExcludesRetiredFeatured() throws {
        let c = try FeatFixture.mixed()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 20, excluding: [], enabled: Enabled.of())
        #expect(!FeatFixture.ids(r).contains("wd:3"))
    }
}

struct FeaturedProgressTests {
    private func summary(_ c: Catalog, _ ids: [String], _ scope: Scope, _ home: String = "US") -> ProgressSummary {
        Progress.summary(catalog: c, visits: ids.map(FeatFixture.visit), scope: scope, homeCountry: home, enabled: Enabled.of())
    }

    @Test func totalsCountOnlyFeaturedInScope() throws {
        let c = try FeatFixture.mixed()
        let s = summary(c, [], .home)
        #expect(s.total == 3)
        #expect(s.visited == 0)
        #expect(s.extraVisited == 0)
        #expect(s.kinds.first { $0.kind == .national }?.total == 1)
        #expect(s.kinds.first { $0.kind == .regional }?.total == 1)
        #expect(s.kinds.first { $0.kind == .landmark }?.total == 1)
    }

    @Test func totalsGlobalCountOnlyFeatured() throws {
        let c = try FeatFixture.mixed()
        let s = summary(c, [], .global)
        #expect(s.total == 4)
        #expect(s.kinds.first { $0.kind == .landmark }?.total == 2)
    }

    @Test func visitsToFeaturedCountInNumerator() throws {
        let c = try FeatFixture.mixed()
        let s = summary(c, ["wd:1", "wd:7"], .home)
        #expect(s.visited == 2)
        #expect(s.extraVisited == 0)
        #expect(s.kinds.first { $0.kind == .national }?.visited == 1)
        #expect(s.kinds.first { $0.kind == .landmark }?.visited == 1)
    }

    @Test func visitsToNonFeaturedPlacesCountInTheNumeratorAndTheDenominator() throws {
        // Owner decision 2026-12-23: a visited place below the featured threshold still counts, on both sides (was: extraVisited only).
        let c = try FeatFixture.mixed()
        let s = summary(c, ["wd:2", "wd:4"], .home)
        #expect(s.visited == 2)
        #expect(s.extraVisited == 0)
        #expect(s.total == 5, "wd:1, wd:5, wd:7 featured, plus the two visited non-featured places")
        #expect(s.kinds.map(\.kind) == [.national, .regional, .landmark])
        #expect(s.kinds.map(\.visited) == [1, 1, 0])
        #expect(s.kinds.map(\.total) == [2, 2, 1])
    }

    @Test func mixedFeaturedAndNonFeaturedVisitsAllCountOnBothSides() throws {
        let c = try FeatFixture.mixed()
        let s = summary(c, ["wd:1", "wd:2", "wd:6"], .home)
        #expect(s.visited == 3)
        #expect(s.extraVisited == 0)
        #expect(s.total == 5, "3 featured + wd:2 + wd:6")
        #expect(s.kinds.first { $0.kind == .national }?.visited == 2)
        #expect(s.kinds.first { $0.kind == .protected } == KindProgress(kind: .protected, visited: 1, total: 1))
    }

    @Test func visitedPlacesCountOnceWhateverTheirFlagAndHowManyVisits() throws {
        let c = try FeatFixture.mixed()
        let s = summary(c, ["wd:2", "wd:2", "wd:2", "wd:1", "wd:1"], .home)
        #expect(s.extraVisited == 0)
        #expect(s.visited == 2, "each distinct place once: wd:2 (non-featured) and wd:1")
        #expect(s.total == 4)
    }

    @Test func retiredAndUnknownVisitsAreNotExtra() throws {
        let c = try FeatFixture.mixed()
        let retiredNonFeatured = try TestFixtures.catalog(places: [
            FeatFixture.place("wd:1", "A", ["US"], "national"),
            FeatFixture.place("wd:2", "B", ["US"], "national", feat: false, retired: true),
        ])
        let s = summary(c, ["wd:3", "wd:nope", "tsp:unknown"], .home)
        #expect(s.visited == 0)
        #expect(s.extraVisited == 0)
        let s2 = summary(retiredNonFeatured, ["wd:2"], .home)
        #expect(s2.extraVisited == 0)
        #expect(s2.total == 1)
    }

    @Test func nonFeaturedVisitsRespectScope() throws {
        let c = try FeatFixture.mixed()
        // Mont Blanc (non-featured, CH/FR) and Ice Reserve (non-featured, AQ) are out of US home scope.
        let home = summary(c, ["wd:8", "wd:10"], .home)
        #expect(home.extraVisited == 0)
        #expect(home.visited == 0)
        let global = summary(c, ["wd:8", "wd:10"], .global)
        #expect(global.extraVisited == 0)
        #expect(global.visited == 2)
        #expect(global.total == 6, "the 4 featured places of Global plus the two visited ones")
    }

    @Test func aVisitedNonFeaturedPlaceJoinsTheNumeratorAndTheDenominatorOfTheRatio() throws {
        let c = try FeatFixture.mixed()
        // Home US: 3 featured places (wd:1, wd:5, wd:7). Two of them visited: ratio 2/3.
        let plain = summary(c, ["wd:1", "wd:5"], .home)
        #expect(plain.total == 3)
        #expect(abs(Double(plain.visited) / Double(plain.total) - 2.0 / 3.0) < 1e-12)
        // Visits to non-featured places (wd:2, wd:4, wd:6) join both sides: 5 of 3 + 3, never above 100%.
        let withExtra = summary(c, ["wd:1", "wd:5", "wd:2", "wd:4", "wd:6"], .home)
        #expect(withExtra.extraVisited == 0)
        #expect(withExtra.visited == 5 && withExtra.total == 6)
        #expect(abs(Double(withExtra.visited) / Double(withExtra.total) - 5.0 / 6.0) < 1e-12)
        #expect(withExtra.visited <= withExtra.total)
    }

    @Test func aVisitedMultiCountryNonFeaturedPlaceCountsForEachOfItsCountriesOnce() throws {
        let c = try FeatFixture.mixed()
        // Mont Blanc (wd:8, non-featured, CH/FR) counts for either of its countries, once, on both sides.
        let fr = summary(c, ["wd:8"], .home, "FR")
        #expect(fr.visited == 1 && fr.total == 1 && fr.extraVisited == 0)
        let ch = summary(c, ["wd:8", "wd:8"], .home, "CH")
        #expect(ch.visited == 1 && ch.total == 2 && ch.extraVisited == 0, "Zurich (featured) and the visited Mont Blanc")
        let us = summary(c, ["wd:8"], .home, "US")
        #expect(us.visited == 0 && us.total == 3 && us.extraVisited == 0)
    }

    @Test func allFeaturedCatalogHasZeroExtraAndOldMeaning() throws {
        let c = try TestFixtures.standard()
        let s = Progress.summary(catalog: c, visits: ["wd:1", "wd:5", "wd:6"].map(FeatFixture.visit),
                                 scope: .home, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 1)
        #expect(s.total == 4)
        #expect(s.extraVisited == 0)
    }

    @Test func kindWithoutFeaturedPlacesIsListedOnlyOnceAPlaceOfItIsVisited() throws {
        let c = try FeatFixture.mixed()
        #expect(!summary(c, [], .home).kinds.contains { $0.kind == .protected })
        let s = summary(c, ["wd:6"], .home)
        #expect(s.kinds.first { $0.kind == .protected } == KindProgress(kind: .protected, visited: 1, total: 1))
        #expect(s.extraVisited == 0)
    }

    @Test func kindTotalsSumToOverallTotals() throws {
        let c = try FeatFixture.mixed()
        let s = summary(c, ["wd:1", "wd:5", "wd:2"], .global)
        #expect(s.kinds.reduce(0) { $0 + $1.total } == s.total)
        #expect(s.kinds.reduce(0) { $0 + $1.visited } == s.visited)
    }
}
