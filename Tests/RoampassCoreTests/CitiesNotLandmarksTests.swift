import Testing
import Foundation
@testable import RoampassCore

// Owner decision: "cities do not belong in Landmarks". A place of kind landmark and subtype exactly "city" or "capital" has
// NO base group: it is never listed under Landmarks (or any base group), featured or not, and is shown only through an enabled
// interest (capitals, cities, regionalCities as tagged). Rule pinned: "a city / capital is shown only through an enabled
// interest", for isShown(enabled:) and isShown(enabled:hiddenBase:) alike.
// Everything else (search, awards, visited counters) treats them like any place, except that a visit no longer covers the
// base group .landmarks (Curiosity, firsts).
// Assumed API: no new names. `Place.group` stays the display fallback (.landmarks for such a place; pinned only through
// `group(enabled:)` below); membership goes through `groups(enabled:hiddenBase:)`, `isShown` and the group / kind lists.
struct CitiesNotLandmarksTests {
    typealias I = InterestFixture
    typealias A = AwardFixture

    /// US: lm (plain landmark), city1 (featured, tagged cities), city2 (featured, untagged), cap1 (featured, tagged capitals),
    /// rcity (featured city tagged regionalCities), cnf (non-featured city tagged cities),
    /// Capital-like decoys: "City" / "Capital" (case differs), a national place and a regional place with those subtypes.
    private func catalog() throws -> Catalog {
        try I.catalog([
            I.place("lm", ["US"], "landmark", "tower"),
            I.place("city1", ["US"], "landmark", "city", feat: true, interests: ["cities"]),
            I.place("city2", ["US"], "landmark", "city", feat: true),
            I.place("cap1", ["FR"], "landmark", "capital", feat: true, interests: ["capitals"]),
            I.place("rcity", ["US"], "landmark", "city", feat: true, interests: ["regionalCities"]),
            I.place("cnf", ["US"], "landmark", "city", feat: false, interests: ["cities"]),
            I.place("Upper", ["US"], "landmark", "City", feat: true),
            I.place("UpperCap", ["US"], "landmark", "Capital", feat: true),
            I.place("natcity", ["US"], "national", "city", feat: true),
            I.place("regcap", ["US"], "regional", "capital", feat: true),
        ])
    }

    private let cityLike = ["city1", "city2", "cap1", "rcity", "cnf"]

    private func group(_ c: Catalog, _ g: Category, _ enabled: Set<Category> = [], hidden: Set<Category> = [],
                       featuredOnly: Bool = true, scope: Scope = .global, home: String = "US") -> [String] {
        I.ids(c.places(in: scope, homeCountry: home, group: g, query: "", featuredOnly: featuredOnly, enabled: Enabled.of(enabled, hidden: hidden)))
    }

    // MARK: Membership

    @Test func aCityOrCapitalNeverHasABaseGroupEvenWhenFeatured() throws {
        let c = try catalog()
        for id in cityLike {
            let p = try #require(c.place(id: id))
            for enabled in [Set<Category>(), [.cities], [.capitals], [.regionalCities], Set(CategorySets.stored)] {
                #expect(p.categories(in: Enabled.of(enabled, hidden: [])).allSatisfy { Category.kindDerived.contains($0) == false }, "\(id) \(enabled)")
            }
        }
        #expect(try #require(c.place(id: "city1")).categories(in: Enabled.of([.cities], hidden: [])) == [.cities])
        #expect(try #require(c.place(id: "cap1")).categories(in: Enabled.of([.capitals], hidden: [])) == [.capitals])
        #expect(try #require(c.place(id: "rcity")).categories(in: Enabled.of([.regionalCities], hidden: [])) == [.regionalCities])
        #expect(try #require(c.place(id: "city1")).categories(in: Enabled.of([], hidden: [])).isEmpty)
        #expect(try #require(c.place(id: "city2")).categories(in: Enabled.of(Set(CategorySets.stored), hidden: [])).isEmpty, "untagged: nowhere")
    }

    @Test func aCityOrCapitalIsShownOnlyThroughAnEnabledInterest() throws {
        let c = try catalog()
        for id in cityLike {
            let p = try #require(c.place(id: id))
            #expect(!p.isShown(in: Enabled.of([], hidden: [])), "\(id): featured but no base group")
            #expect(!p.isShown(in: Enabled.of([])), "\(id): same rule for isShown(enabled:)")
            for i in p.interests {
                #expect(p.isShown(in: Enabled.of([i], hidden: Set(Category.kindDerived))) && p.isShown(in: Enabled.of([i])), "\(id) \(i)")
            }
        }
        let city1 = try #require(c.place(id: "city1"))
        #expect(!city1.isShown(in: Enabled.of([.capitals, .regionalCities], hidden: [])), "another interest does not show it")
        #expect(!(try #require(c.place(id: "city2"))).isShown(in: Enabled.of(Set(CategorySets.stored), hidden: [])))
    }

