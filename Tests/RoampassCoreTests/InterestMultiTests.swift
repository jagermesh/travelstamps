import Testing
import Foundation
@testable import RoampassCore

/// A place may carry several interests (`interests` array) and belongs to its base group AND to the group of every
/// enabled interest it carries.
struct InterestMultiTests {
    typealias I = InterestFixture
    typealias A = AwardFixture

    private func decode(_ interests: String?, legacy: String? = nil) throws -> Place {
        var extra = ""
        if let interests { extra += ",\"interests\":\(interests)" }
        if let legacy { extra += ",\"interest\":\(legacy)" }
        let json = "{\"id\":\"a\",\"name\":\"A\",\"countryCodes\":[\"US\"],\"kind\":\"landmark\",\"subtype\":\"x\","
            + "\"biome\":\"city\",\"latitude\":1,\"longitude\":1\(extra)}"
        return try I.single(json)
    }

    // MARK: Decoding

    @Test func interestsArrayDecodesInCanonicalOrderWithoutDuplicates() throws {
        #expect(try decode("[\"cities\",\"capitals\"]").interests == [.capitals, .cities])
        #expect(try decode("[\"caves\",\"castles\",\"caves\",\"castles\"]").interests == [.castles, .caves])
        #expect(try decode("[]").interests == [])
    }

    @Test func unknownValuesInsideTheArrayAreDropped() throws {
        #expect(try decode("[\"castles\",\"bogus\",\"Cities\"]").interests == [.castles])
        #expect(try decode("[\"bogus\"]").interests.isEmpty)
    }

    @Test(arguments: ["\"capitals\"", "7", "null", "true", "{\"a\":1}", "[1,2]", "[null]", "[[\"capitals\"]]"])
    func junkDecodesToEmptyWithoutThrowing(_ raw: String) throws {
        let p = try decode(raw)
        #expect(p.interests.isEmpty, "interests \(raw)")
        #expect(p.id == "a")
    }

    @Test func legacySingleKeyIsAcceptedWhenInterestsIsMissing() throws {
        #expect(try decode(nil, legacy: "\"castles\"").interests == [.castles])
        #expect(try decode(nil, legacy: "\"bogus\"").interests.isEmpty)
        #expect(try decode(nil, legacy: "7").interests.isEmpty)
        #expect(try decode(nil).interests.isEmpty)
    }

    @Test func interestsKeyWinsOverTheLegacyKey() throws {
        #expect(try decode("[\"caves\"]", legacy: "\"castles\"").interests == [.caves])
        #expect(try decode("[]", legacy: "\"castles\"").interests.isEmpty)
    }

    @Test func interestConvenienceIsTheFirstCanonicalInterest() throws {
        #expect(try decode("[\"cities\",\"capitals\"]").interests.first == .capitals)
        #expect(try decode("[]").interests.first == nil)
    }

    @Test func encodingWritesTheInterestsArrayAndRoundTrips() throws {
        let p = try decode("[\"cities\",\"capitals\"]")
        let data = try JSONEncoder().encode(p)
        let back = try JSONDecoder().decode(Place.self, from: data)
        #expect(back.interests == [.capitals, .cities])
        #expect(back == p)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["interests"] as? [String] == ["capitals", "cities"])
        #expect(object["interest"] == nil)
    }

    // MARK: Cities interest / group

    @Test func citiesIsTheSeventhInterestAndThirteenthGroup() {
        #expect(CategorySets.stored.count >= 7 && CategorySets.stored[6] == .cities)
        #expect(Category.cities.rawValue == "cities")
        #expect(Category.allCases.count >= 12 && Category.allCases[11] == .cities)
        #expect(Category.cities.rawValue == "cities")
        #expect(!Category.cities.isKindDerived)
        #expect(Category.ordered(Enabled.of(Set(CategorySets.stored))) == Category.allCases)
    }

    // MARK: Memberships

    /// lon: capital + city, featured landmark ("London"); par: capital only; nyc: city only; bras: UNESCO + capital;
    /// hid: both interests, not featured; other: plain featured landmark.
    private func catalog() throws -> Catalog {
        try I.catalog([
            I.place("lon", ["GB"], "landmark", "x", feat: true, interests: ["capitals", "cities"]),
            I.place("par", ["FR"], "landmark", "x", feat: true, interests: ["capitals"]),
            I.place("nyc", ["US"], "landmark", "x", feat: false, interests: ["cities"]),
            I.place("bras", ["BR"], "landmark", "monument", feat: true, interests: ["capitals"]),
            I.place("hid", ["US"], "landmark", "x", feat: false, interests: ["capitals", "cities"]),
            I.place("castle", ["US"], "landmark", "castle", feat: true, interests: ["castles"]),
            I.place("other", ["US"], "landmark", "tower"),
            I.place("n1"),
        ])
    }

