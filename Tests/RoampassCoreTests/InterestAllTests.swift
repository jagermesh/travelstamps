import Testing
import Foundation
@testable import RoampassCore

/// Generic behaviour of EVERY interest, parametrised over `CategorySets.stored` so future interests need no edits,
/// plus the pinned order and raw values of the six interests added after `cities`.
extension Array where Element == AwardSeriesResult {
    /// The medal series of one interest.
    func interest(_ i: Category) -> AwardSeriesResult? { first { $0.series == .interest && $0.interest == i } }
}

struct InterestAllTests {
    typealias I = InterestFixture
    typealias A = AwardFixture

    static let newSix: [Category] = [.beaches, .skiResorts, .sacredPlaces, .airports, .entertainmentParks, .zoosAndGardens]

    // MARK: Pinned codes and order

    @Test func theSixNewInterestsAreAppendedInOrderAfterCities() {
        #expect(Self.newSix.map(\.rawValue) == ["beaches", "skiResorts", "sacredPlaces", "airports", "entertainmentParks", "zoosAndGardens"])
        #expect(Array(CategorySets.stored.prefix(7)) == [.lighthouses, .castles, .mountains, .diveSites, .caves, .capitals, .cities])
        // `museums`, `lakes` and `unesco` follow the six and `regionalCities` (the browsing-only "Cities" layer) comes last.
        #expect(Array(CategorySets.stored.dropLast(6).suffix(6)) == Self.newSix)
        #expect(Array(CategorySets.stored.suffix(6)) == [.museums, .lakes, .waterfalls, .unesco, .filmLocations, .regionalCities])
        #expect(CategorySets.stored.count == 19 && CategorySets.award18.count == 18)
        #expect(Category.allCases.count == 24 && Category.awarded.count == 23)
        #expect(Array(Category.allCases.dropLast(6).suffix(6)) == Self.newSix.map { Category(rawValue: $0.rawValue)! })
        #expect(Array(Category.allCases.suffix(6)) == [.museums, .lakes, .waterfalls, .unesco, .filmLocations, .regionalCities])
        #expect(Category.ordered(Enabled.of(Set(CategorySets.stored))) == Category.allCases)
    }

    @Test(arguments: CategorySets.stored)
    func everyInterestHasAGroupWithTheSameRawValue(_ i: Category) throws {
        let g = try #require(Category(rawValue: i.rawValue), "no Category for \(i)")
        #expect(!Category.kindDerived.contains(g))
        #expect(Category.ordered(Enabled.of([i])) == Category.kindDerived + [g])
    }

