import Testing
import Foundation
@testable import RoampassCore

/// Generic behaviour of EVERY interest, parametrised over `Interest.allCases` so future interests need no edits,
/// plus the pinned order and raw values of the six interests added after `cities`.
extension Array where Element == AwardSeriesResult {
    /// The medal series of one interest.
    func interest(_ i: Interest) -> AwardSeriesResult? { first { $0.series == .interest && $0.interest == i } }
}

struct InterestAllTests {
    typealias I = InterestFixture
    typealias A = AwardFixture

    static let newSix: [Interest] = [.beaches, .skiResorts, .sacredPlaces, .airports, .entertainmentParks, .zoosAndGardens]

    // MARK: Pinned codes and order

    @Test func theSixNewInterestsAreAppendedInOrderAfterCities() {
        #expect(Self.newSix.map(\.rawValue) == ["beaches", "skiResorts", "sacredPlaces", "airports", "entertainmentParks", "zoosAndGardens"])
        #expect(Array(Interest.allCases.prefix(7)) == [.lighthouses, .castles, .mountains, .diveSites, .caves, .capitals, .cities])
        // `museums`, `lakes` and `unesco` follow the six and `regionalCities` (the browsing-only "Cities" layer) comes last.
        #expect(Array(Interest.allCases.dropLast(6).suffix(6)) == Self.newSix)
        #expect(Array(Interest.allCases.suffix(6)) == [.museums, .lakes, .waterfalls, .unesco, .filmLocations, .regionalCities])
        #expect(Interest.allCases.count == 19 && Interest.awardInterests.count == 18)
        #expect(PlaceGroup.allCases.count == 24 && PlaceGroup.curiosityGroups.count == 23)
        #expect(Array(PlaceGroup.allCases.dropLast(6).suffix(6)) == Self.newSix.map { PlaceGroup(rawValue: $0.rawValue)! })
        #expect(Array(PlaceGroup.allCases.suffix(6)) == [.museums, .lakes, .waterfalls, .unesco, .filmLocations, .regionalCities])
        #expect(PlaceGroup.groups(enabling: Set(Interest.allCases)) == PlaceGroup.allCases)
    }

    @Test(arguments: Interest.allCases)
    func everyInterestHasAGroupWithTheSameRawValue(_ i: Interest) throws {
        let g = try #require(PlaceGroup(rawValue: i.rawValue), "no PlaceGroup for \(i)")
        #expect(g.interest == i)
        #expect(!PlaceGroup.baseGroups.contains(g))
        #expect(PlaceGroup.groups(enabling: [i]) == PlaceGroup.baseGroups + [g])
    }