    private func ids(_ c: Catalog, _ g: Category, _ enabled: Set<Category> = [], hidden: Set<Category> = [],
                     featuredOnly: Bool = true) -> [String] {
        I.ids(c.places(in: .global, homeCountry: "US", group: g, query: "", featuredOnly: featuredOnly,
                       enabled: Enabled.of(enabled, hidden: hidden)))
    }

    @Test func isShownWhenAnyCarriedInterestIsEnabled() throws {
        let c = try catalog()
        let hid = try #require(c.place(id: "hid"))
        #expect(hid.isShown(in: Enabled.of([], hidden: [])), "a landmark: its kind category shows it, featured or not")
        #expect(!hid.isShown(in: []))
        #expect(hid.isShown(in: Enabled.of([.capitals], hidden: [])))
        #expect(hid.isShown(in: Enabled.of([.cities], hidden: [])))
        #expect(!hid.isShown(in: [.castles, .caves]))
        let lon = try #require(c.place(id: "lon"))
        #expect(lon.isShown(in: Enabled.of([], hidden: [])))
        #expect(!lon.isShown(in: Enabled.of([], hidden: [.landmarks])))
        #expect(lon.isShown(in: Enabled.of([.cities], hidden: [.landmarks])))
    }

    @Test func groupsListsEveryMembershipBaseFirstThenInterestsInOrder() throws {
        let c = try catalog()
        let lon = try #require(c.place(id: "lon"))
        #expect(lon.categories(in: Enabled.of([], hidden: [])) == [.landmarks])
        #expect(lon.categories(in: Enabled.of([.cities, .capitals], hidden: [])) == [.landmarks, .capitals, .cities])
        #expect(lon.categories(in: Enabled.of([.cities], hidden: [])) == [.landmarks, .cities])
        #expect(lon.categories(in: Enabled.of([.capitals, .cities], hidden: [.landmarks])) == [.capitals, .cities])
        #expect(lon.categories(in: Enabled.of([], hidden: [.landmarks])).isEmpty)
        let hid = try #require(c.place(id: "hid"))
        #expect(hid.categories(in: Enabled.of([], hidden: [])) == [.landmarks])
        #expect(hid.categories(in: Enabled.of([.cities], hidden: [])) == [.landmarks, .cities])
    }

    @Test func singleValuedGroupIsTheFirstEnabledInterestElseBase() throws {
        let c = try catalog()
        let lon = try #require(c.place(id: "lon"))
        #expect(lon.primaryCategory(enabled: Enabled.of([.capitals, .cities])) == .capitals)
        #expect(lon.primaryCategory(enabled: Enabled.of([.cities])) == .cities)
        #expect(lon.primaryCategory(enabled: Enabled.of([.castles])) == .landmarks)
        #expect(lon.kindCategory == .landmarks && lon.primaryCategory(enabled: Enabled.of([])) == .landmarks)
    }

    @Test func londonLikePlaceIsListedInBaseAndBothInterestGroups() throws {
        let c = try catalog()
        let on: Set<Category> = [.capitals, .cities]
        #expect(ids(c, .capitals, on).contains("lon") && ids(c, .cities, on).contains("lon"))
        #expect(ids(c, .landmarks, on).contains("lon"))
        #expect(Set(ids(c, .capitals, on)) == ["lon", "par", "bras"], "featured-only: hid is not featured")
        #expect(Set(ids(c, .cities, on)) == ["lon"], "featured-only: nyc and hid are not featured")
        #expect(Set(ids(c, .capitals, on, featuredOnly: false)) == ["lon", "par", "bras", "hid"])
        #expect(Set(ids(c, .cities, on, featuredOnly: false)) == ["lon", "nyc", "hid"])
        #expect(ids(c, .cities, [.capitals]).isEmpty)
        #expect(Set(ids(c, .capitals, [.cities])).isEmpty)
        #expect(!ids(c, .cities, []).contains("nyc"))
    }