    @Test func aCityHasNoPrimaryCategoryUntilAnInterestIsEnabledAndNeverFallsBackToLandmarks() throws {
        let c = try catalog()
        let city1 = try #require(c.place(id: "city1")), city2 = try #require(c.place(id: "city2"))
        #expect(city1.primaryCategory(enabled: Enabled.of([])) == nil, "no kind category and no enabled interest: no category")
        #expect(city2.primaryCategory(enabled: Enabled.of(Set(CategorySets.stored))) == nil, "untagged: nothing at all")
        #expect(city1.primaryCategory(enabled: Enabled.of([.cities])) == .cities)
        // Membership never includes it.
        #expect(!group(c, .landmarks).contains("city1") && !group(c, .landmarks, [.cities]).contains("city1"))
    }

    // MARK: Lists, counts, suggestions

    @Test func noGroupOrKindListShowsACityUnderLandmarks() throws {
        let c = try catalog()
        for featuredOnly in [true, false] {
            for enabled in [Set<Category>(), [.cities, .capitals, .regionalCities]] {
                let landmarks = group(c, .landmarks, enabled, featuredOnly: featuredOnly)
                #expect(Set(landmarks).isDisjoint(with: cityLike), "featuredOnly \(featuredOnly) \(enabled)")
                #expect(Set(landmarks).isSuperset(of: ["lm", "Upper", "UpperCap"]), "case-different subtypes stay landmarks")
            }
        }
        // Kind variant: the landmark kind list (featured) only has them through an enabled interest.
        let kindOff = I.ids(c.places(in: .global, homeCountry: "US", kind: .landmark, query: "", featuredOnly: true, enabled: Enabled.of()))
        #expect(Set(kindOff).isDisjoint(with: cityLike))
        let kindOn = I.ids(c.places(in: .global, homeCountry: "US", kind: .landmark, query: "", featuredOnly: true, enabled: Enabled.of([.cities])))
        #expect(Set(kindOn).contains("city1") && !kindOn.contains("cnf") && !kindOn.contains("city2") && !kindOn.contains("cap1"), "featured-only: cnf is not featured")
        #expect(c.featuredCount(in: .global, homeCountry: "US", kind: .landmark, enabled: Enabled.of()) == 3, "lm, Upper, UpperCap")
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()) == 3)
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .cities, enabled: Enabled.of([.cities])) == 2, "city1, cnf")
        #expect(group(c, .cities, [.cities]).sorted() == ["city1"], "featured-only")
        #expect(group(c, .cities, [.cities], featuredOnly: false).sorted() == ["city1", "cnf"])
        #expect(group(c, .capitals, [.capitals], scope: .home, home: "FR") == ["cap1"])
    }

    @Test func citiesOfOtherKindsBehaveAsTheirKindSays() throws {
        let c = try catalog()
        #expect(try #require(c.place(id: "natcity")).categories(in: Enabled.of([], hidden: [])) == [.nationalParks])
        #expect(try #require(c.place(id: "regcap")).categories(in: Enabled.of([], hidden: [])) == [.stateAndRegionalParks])
        #expect(try #require(c.place(id: "Upper")).categories(in: Enabled.of([], hidden: [])) == [.landmarks], "City != city")
        #expect(try #require(c.place(id: "UpperCap")).categories(in: Enabled.of([], hidden: [])) == [.landmarks], "Capital != capital")
        #expect(group(c, .nationalParks).contains("natcity"))
    }

    @Test func suggestionsNeverIncludeACityWithoutItsInterest() throws {
        let c = try catalog()
        let off = I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 50, excluding: [], enabled: Enabled.of()))
        #expect(Set(off).isDisjoint(with: cityLike) && off.contains("lm"))
        let on = I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 50, excluding: [], enabled: Enabled.of([.cities])))
        #expect(on.contains("city1") && !on.contains("city2") && !on.contains("cap1"))
    }

    @Test func searchStillFindsEveryCityAndCapital() throws {
        let c = try catalog()
        for id in cityLike {
            #expect(I.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: id, enabled: Enabled.of())) == [id], "\(id)")
            #expect(I.ids(c.places(in: .global, homeCountry: "US", kind: .landmark, query: id, enabled: Enabled.of())) == [id], "\(id)")
        }
    }

    // MARK: Progress

    @Test func progressNeverCountsACityUnderLandmarks() throws {
        let c = try catalog()
        let s = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        let landmarks = try #require(s.groups.first { $0.group == .landmarks })
        #expect(landmarks.total == 3, "lm, Upper, UpperCap")
        // Cities ring: city1 (cnf is tagged but not featured and unvisited); capitals ring: cap1; the untagged city2 is in no ring and not in the total.
        #expect(s.groups.first { $0.group == .cities }?.total == 1)
        #expect(s.groups.first { $0.group == .capitals }?.total == 1)
        let withVisit = Progress.summary(catalog: c, visits: [A.visit("city1", day: 1), A.visit("city2", day: 2)], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(withVisit.groups.first { $0.group == .landmarks }?.visited == 0)
        #expect(withVisit.groups.first { $0.group == .cities }?.visited == 1)
        #expect(withVisit.visited == 1 && withVisit.extraVisited == 1, "the untagged city is outside every list: an extra visit")
        #expect(s.total == Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of([.cities])).total)
        let nonFeaturedVisit = Progress.summary(catalog: c, visits: [A.visit("cnf", day: 1)], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(nonFeaturedVisit.groups.first { $0.group == .cities } == GroupProgress(group: .cities, visited: 1, total: 2))
        #expect(nonFeaturedVisit.groups.first { $0.group == .landmarks }?.visited == 0 && nonFeaturedVisit.extraVisited == 0)
    }

    // MARK: Awards and visited counters

    /// The same catalog with the city subtypes replaced, to compare against "an ordinary place".
    private func twin() throws -> Catalog {
        try I.catalog([
            I.place("lm", ["US"], "landmark", "tower"),
            I.place("city1", ["US"], "landmark", "x", feat: true, interests: ["cities"]),
            I.place("city2", ["US"], "landmark", "x", feat: true),
            I.place("cap1", ["FR"], "landmark", "x", feat: true, interests: ["capitals"]),
        ])
    }

    private func smallCatalog() throws -> Catalog {
        try I.catalog([
            I.place("lm", ["US"], "landmark", "tower"),
            I.place("city1", ["US"], "landmark", "city", feat: true, interests: ["cities"]),
            I.place("city2", ["US"], "landmark", "city", feat: true),
            I.place("cap1", ["FR"], "landmark", "capital", feat: true, interests: ["capitals"]),
        ])
    }

    @Test func visitsToCitiesCountForPlacesCountriesContinentsAndCheckInsLikeAnyPlace() throws {
        let c = try smallCatalog(), t = try twin()
        var v = [A.visit("city1", day: 1), A.visit("cap1", day: 2), A.visit("city2", day: 3), A.visit("lm", day: 4)]
        v[0].checkedInAt = A.date(7)
        func series(_ cat: Catalog) -> [String] {
            Awards.compute(visits: v, catalog: cat, homeCountry: "US")
                .filter { [.places, .checkIns, .countries, .continents].contains($0.series) }.flatMap { $0.earned + ($0.next.map { [$0] } ?? []) }
                .map { "\($0.id)|\($0.earnedAt.map { String($0.timeIntervalSince1970) } ?? "-")|\($0.progress.current)/\($0.progress.target)" }
        }
        #expect(series(c) == series(t))
        #expect(Set(ActivityJournal.build(visits: v, catalog: c, homeCountry: "US").map(\.id)).isSuperset(of: ["visited:city1", "visited:city2", "visited:cap1", "checkin:city1"]))
        #expect(PassportPages.build(visits: v, catalog: c, homeCountry: "US").visitedCount == 4)
    }

    @Test func aCityVisitCoversOnlyItsInterestGroupsForCuriosityAndFirsts() throws {
        let c = try smallCatalog(), t = try twin()
        let one = [A.visit("city1", day: 1)]
        let cur = try A.series(Awards.compute(visits: one, catalog: c, homeCountry: "US"), .curiosity)
        #expect(cur.next?.progress == Award.Progress(current: 1, target: Category.awarded.count), "cities only; not landmarks")
        let ordinary = try A.series(Awards.compute(visits: one, catalog: t, homeCountry: "US"), .curiosity)
        #expect(ordinary.next?.progress.current == 2, "an ordinary place covers landmarks + cities")
        #expect(try A.series(Awards.compute(visits: one, catalog: c, homeCountry: "US"), .firsts).earned.isEmpty,
                "no firsts.landmarks for a city")
        // An untagged city covers nothing for Curiosity.
        let none = try A.series(Awards.compute(visits: [A.visit("city2", day: 1)], catalog: c, homeCountry: "US"), .curiosity)
        #expect(none.next?.progress.current == 0)
        // Category groups count whatever is enabled (as today); a plain landmark still covers landmarks.
        let lm = try A.series(Awards.compute(visits: [A.visit("lm", day: 1)], catalog: c, homeCountry: "US"), .curiosity)
        #expect(lm.next?.progress.current == 1)
    }
}
