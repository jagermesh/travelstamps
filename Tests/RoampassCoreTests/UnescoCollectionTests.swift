import Testing
import Foundation
@testable import RoampassCore

// Owner decision (variant C of docs/unesco-layout-probe.md): UNESCO World Heritage is a COLLECTION on top of the place type.
// - `Category.unesco` (raw "unesco", catalog `interests` tag) sits after waterfalls and BEFORE regionalCities (still last).
// - `Category.worldHeritage` is REMOVED: base groups are 5 (nationalParks, stateAndRegionalParks, natureReserves, historicSites,
//   landmarks); `Category.unesco` is the interest group.
// - Counts: CategorySets.stored 19, awardInterests 18, Category.allCases 24, curiosityGroups 23 (5 base + 18).
// - Subtype table: "world_heritage" (leftover) falls into Landmarks; "historic_town" is a Historic site; "cultural_landscape" and
//   "industrial_heritage" are Landmarks.
// - A unesco-tagged place has its normal base group by subtype AND the unesco group when the interest is enabled.
// - Awards: full interest series (interest.unesco.N / .all); the medal id "firsts.worldHeritage" is kept and is earned by a visit to
//   a place CARRYING the unesco tag (not by a group name); Curiosity's former World Heritage group is the unesco group.
// Assumed API: `Category.unesco`, `Category.unesco`; nothing else new.
struct UnescoCollectionTests {
    typealias I = InterestFixture
    typealias A = AwardFixture
    typealias X = AwardsExtendedTests

    // MARK: Order and counts

    @Test func unescoSitsAfterLakesAndBeforeRegionalCities() {
        #expect(Category.unesco.rawValue == "unesco" && Category.unesco.rawValue == "unesco" && !Category.unesco.isKindDerived)
        let all = CategorySets.stored
        #expect(all.count == 19 && all[all.count - 5] == .lakes && all[all.count - 4] == .waterfalls && all[all.count - 3] == .unesco && all[all.count - 2] == .filmLocations && all.last == .regionalCities)
        let groups = Category.allCases
        #expect(groups.count == 24 && groups[groups.count - 5] == .lakes && groups[groups.count - 4] == .waterfalls && groups[groups.count - 3] == .unesco && groups[groups.count - 2] == .filmLocations && groups.last == .regionalCities)
        #expect(CategorySets.award18.count == 18 && CategorySets.award18.suffix(2) == [.unesco, .filmLocations])
        #expect(Category.awarded.count == 23 && Category.awarded.suffix(2) == [.unesco, .filmLocations])
    }

    @Test func worldHeritageIsNoBaseGroupAnyMore() {
        #expect(Category(rawValue: "worldHeritage") == nil)
        #expect(Category.kindDerived == [.nationalParks, .stateAndRegionalParks, .natureReserves, .historicSites, .landmarks])
        #expect(!Category.kindDerived.contains(.unesco) && Category.awarded.prefix(5).elementsEqual(Category.kindDerived))
        #expect(Category.ordered(Enabled.of([.unesco])) == Category.kindDerived + [.unesco])
        #expect(Category.ordered(Enabled.of([.unesco, .regionalCities])) == Category.kindDerived + [.unesco, .regionalCities])
        #expect(Category.ordered(Enabled.of([.unesco], hidden: Set(Category.kindDerived))) == [.unesco])
    }

    // MARK: Subtype table

    @Test(arguments: [("historic_town", Category.historicSites), ("archaeological_site", .historicSites), ("castle", .historicSites),
                      ("temple", .historicSites), ("mosque", .historicSites), ("cathedral", .historicSites), ("basilica", .historicSites),
                      ("gate", .historicSites), ("world_heritage", .landmarks), ("cultural_landscape", .landmarks),
                      ("industrial_heritage", .landmarks), ("monument", .landmarks), ("Historic_town", .landmarks)])
    func theSubtypeTableAfterTheUnescoCollection(_ row: (String, Category)) throws {
        let c = try I.catalog([I.place("p", ["FR"], "landmark", row.0, feat: true)])
        #expect(try #require(c.place(id: "p")).kindCategory == row.1, "\(row.0)")
        let tagged = try I.catalog([I.place("p", ["FR"], "landmark", row.0, feat: true, interests: ["unesco"])])
        #expect(try #require(tagged.place(id: "p")).kindCategory == row.1, "the tag does not change the base group: \(row.0)")
    }

    // MARK: Membership