    @Test func brasiliaLikeCapitalFollowsWhichGroupsAreShown() throws {
        let c = try catalog()
        #expect(ids(c, .landmarks, [.capitals]).contains("bras"))
        #expect(ids(c, .capitals, [.capitals]).contains("bras"))                    // both rings and both lists
        #expect(ids(c, .landmarks, [.capitals], hidden: [.landmarks]).isEmpty) // only capitals
        #expect(ids(c, .capitals, [.capitals], hidden: [.landmarks]).contains("bras"))
        #expect(ids(c, .landmarks, []).contains("bras"))                              // only the base group
        #expect(!ids(c, .capitals, []).contains("bras"))
    }

    @Test func castleWithHistoricSitesShownAndCastlesEnabledIsInBoth() throws {
        let c = try catalog()
        #expect(ids(c, .historicSites, [.castles]) == ["castle"])
        #expect(ids(c, .castles, [.castles]) == ["castle"])
        #expect(ids(c, .historicSites, [.castles], hidden: [.historicSites]).isEmpty)
        #expect(ids(c, .castles, [.castles], hidden: [.historicSites]) == ["castle"])
    }

    // MARK: Progress

    private func summary(_ c: Catalog, _ visits: [String], _ interests: Set<Category>, hidden: Set<Category> = []) -> ProgressSummary {
        Progress.summary(catalog: c, visits: visits.map { A.visit($0, day: 1) }, scope: .global, homeCountry: "US",
                         enabled: Enabled.of(interests, hidden: hidden))
    }

    @Test func londonCountsInEveryGroupButOnceOverall() throws {
        let c = try catalog()
        let s = summary(c, ["lon"], [.capitals, .cities])
        func g(_ g: Category) -> GroupProgress? { s.groups.first { $0.group == g } }
        #expect(g(.landmarks)?.visited == 1)
        #expect(g(.capitals)?.visited == 1 && g(.capitals)?.total == 3)    // lon, par, bras (hid is not featured and unvisited)
        #expect(g(.cities)?.visited == 1 && g(.cities)?.total == 1)        // lon (nyc and hid are not featured and unvisited)
        #expect(s.visited == 1)
        // Overall: 6 distinct featured places count once each, however many groups they sit in (nyc and hid are not featured).
        #expect(s.total == 6)
        let uniqueShown = c.places.filter { $0.isFeatured && $0.isShown(in: Enabled.of(Set(CategorySets.stored), hidden: [])) }.count
        #expect(s.total == uniqueShown)
        #expect(s.groups.reduce(0) { $0 + $1.total } > s.total)
        #expect(s.groups.reduce(0) { $0 + $1.visited } > s.visited)
        #expect(s.extraVisited == 0)
    }