    @Test func groupsEnablingFollowsInterestOrderForAnySubset() {
        #expect(Category.ordered(Enabled.of([.zoosAndGardens, .beaches, .cities]))
                == Category.kindDerived + [.cities, .beaches, .zoosAndGardens])
        #expect(Category.ordered(Enabled.of([.airports], hidden: Set(Category.kindDerived))) == [.airports])
    }

    // MARK: Decoding

    private func decode(_ interestsJSON: String?, legacy: String? = nil) throws -> Place {
        var extra = ""
        if let interestsJSON { extra += ",\"interests\":\(interestsJSON)" }
        if let legacy { extra += ",\"interest\":\(legacy)" }
        return try I.single("{\"id\":\"a\",\"name\":\"A\",\"countryCodes\":[\"US\"],\"kind\":\"landmark\",\"subtype\":\"x\","
            + "\"biome\":\"forest\",\"latitude\":1,\"longitude\":1\(extra)}")
    }

    @Test(arguments: CategorySets.stored)
    func everyInterestDecodesFromTheArrayAndTheLegacyKey(_ i: Category) throws {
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

    private func tagged(_ i: Category, featured: Bool = false, subtype: String = "x") -> String {
        I.place("p_\(i.rawValue)", ["US"], "landmark", subtype, feat: featured, interests: [i.rawValue])
    }

    /// One FEATURED place per interest with no base group (subtype "city": it belongs to its interest only), plus a featured and a
    /// non-featured national park. Unvisited non-featured places no longer count anywhere, so the ring tests use featured places.
    private func interestOnlyCatalog() throws -> Catalog {
        try I.catalog(CategorySets.stored.map { tagged($0, featured: true, subtype: "city") } + [I.place("base"), I.place("hidden", feat: false)])
    }

    private func catalog(featured: Bool = false) throws -> Catalog {
        try I.catalog(CategorySets.stored.map { tagged($0, featured: featured) } + [I.place("base"), I.place("hidden", feat: false)])
    }

    private func ids(_ c: Catalog, _ g: Category, _ enabled: Set<Category>, hidden: Set<Category> = [],
                     featuredOnly: Bool = true) -> [String] {
        I.ids(c.places(in: .global, homeCountry: "US", group: g, query: "", featuredOnly: featuredOnly, enabled: Enabled.of(enabled, hidden: hidden)))
    }

    @Test(arguments: CategorySets.stored)
    func aTaggedPlaceIsHiddenUntilItsInterestIsEnabled(_ i: Category) throws {
        let c = try catalog()
        let p = try #require(c.place(id: "p_\(i.rawValue)"))
        let g = try #require(Category(rawValue: i.rawValue))
        // The place is in the landmarks category and in its own: hidden while neither is enabled (one rule, no featured flag).
        #expect(!p.isShown(in: []))
        #expect(p.categories(in: []).isEmpty)
        #expect(p.isShown(in: [i]))
        #expect(p.categories(in: [i]) == [g])
        #expect(p.categories(in: Set(Category.allCases)) == [.landmarks, g])
        #expect(p.primaryCategory(enabled: [i]) == g)
        #expect(ids(c, g, [i], featuredOnly: false) == ["p_\(i.rawValue)"], "D1: an unrated member is listed")
        #expect(ids(c, g, [i]).isEmpty, "featured-only surfaces drop the unrated member")
        #expect(ids(c, g, []).isEmpty)
        #expect(ids(c, g, [], featuredOnly: false).isEmpty)
        // Another category does not show it.
        let other = CategorySets.stored.first { $0 != i }!
        #expect(!p.isShown(in: [other]))
    }

    @Test(arguments: CategorySets.stored)
    func aFeaturedTaggedPlaceIsInItsBaseGroupAndTheInterestGroup(_ i: Category) throws {
        let c = try catalog(featured: true)
        let p = try #require(c.place(id: "p_\(i.rawValue)"))
        let g = try #require(Category(rawValue: i.rawValue))
        #expect(p.categories(in: Enabled.of([], hidden: [])) == [.landmarks])
        #expect(p.categories(in: Enabled.of([i], hidden: [])) == [.landmarks, g])
        #expect(p.categories(in: Enabled.of([i], hidden: [.landmarks])) == [g])
        #expect(ids(c, .landmarks, [i]).contains("p_\(i.rawValue)"))
        #expect(ids(c, g, [i]) == ["p_\(i.rawValue)"])
        #expect(c.chipCount(in: .global, homeCountry: "US", group: g, enabled: Enabled.of([i])) == 1)
        #expect(c.chipCount(in: .global, homeCountry: "US", group: g, enabled: Enabled.of([])) == 0)
    }

    @Test func ringsAlwaysCoverEveryGroupWhateverIsEnabled() throws {
        let c = try interestOnlyCatalog()
        // The award interests; the browsing-only regionalCities ring follows its own toggle (see RegionalCitiesTests).
        let all = Set(CategorySets.award18)
        let ref = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of(all))
        #expect(ref.total == CategorySets.award18.count + 1)
        #expect(ref.groups.map(\.group) == [.nationalParks] + Category.awarded.filter { !$0.isKindDerived })
        #expect(ref.groups.reduce(0) { $0 + $1.total } == ref.total)
        for enabled in [Set<Category>(), [.beaches], [.cities, .zoosAndGardens]] {
            for hidden in [Set<Category>(), Set(Category.kindDerived)] {
                #expect(Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of(enabled, hidden: hidden)) == ref, "\(enabled) \(hidden)")
            }
        }
    }

    @Test(arguments: CategorySets.award18)
    func aVisitToAPlaceOfADisabledInterestCountsInItsRing(_ i: Category) throws {
        let c = try catalog()      // the tagged places are NOT featured: the visit alone brings the place into progress
        let g = try #require(Category(rawValue: i.rawValue))
        let visits = [A.visit("p_\(i.rawValue)", day: 1)]
        for enabled in [Set<Category>(), [i], Set(CategorySets.award18)] {
            let s = Progress.summary(catalog: c, visits: visits, scope: .global, homeCountry: "US", enabled: Enabled.of(enabled, hidden: Set(Category.kindDerived)))
            let ring = try #require(s.groups.first { $0.group == g }, "\(enabled)")
            #expect(ring.visited == 1 && ring.total == 1)
            #expect(s.visited == 1 && s.extraVisited == 0)
            #expect(s.total == 2, "the featured national park plus the visited non-featured place; the other 17 tagged places are not featured")
            #expect(s.groups.first { $0.group == .landmarks } == GroupProgress(group: .landmarks, visited: 1, total: 1), "it is also a landmark")
        }
    }

    // MARK: Awards and journal

    private func many(_ i: Category, _ n: Int) throws -> Catalog {
        // All featured: the medal ladder counts featured places (non-featured ones join the total only when visited, see FeaturedCategoriesProgressTests).
        try I.catalog((1...n).map { I.place(String(format: "\(i.rawValue)%03d", $0), ["US"], "landmark", "x", feat: true,
                                              interests: [i.rawValue]) })
    }

    @Test(arguments: CategorySets.award18)
    func everyInterestHasItsOwnMedalSeriesWithTheSameThresholds(_ i: Category) throws {
        let c = try many(i, 60)       // 60 tagged places: thresholds up to 50 exist below the completion medal
        let visits = (1...30).map { A.visit(String(format: "\(i.rawValue)%03d", $0), day: Double($0)) }
        // Whatever is enabled in Settings, the badge series is there.
        for enabled in [Set<Category>(), [i], Set(CategorySets.stored)] {
            let r = Awards.compute(visits: visits, catalog: c, homeCountry: "US")
            let s = try #require(r.interest(i), "\(enabled)")
            #expect(s.earned.map(\.id) == [1, 5, 10, 25].map { "interest.\(i.rawValue).\($0)" })
            #expect(s.earned.map(\.earnedAt) == [1, 5, 10, 25].map { A.date(Double($0)) })
            #expect(s.next?.id == "interest.\(i.rawValue).50")
            #expect(s.next?.progress.current == 30 && s.next?.progress.target == 50)
            let events = ActivityJournal.build(visits: visits, catalog: c, homeCountry: "US")
            #expect(events.contains { if case .award(let id) = $0.kind { return id == "interest.\(i.rawValue).5" } else { return false } })
        }
    }

    @Test func emptyVisitsPointAtTheFirstMedalOfEveryInterestInOrder() throws {
        // One tagged place per interest: the only medal of each interest is its completion medal.
        let c = try I.catalog([I.place("n1")] + CategorySets.stored.map { I.place("p_\($0.rawValue)", ["US"], "landmark", "x", interests: [$0.rawValue]) })
        for enabled in [Set<Category>(), Set(Self.newSix)] {
            let series = Awards.compute(visits: [], catalog: c, homeCountry: "US").filter { $0.series == .interest }
            #expect(series.map(\.interest) == CategorySets.award18.map { Optional($0) })
            #expect(series.map { $0.next?.id } == CategorySets.award18.map { "interest.\($0.rawValue).all" })
            #expect(series.allSatisfy { $0.earned.isEmpty && $0.next?.progress.target == 1 && $0.next?.isCompletion == true })
        }
    }

}