    private func catalog() throws -> Catalog {
        try I.catalog([
            I.place("town", ["FR"], "landmark", "historic_town", feat: true, interests: ["unesco"]),
            I.place("park", ["US"], "national", "national_park", feat: true, interests: ["unesco"]),
            I.place("hid", ["FR"], "landmark", "cultural_landscape", feat: false, interests: ["unesco"]),
            I.place("castle", ["FR"], "landmark", "castle", feat: true, interests: ["unesco", "castles", "museums"]),
            I.place("city", ["FR"], "landmark", "city", feat: true, interests: ["unesco", "cities"]),
            I.place("plain", ["FR"], "landmark", "tower"),
            I.place("left", ["FR"], "landmark", "world_heritage", feat: true),
        ])
    }

    @Test func aUnescoPlaceHasItsBaseGroupAndTheUnescoGroupWhenEnabled() throws {
        let c = try catalog()
        let town = try #require(c.place(id: "town")), park = try #require(c.place(id: "park"))
        #expect(town.categories(in: Enabled.of([], hidden: [])) == [.historicSites], "unesco OFF: only through its base group (featured)")
        #expect(town.categories(in: Enabled.of([.unesco], hidden: [])) == [.historicSites, .unesco])
        #expect(town.categories(in: Enabled.of([.unesco], hidden: [.historicSites])) == [.unesco])
        #expect(park.categories(in: Enabled.of([.unesco], hidden: [])) == [.nationalParks, .unesco])
        let castle = try #require(c.place(id: "castle"))
        #expect(castle.categories(in: Enabled.of([.unesco, .castles, .museums], hidden: [])) == [.historicSites, .castles, .museums, .unesco])
        #expect(castle.interests == [.castles, .museums, .unesco], "canonical order")
    }

    @Test func aNonFeaturedUnescoPlaceIsShownOnlyThroughTheInterest() throws {
        let c = try catalog()
        let hid = try #require(c.place(id: "hid"))
        let base = try #require(hid.kindCategory)
        #expect(hid.categories(in: Enabled.of([], hidden: [])) == [base], "not featured: still in its kind category")
        #expect(!hid.isShown(in: []))
        #expect(hid.isShown(in: Enabled.of([.unesco], hidden: Set(Category.kindDerived))) && hid.categories(in: Enabled.of([.unesco], hidden: [])) == [base, .unesco])
        func list(_ g: Category, _ enabled: Set<Category>) -> [String] {
            I.ids(c.places(in: .global, homeCountry: "US", group: g, query: "", featuredOnly: true, enabled: Enabled.of(enabled)))
        }
        #expect(!list(.landmarks, []).contains("hid") && !list(.landmarks, [.unesco]).contains("hid"), "base group is landmarks and it is not featured")
        #expect(Set(list(.unesco, [.unesco])) == ["town", "park", "castle", "city"], "featured-only: hid is not featured")
        let every = c.places(in: .global, homeCountry: "US", group: .unesco, query: "", featuredOnly: false, enabled: Enabled.of([.unesco]))
        #expect(Set(I.ids(every)) == ["town", "park", "hid", "castle", "city"])
        #expect(list(.unesco, []).isEmpty)
    }

    @Test func aUnescoCityKeepsTheNoBaseGroupRule() throws {
        let c = try catalog()
        let city = try #require(c.place(id: "city"))
        #expect(!city.hasKindCategory && city.categories(in: Enabled.of([], hidden: [])).isEmpty && !city.isShown(in: Enabled.of([], hidden: [])))
        #expect(city.categories(in: Enabled.of([.unesco], hidden: [])) == [.unesco] && city.categories(in: Enabled.of([.cities], hidden: [])) == [.cities])
    }

    @Test func aLeftoverWorldHeritageSubtypeIsAnOrdinaryLandmark() throws {
        let c = try catalog()
        let left = try #require(c.place(id: "left"))
        #expect(left.categories(in: Enabled.of([], hidden: [])) == [.landmarks])
        #expect(left.categories(in: Enabled.of([.unesco], hidden: [])) == [.landmarks], "no tag, no unesco membership")
        #expect(!(c.places(in: .global, homeCountry: "US", group: .unesco, query: "", featuredOnly: true, enabled: Enabled.of([.unesco])).map(\.id)).contains("left"))
    }