    @Test func groupsEnablingFollowsInterestOrderForAnySubset() {
        #expect(PlaceGroup.groups(enabling: [.zoosAndGardens, .beaches, .cities])
                == PlaceGroup.baseGroups + [.cities, .beaches, .zoosAndGardens])
        #expect(PlaceGroup.groups(enabling: [.airports], hiddenBase: Set(PlaceGroup.baseGroups)) == [.airports])
    }

    // MARK: Decoding

    private func decode(_ interestsJSON: String?, legacy: String? = nil) throws -> Place {
        var extra = ""
        if let interestsJSON { extra += ",\"interests\":\(interestsJSON)" }
        if let legacy { extra += ",\"interest\":\(legacy)" }
        return try I.single("{\"id\":\"a\",\"name\":\"A\",\"countryCodes\":[\"US\"],\"kind\":\"landmark\",\"subtype\":\"x\","
            + "\"biome\":\"forest\",\"latitude\":1,\"longitude\":1\(extra)}")
    }

    @Test(arguments: Interest.allCases)
    func everyInterestDecodesFromTheArrayAndTheLegacyKey(_ i: Interest) throws {
        #expect(try decode("[\"\(i.rawValue)\"]").interests == [i])
        #expect(try decode(nil, legacy: "\"\(i.rawValue)\"").interests == [i])
        let back = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(try decode("[\"\(i.rawValue)\"]")))
        #expect(back.interests == [i])
    }

    @Test func newInterestsKeepCanonicalOrderAndUnknownValuesAreStillDropped() throws {
        #expect(try decode("[\"zoosAndGardens\",\"beaches\",\"bogus\",\"cities\",\"beaches\"]").interests
                == [.cities, .beaches, .zoosAndGardens])
        #expect(try decode("[\"Beaches\",\"ski_resorts\"]").interests.isEmpty)
        #expect(try decode(nil, legacy: "\"bogus\"").interests.isEmpty)
    }

    // MARK: Membership, queries, progress (synthetic catalog, one tagged place per interest)

    private func tagged(_ i: Interest, featured: Bool = false, subtype: String = "x") -> String {
        I.place("p_\(i.rawValue)", ["US"], "landmark", subtype, feat: featured, interests: [i.rawValue])
    }

    /// One FEATURED place per interest with no base group (subtype "city": it belongs to its interest only), plus a featured and a
    /// non-featured national park. Unvisited non-featured places no longer count anywhere, so the ring tests use featured places.
    private func interestOnlyCatalog() throws -> Catalog {
        try I.catalog(Interest.allCases.map { tagged($0, featured: true, subtype: "city") } + [I.place("base"), I.place("hidden", feat: false)])
    }

    private func catalog(featured: Bool = false) throws -> Catalog {
        try I.catalog(Interest.allCases.map { tagged($0, featured: featured) } + [I.place("base"), I.place("hidden", feat: false)])
    }

    private func ids(_ c: Catalog, _ g: PlaceGroup, _ enabled: Set<Interest>, hidden: Set<PlaceGroup> = [],
                     featuredOnly: Bool = true) -> [String] {
        I.ids(c.places(in: .global, homeCountry: "US", group: g, query: "", featuredOnly: featuredOnly, interests: enabled, hiddenBase: hidden))
    }

    @Test(arguments: Interest.allCases)
    func aTaggedPlaceIsHiddenUntilItsInterestIsEnabled(_ i: Interest) throws {
        let c = try catalog()
        let p = try #require(c.place(id: "p_\(i.rawValue)"))
        let g = try #require(PlaceGroup(rawValue: i.rawValue))
        #expect(!p.isShown(enabled: [], hiddenBase: []))
        #expect(p.groups(enabled: [], hiddenBase: []).isEmpty)
        #expect(p.isShown(enabled: [i], hiddenBase: Set(PlaceGroup.baseGroups)))
        #expect(p.groups(enabled: [i], hiddenBase: []) == [g])
        #expect(p.group(enabled: [i]) == g)
        #expect(ids(c, g, [i]) == ["p_\(i.rawValue)"])
        #expect(ids(c, g, []).isEmpty)
        #expect(ids(c, g, [], featuredOnly: false).isEmpty)
        // Another interest does not show it.
        let other = Interest.allCases.first { $0 != i }!
        #expect(!p.isShown(enabled: [other], hiddenBase: []))
    }

    @Test(arguments: Interest.allCases)
    func aFeaturedTaggedPlaceIsInItsBaseGroupAndTheInterestGroup(_ i: Interest) throws {
        let c = try catalog(featured: true)
        let p = try #require(c.place(id: "p_\(i.rawValue)"))
        let g = try #require(PlaceGroup(rawValue: i.rawValue))
        #expect(p.groups(enabled: [], hiddenBase: []) == [.landmarks])
        #expect(p.groups(enabled: [i], hiddenBase: []) == [.landmarks, g])
        #expect(p.groups(enabled: [i], hiddenBase: [.landmarks]) == [g])
        #expect(ids(c, .landmarks, [i]).contains("p_\(i.rawValue)"))
        #expect(ids(c, g, [i]) == ["p_\(i.rawValue)"])
        #expect(c.featuredCount(in: .global, homeCountry: "US", group: g, interests: [i]) == 1)
        #expect(c.featuredCount(in: .global, homeCountry: "US", group: g, interests: []) == 0)
    }

    @Test func ringsAlwaysCoverEveryGroupWhateverIsEnabled() throws {
        let c = try interestOnlyCatalog()
        // The award interests; the browsing-only regionalCities ring follows its own toggle (see RegionalCitiesTests).
        let all = Set(Interest.awardInterests)
        let ref = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", interests: all)
        #expect(ref.total == Interest.awardInterests.count + 1)
        #expect(ref.groups.map(\.group) == [.nationalParks] + PlaceGroup.curiosityGroups.filter { $0.interest != nil })
        #expect(ref.groups.reduce(0) { $0 + $1.total } == ref.total)
        for enabled in [Set<Interest>(), [.beaches], [.cities, .zoosAndGardens]] {
            for hidden in [Set<PlaceGroup>(), Set(PlaceGroup.baseGroups)] {
                #expect(Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", interests: enabled,
                                         hiddenBase: hidden) == ref, "\(enabled) \(hidden)")
            }
        }
    }

    @Test(arguments: Interest.awardInterests)
    func aVisitToAPlaceOfADisabledInterestCountsInItsRing(_ i: Interest) throws {
        let c = try catalog()      // the tagged places are NOT featured: the visit alone brings the place into progress
        let g = try #require(PlaceGroup(rawValue: i.rawValue))
        let visits = [A.visit("p_\(i.rawValue)", day: 1)]
        for enabled in [Set<Interest>(), [i], Set(Interest.awardInterests)] {
            let s = Progress.summary(catalog: c, visits: visits, scope: .global, homeCountry: "US", interests: enabled,
                                     hiddenBase: Set(PlaceGroup.baseGroups))
            let ring = try #require(s.groups.first { $0.group == g }, "\(enabled)")
            #expect(ring.visited == 1 && ring.total == 1)
            #expect(s.visited == 1 && s.extraVisited == 0)
            #expect(s.total == 2, "the featured national park plus the visited non-featured place; the other 17 tagged places are not featured")
            #expect(s.groups.first { $0.group == .landmarks } == GroupProgress(group: .landmarks, visited: 1, total: 1), "it is also a landmark")
        }
    }

    // MARK: Awards and journal

    private func many(_ i: Interest, _ n: Int) throws -> Catalog {
        // All featured: the medal ladder counts featured places (non-featured ones join the total only when visited, see FeaturedCategoriesProgressTests).
        try I.catalog((1...n).map { I.place(String(format: "\(i.rawValue)%03d", $0), ["US"], "landmark", "x", feat: true,
                                              interests: [i.rawValue]) })
    }

    @Test(arguments: Interest.awardInterests)
    func everyInterestHasItsOwnMedalSeriesWithTheSameThresholds(_ i: Interest) throws {
        let c = try many(i, 60)       // 60 tagged places: thresholds up to 50 exist below the completion medal
        let visits = (1...30).map { A.visit(String(format: "\(i.rawValue)%03d", $0), day: Double($0)) }
        // Whatever is enabled in Settings, the badge series is there.
        for enabled in [Set<Interest>(), [i], Set(Interest.allCases)] {
            let r = Awards.compute(visits: visits, catalog: c, homeCountry: "US", interests: enabled, hiddenBase: Set(PlaceGroup.baseGroups))
            let s = try #require(r.interest(i), "\(enabled)")
            #expect(s.earned.map(\.id) == [1, 5, 10, 25].map { "interest.\(i.rawValue).\($0)" })
            #expect(s.earned.map(\.earnedAt) == [1, 5, 10, 25].map { A.date(Double($0)) })
            #expect(s.next?.id == "interest.\(i.rawValue).50")
            #expect(s.next?.progress.current == 30 && s.next?.progress.target == 50)
            let events = ActivityJournal.build(visits: visits, catalog: c, homeCountry: "US", interests: enabled)
            #expect(events.contains { if case .award(let id) = $0.kind { return id == "interest.\(i.rawValue).5" } else { return false } })
        }
    }

    @Test func emptyVisitsPointAtTheFirstMedalOfEveryInterestInOrder() throws {
        // One tagged place per interest: the only medal of each interest is its completion medal.
        let c = try I.catalog([I.place("n1")] + Interest.allCases.map { I.place("p_\($0.rawValue)", ["US"], "landmark", "x", interests: [$0.rawValue]) })
        for enabled in [Set<Interest>(), Set(Self.newSix)] {
            let series = Awards.compute(visits: [], catalog: c, homeCountry: "US", interests: enabled).filter { $0.series == .interest }
            #expect(series.map(\.interest) == Interest.awardInterests.map { Optional($0) })
            #expect(series.map { $0.next?.id } == Interest.awardInterests.map { "interest.\($0.rawValue).all" })
            #expect(series.allSatisfy { $0.earned.isEmpty && $0.next?.progress.target == 1 && $0.next?.isCompletion == true })
        }
    }

}