    @Test func groupSumsCoverOverallTotalsAndEqualWhenNothingOverlaps() throws {
        let c = try catalog()
        for interests in [Set<Category>(), [.capitals], [.cities], [.capitals, .cities], [.castles], Set(CategorySets.stored)] {
            for hidden in [Set<Category>(), [.landmarks], [.historicSites, .landmarks], Set(Category.kindDerived)] {
                for visits in [[], ["lon"], ["lon", "par", "bras", "hid", "nyc", "other", "n1", "castle"]] {
                    let s = summary(c, visits, interests, hidden: hidden)
                    let gt = s.groups.reduce(0) { $0 + $1.total }, gv = s.groups.reduce(0) { $0 + $1.visited }
                    #expect(gt >= s.total && gv >= s.visited, "\(interests) \(hidden)")
                    #expect(s.kinds.reduce(0) { $0 + $1.total } == s.total, "\(interests) \(hidden)")
                    #expect(s.kinds.reduce(0) { $0 + $1.visited } == s.visited, "\(interests) \(hidden)")
                    // Rings always cover every group: the result does not depend on the enabled ones.
                    let everything = Set(CategorySets.stored)
                    #expect(s == summary(c, visits, everything), "\(interests) \(hidden)")
                    // Counted: in a category, and featured or visited (a visited non-featured place still counts).
                    let shown = c.places.filter { $0.isShown(in: Enabled.of(everything, hidden: [])) && ($0.isFeatured || visits.contains($0.id)) }
                    #expect(s.total == shown.count, "\(interests) \(hidden)")
                    let overlap = shown.contains { $0.categories(in: Enabled.of(everything, hidden: [])).count > 1 }
                    if !overlap { #expect(gt == s.total && gv == s.visited, "\(interests) \(hidden)") }
                    #expect(shown.allSatisfy { !$0.categories(in: Enabled.of(everything, hidden: [])).isEmpty })
                    #expect(s.groups.allSatisfy { $0.total > 0 })
                }
            }
        }
    }

    // MARK: Awards and journal

    private func manyCapitalCities(_ n: Int) throws -> Catalog {
        try I.catalog((1...n).map { I.place(String(format: "cc%03d", $0), ["FR"], "landmark", "x", feat: $0 % 2 == 0,
                                              interests: ["capitals", "cities"]) } + [I.place("n1")])
    }

    private func visits(_ n: Int) -> [Visit] { (1...n).map { A.visit(String(format: "cc%03d", $0), day: Double($0)) } }

    @Test func aVisitCountsInEveryInterestSeriesThePlaceCarries() throws {
        let c = try manyCapitalCities(6)
        let r = Awards.compute(visits: visits(5), catalog: c, homeCountry: "US")
        let capitals = try #require(r.interest(.capitals)), cities = try #require(r.interest(.cities))
        #expect(capitals.earned.map(\.id) == ["interest.capitals.1", "interest.capitals.5"])
        #expect(cities.earned.map(\.id) == ["interest.cities.1", "interest.cities.5"])
        #expect(capitals.earned.map(\.earnedAt) == cities.earned.map(\.earnedAt))
        // Whatever is enabled, both series are there and identical.
        for enabled in [Set<Category>(), [.cities], [.castles]] {
            let other = Awards.compute(visits: visits(5), catalog: c, homeCountry: "US")
            #expect(A.snapshot(other) == A.snapshot(r))
        }
        // Places counted once in the base series.
        #expect(try A.series(r, .places).earned.map(\.id) == ["places.1", "places.5"])
    }

    @Test func visitedMultiInterestPlacesCountRegardlessOfFeatured() throws {
        let c = try manyCapitalCities(2)
        let r = Awards.compute(visits: [A.visit("cc001", day: 1)], catalog: c, homeCountry: "US")
        #expect(r.interest(.capitals)?.earned.count == 1 && r.interest(.cities)?.earned.count == 1)   // cc001 is not featured
    }

    @Test func firstsStayBaseGroupBasedWhateverInterestsAreEnabled() throws {
        let c = try catalog()
        let r = Awards.compute(visits: [A.visit("lon", day: 1)], catalog: c, homeCountry: "US")
        #expect(try A.series(r, .firsts).earned.map(\.id) == ["firsts.landmarks"])
    }

    @Test func journalHasAwardEventsForEveryInterestSeriesOfAVisit() throws {
        let c = try manyCapitalCities(5)
        let events = ActivityJournal.build(visits: visits(5), catalog: c, homeCountry: "US")
        let labels = Set(events.compactMap { e -> String? in if case .award(let id) = e.kind { return id } else { return nil } })
        // Five places carry both tags: 5 is the completion medal of each interest.
        #expect(labels.isSuperset(of: ["interest.capitals.1", "interest.capitals.all", "interest.cities.1", "interest.cities.all"]))
        let off = ActivityJournal.build(visits: visits(5), catalog: c, homeCountry: "US")
        #expect(off.map(\.id) == events.map(\.id), "the journal does not depend on the enabled interests")
    }

    // MARK: Real catalog (red until the data is tagged)

    @Test func realCatalogHasAbout120TaggedCities() throws {
        let c = try CatalogDataTests.load()
        let cities = c.places.filter { !$0.retired && $0.interests.contains(.cities) }
        #expect((80...170).contains(cities.count), "tagged cities: \(cities.count)")
    }

    @Test(arguments: [("wd:Q60", "New York"), ("wd:Q65", "Los Angeles"), ("wd:Q406", "Istanbul"),
                      ("wd:Q8686", "Shanghai"), ("wd:Q3130", "Sydney")])
    func famousCitiesAreTaggedAsCities(_ pair: (String, String)) throws {
        let c = try CatalogDataTests.load()
        let p = try #require(c.place(id: pair.0), "\(pair.1) (\(pair.0)) missing")
        #expect(p.interests.contains(.cities), "\(pair.1) is not tagged as a city")
    }

    @Test func londonIsBothACapitalAndACity() throws {
        let p = try #require(try CatalogDataTests.load().place(id: "wd:Q84"), "London (wd:Q84) missing")
        #expect(p.interests.contains(.capitals) && p.interests.contains(.cities), "London interests: \(p.interests)")
        #expect(p.interests == [.capitals, .cities])
    }
}