    @Test func suggestionsAndSearchFollowTheUsualRules() throws {
        let c = try catalog()
        let off = I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 20, excluding: [], enabled: Enabled.of()))
        #expect(!off.contains("hid") && off.contains("town") && off.contains("park"))
        let on = I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 20, excluding: [], enabled: Enabled.of([.unesco])))
        #expect(!on.contains("hid") && on.contains("town"), "suggestions need the featured flag: the interest does not lift it")
        #expect(I.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "hid", enabled: Enabled.of())) == ["hid"])
    }

    // MARK: Awards

    private func collection(_ n: Int, extra: [String] = []) throws -> Catalog {
        try I.catalog((1...n).map { I.place(String(format: "un%03d", $0), ["FR"], "landmark", "historic_town", feat: true, interests: ["unesco"]) } + extra)
    }
    private func visits(_ n: Int) -> [Visit] { (1...n).map { A.visit(String(format: "un%03d", $0), day: Double($0)) } }

    @Test func theCollectionHasTheFullInterestSeries() throws {
        let c = try collection(12)
        let s = try X.interest(Awards.compute(visits: visits(10), catalog: c, homeCountry: "US"), .unesco)
        #expect(s.earned.map(\.id) == ["interest.unesco.1", "interest.unesco.5", "interest.unesco.10"])
        #expect(s.next?.id == "interest.unesco.all" && s.next?.isCompletion == true && s.next?.progress == Award.Progress(current: 10, target: 12))
        let done = try X.interest(Awards.compute(visits: visits(12), catalog: c, homeCountry: "US"), .unesco)
        #expect(done.earned.last?.id == "interest.unesco.all" && done.earned.last?.earnedAt == A.date(12))
        let big = try X.interest(Awards.compute(visits: visits(210), catalog: try collection(250), homeCountry: "US"), .unesco)
        #expect(big.earned.map(\.id) == ["interest.unesco.1", "interest.unesco.5", "interest.unesco.10", "interest.unesco.25",
                                         "interest.unesco.50", "interest.unesco.100", "interest.unesco.200"])
        let order = Awards.compute(visits: [], catalog: c, homeCountry: "US").filter { $0.series == .interest }.compactMap(\.interest)
        #expect(order == CategorySets.award18 && order.suffix(2) == [.unesco, .filmLocations])
    }

    @Test func aRememberedUnescoCompletionSurvivesCatalogGrowthAndShowsInTheJournal() throws {
        let c = try collection(12)
        let list = [RememberedCompletion(id: "interest.unesco.all", date: A.date(100))]
        let s = try X.interest(Awards.compute(visits: visits(10), catalog: c, homeCountry: "US", remembered: list), .unesco)
        #expect(s.earned.last?.id == "interest.unesco.all" && s.earned.last?.earnedAt == A.date(100) && s.next == nil)
        #expect(Awards.newlyCompleted(visits: visits(12), catalog: c, homeCountry: "US", remembered: []).map(\.id).contains("interest.unesco.all"))
        let events = ActivityJournal.build(visits: visits(5), catalog: c, homeCountry: "US")
        #expect(events.contains { $0.id == "award:interest.unesco.5" && $0.date == A.date(5) })
    }

    @Test func firstsWorldHeritageKeepsItsIdAndIsEarnedByTheTag() throws {
        let c = try catalog()
        // Visits: the tagged historic town first (day 3), a plain tower (day 1), a leftover world_heritage subtype (day 2).
        let v = [A.visit("town", day: 3), A.visit("plain", day: 1), A.visit("left", day: 2)]
        let f = try A.series(Awards.compute(visits: v, catalog: c, homeCountry: "US"), .firsts)
        #expect(f.earned.map(\.id) == ["firsts.landmarks", "firsts.historicSites", "firsts.worldHeritage"], "by date, ties by id")
        #expect(Set(f.earned.map(\.id)) == ["firsts.landmarks", "firsts.historicSites", "firsts.worldHeritage"])
        #expect(f.earned.first { $0.id == "firsts.worldHeritage" }?.earnedAt == A.date(3), "by the tagged town, not by the leftover subtype")
        #expect(f.earned.first { $0.id == "firsts.landmarks" }?.earnedAt == A.date(1))
        #expect(f.next?.id == "firsts.nationalParks", "next is the first missing medal in the order of the base groups")
    }

    @Test func aLeftoverSubtypeWithoutTheTagDoesNotEarnTheWorldHeritageFirst() throws {
        let c = try catalog()
        let f = try A.series(Awards.compute(visits: [A.visit("left", day: 1)], catalog: c, homeCountry: "US"), .firsts)
        #expect(f.earned.map(\.id) == ["firsts.landmarks"])
    }

    @Test func firstsMedalOrderListsWorldHeritageBetweenNatureReservesAndHistoricSites() throws {
        let c = try I.catalog([I.place("a", ["US"], "national", "x"), I.place("b", ["US"], "regional", "x"), I.place("c", ["US"], "protected", "x")])
        let f = try A.series(Awards.compute(visits: [A.visit("a", day: 1), A.visit("b", day: 2), A.visit("c", day: 3)], catalog: c, homeCountry: "US"), .firsts)
        #expect(f.next?.id == "firsts.worldHeritage", "after natureReserves comes World Heritage")
        let g = try A.series(Awards.compute(visits: [], catalog: c, homeCountry: "US"), .firsts)
        #expect(g.next?.id == "firsts.nationalParks")
    }

    @Test func aUnescoVisitCountsForItsBaseGroupAndTheUnescoGroupInCuriosity() throws {
        let c = try catalog()
        let town = try A.series(Awards.compute(visits: [A.visit("town", day: 1)], catalog: c, homeCountry: "US"), .curiosity)
        #expect(town.next?.progress == Award.Progress(current: 2, target: 23), "historic sites + unesco")
        let hid = try A.series(Awards.compute(visits: [A.visit("hid", day: 1)], catalog: c, homeCountry: "US"), .curiosity)
        #expect(hid.next?.progress == Award.Progress(current: 2, target: 23), "landmarks + unesco; the unesco group counts whatever is enabled")
        let left = try A.series(Awards.compute(visits: [A.visit("left", day: 1)], catalog: c, homeCountry: "US"), .curiosity)
        #expect(left.next?.progress == Award.Progress(current: 1, target: 23), "landmarks only")
    }

    @Test func aUnescoVisitCountsForPlacesCountriesContinentsAndCheckIns() throws {
        let c = try catalog()
        var v = [A.visit("town", day: 1), A.visit("park", day: 2)]
        v[0].checkedInAt = A.date(5)
        let r = Awards.compute(visits: v, catalog: c, homeCountry: "US")
        #expect(try A.series(r, .places).next?.progress.current == 2)
        #expect(try A.series(r, .checkIns).earned.map(\.id) == ["checkins.1"])
        #expect(try A.series(r, .continents).earned.map(\.id).sorted() == ["continents.europe", "continents.northAmerica"])
    }

    // MARK: Progress

    @Test func theUnescoRingAlwaysCountsAndNoWorldHeritageRingExists() throws {
        let c = try catalog()
        let s = Progress.summary(catalog: c, visits: [A.visit("town", day: 1), A.visit("hid", day: 2)], scope: .global, homeCountry: "US", enabled: Enabled.of())
        let ring = try #require(s.groups.first { $0.group == .unesco })
        #expect(ring.total == 5 && ring.visited == 2, "town, park, hid, castle and city are tagged; the ring counts whatever is enabled")
        #expect(s.groups.allSatisfy { Category.kindDerived.contains($0.group) || CategorySets.award18.compactMap { Category(rawValue: $0.rawValue) }.contains($0.group) })
        #expect(s.groups.prefix(while: { Category.kindDerived.contains($0.group) }).map(\.group) == [.nationalParks, .historicSites, .landmarks])
    }

    // MARK: Real catalog

    @Test func realCatalogUnescoIsConsistentWhateverTheData() throws {
        let c = try CatalogDataTests.load()
        let leftover = c.places.filter { !$0.retired && $0.subtype == "world_heritage" }
        #expect(leftover.allSatisfy { $0.interests.contains(.unesco) }, "a leftover world_heritage place is a UNESCO place and carries the tag")
        let tagged = c.places.filter { !$0.retired && $0.interests.contains(.unesco) }
        #expect(tagged.allSatisfy { $0.hasKindCategory || $0.interests.contains { [.cities, .capitals, .regionalCities].contains($0) } },
                "a tagged place without a base group is still visible through another interest")
        #expect(Awards.compute(visits: [], catalog: c, homeCountry: "US").filter { $0.series == .interest }.count == 18)
    }

    /// Expected RED until the catalog rebuild lands the collection.
    @Test func realCatalogHasUnescoCollection() throws {
        let c = try CatalogDataTests.load()
        let tagged = c.places.filter { !$0.retired && $0.interests.contains(.unesco) }
        #expect((1_150...1_250).contains(tagged.count), "places tagged unesco: \(tagged.count)")   // measured 1,203 (was 1,100; +97 serial parts of the 14 umbrellas, and the earlier batches)
        // Under the AI flag the UNESCO places are not forced featured (964 of 1,100 are); see FeaturedDataTests.
    }
}
