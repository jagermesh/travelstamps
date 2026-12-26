import Testing
import Foundation
@testable import RoampassCore

// New interest `lakes` (UI title "Lakes", default OFF), built exactly like museums: inserted after museums and BEFORE
// regionalCities (which stays last). Same award series (interest.lakes.N / .all), one Curiosity group, so Curiosity needs 21 groups
// (5 base + 16 award interests). A lake that is also a national park / historic site keeps its base group and gets the tag.
// The subtype "lake" is NOT in the no-base-group set (only city / capital / airport are). Assumed API: `Category.lakes`,
// `Category.lakes`; nothing else new.
struct LakesTests {
    typealias I = InterestFixture
    typealias A = AwardFixture
    typealias X = AwardsExtendedTests

    // MARK: Order and decoding

    @Test func lakesSitsAfterMuseumsAndBeforeRegionalCities() {
        #expect(Category.lakes.rawValue == "lakes" && Category.lakes.rawValue == "lakes")
        #expect(!Category.lakes.isKindDerived)
        let all = CategorySets.stored
        #expect(all.count == 19 && all[all.count - 7] == .zoosAndGardens && all[all.count - 6] == .museums && all[all.count - 5] == .lakes && all[all.count - 4] == .waterfalls && all[all.count - 3] == .unesco && all[all.count - 2] == .filmLocations && all.last == .regionalCities)
        let groups = Category.allCases
        #expect(groups.count == 24 && groups[groups.count - 7] == .zoosAndGardens && groups[groups.count - 6] == .museums && groups[groups.count - 5] == .lakes && groups[groups.count - 4] == .waterfalls && groups[groups.count - 3] == .unesco && groups[groups.count - 2] == .filmLocations && groups.last == .regionalCities)
        #expect(CategorySets.award18.count == 18 && CategorySets.award18.contains(.lakes))
        #expect(Category.awarded.count == 23 && Category.awarded.contains(.lakes))
        #expect(Category.ordered(Enabled.of([.lakes, .regionalCities])) == Category.kindDerived + [.lakes, .regionalCities])
    }

    @Test func aPlaceMayCarryLakesPlusOtherInterests() throws {
        let c = try I.catalog([
            I.place("tahoe", ["FR"], "landmark", "castle", feat: true, interests: ["lakes", "castles", "bogus"]),
            I.place("l1", ["FR"], "landmark", "lake", feat: false, interests: ["lakes"]),
            I.place("l2", ["FR"], "landmark", "lake", feat: true, interests: ["lakes"]),
        ])
        let tahoe = try #require(c.place(id: "tahoe"))
        #expect(tahoe.interests == [.castles, .lakes], "canonical order, unknown dropped")
        #expect(tahoe.categories(in: Enabled.of([], hidden: [])) == [.historicSites])
        #expect(tahoe.categories(in: Enabled.of([.lakes], hidden: [])) == [.historicSites, .lakes])
        #expect(tahoe.categories(in: Enabled.of([.castles, .lakes], hidden: [])) == [.historicSites, .castles, .lakes])
        #expect(tahoe.categories(in: Enabled.of([.castles, .lakes], hidden: [.historicSites])) == [.castles, .lakes])
        #expect(tahoe.primaryCategory(enabled: Enabled.of([.lakes])) == .lakes && tahoe.primaryCategory(enabled: Enabled.of([.castles, .lakes])) == .castles)
    }

    @Test func aLakeThatIsAlsoAParkOrHeritageSiteKeepsItsBaseGroupAndGetsTheTag() throws {
        let c = try I.catalog([
            I.place("np", ["US"], "national", "national_park", feat: true, interests: ["lakes"]),
            I.place("wh", ["US"], "landmark", "castle", feat: true, interests: ["lakes"]),
            I.place("plain", ["US"], "landmark", "lake", feat: true, interests: ["lakes"]),
            I.place("untagged", ["US"], "landmark", "lake", feat: true),
        ])
        #expect(try #require(c.place(id: "np")).categories(in: Enabled.of([.lakes], hidden: [])) == [.nationalParks, .lakes])
        #expect(try #require(c.place(id: "wh")).categories(in: Enabled.of([.lakes], hidden: [])) == [.historicSites, .lakes])
        // Subtype "lake" is not in the no-base-group set: a featured lake is a Landmark (only city, capital, airport are not).
        let plain = try #require(c.place(id: "plain"))
        #expect(plain.hasKindCategory && plain.categories(in: Enabled.of([], hidden: [])) == [.landmarks] && plain.isShown(in: Enabled.of([], hidden: [])))
        #expect(try #require(c.place(id: "untagged")).categories(in: Enabled.of([], hidden: [])) == [.landmarks])
    }

    // MARK: Default off

    @Test func aLakePlaceJoinsItsListOnlyWhenTheInterestIsOn() throws {
        let c = try I.catalog([I.place("l1", ["FR"], "landmark", "lake", feat: false, interests: ["lakes"]),
                               I.place("l2", ["FR"], "landmark", "lake", feat: true, interests: ["lakes"]),
                               I.place("base", ["FR"], "landmark", "tower")])
        let l1 = try #require(c.place(id: "l1")), l2 = try #require(c.place(id: "l2"))
        #expect(l1.categories(in: Enabled.of([], hidden: [])) == [.landmarks], "not featured: still in its kind category")
        #expect(!l1.isShown(in: []))
        #expect(l1.isShown(in: Enabled.of([.lakes], hidden: Set(Category.kindDerived))) && l1.categories(in: Enabled.of([.lakes], hidden: [])) == [.landmarks, .lakes])
        #expect(l2.categories(in: Enabled.of([], hidden: [])) == [.landmarks], "a featured lake keeps its base group")
        func list(_ enabled: Set<Category>, _ scope: Scope = .global, _ home: String = "FR") -> [String] {
            I.ids(c.places(in: scope, homeCountry: home, group: .lakes, query: "", featuredOnly: true, enabled: Enabled.of(enabled)))
        }
        #expect(list([]).isEmpty && list([.cities]).isEmpty)
        #expect(Set(list([.lakes])) == ["l2"] && Set(list([.lakes], .home, "FR")) == ["l2"] && list([.lakes], .home, "US").isEmpty, "featured-only: l1 is not featured")
        let every = c.places(in: .global, homeCountry: "FR", group: .lakes, query: "", featuredOnly: false, enabled: Enabled.of([.lakes]))
        #expect(Set(I.ids(every)) == ["l1", "l2"])
        let off = I.ids(c.places(in: .global, homeCountry: "FR", kind: .landmark, query: "", featuredOnly: true, enabled: Enabled.of()))
        #expect(!off.contains("l1") && off.contains("l2"))
        // Search still reaches both.
        #expect(I.ids(c.places(in: .global, homeCountry: "FR", kind: nil, query: "l1", enabled: Enabled.of())) == ["l1"])
    }

    // MARK: Awards

    private func lakes(_ n: Int, extra: [String] = []) throws -> Catalog {
        try I.catalog((1...n).map { I.place(String(format: "lk%03d", $0), ["FR"], "landmark", "lake", feat: true, interests: ["lakes"]) } + extra)
    }
    private func visits(_ n: Int) -> [Visit] { (1...n).map { A.visit(String(format: "lk%03d", $0), day: Double($0)) } }

    @Test func lakesHaveTheSameThresholdsAndACompletionMedal() throws {
        let c = try lakes(12)
        let s = try X.interest(Awards.compute(visits: visits(10), catalog: c, homeCountry: "US"), .lakes)
        #expect(s.earned.map(\.id) == ["interest.lakes.1", "interest.lakes.5", "interest.lakes.10"])
        #expect(s.next?.id == "interest.lakes.all" && s.next?.isCompletion == true && s.next?.progress == Award.Progress(current: 10, target: 12))
        let done = try X.interest(Awards.compute(visits: visits(12), catalog: c, homeCountry: "US"), .lakes)
        #expect(done.earned.map(\.id) == ["interest.lakes.1", "interest.lakes.5", "interest.lakes.10", "interest.lakes.all"])
        #expect(done.earned.last?.earnedAt == A.date(12) && done.earned.last?.isCompletion == true)
        let big = try X.interest(Awards.compute(visits: visits(210).prefix(210).map { $0 }, catalog: try lakes(250), homeCountry: "US"), .lakes)
        #expect(big.earned.map(\.id) == ["interest.lakes.1", "interest.lakes.5", "interest.lakes.10", "interest.lakes.25",
                                         "interest.lakes.50", "interest.lakes.100", "interest.lakes.200"])
    }

    @Test func lakesAppearInTheSeriesListInInterestOrderAndTheJournal() throws {
        let c = try lakes(6)
        let r = Awards.compute(visits: visits(5), catalog: c, homeCountry: "US")
        let order = r.filter { $0.series == .interest }.compactMap(\.interest)
        #expect(order == CategorySets.award18)
        let events = ActivityJournal.build(visits: visits(5), catalog: c, homeCountry: "US")
        #expect(events.contains { $0.id == "award:interest.lakes.5" && $0.date == A.date(5) })
    }

    @Test func aCastleThatIsALakeCountsForBothSeries() throws {
        let c = try I.catalog([I.place("tahoe", ["FR"], "landmark", "castle", feat: true, interests: ["castles", "lakes"])])
        let r = Awards.compute(visits: [A.visit("tahoe", day: 3)], catalog: c, homeCountry: "US")
        #expect(try X.interest(r, .castles).earned.map(\.id) == ["interest.castles.all"])
        #expect(try X.interest(r, .lakes).earned.map(\.id) == ["interest.lakes.all"])
    }

    @Test func aRememberedLakesCompletionSurvivesCatalogGrowth() throws {
        let c = try lakes(12)
        let list = [RememberedCompletion(id: "interest.lakes.all", date: A.date(100))]
        let s = try X.interest(Awards.compute(visits: visits(10), catalog: c, homeCountry: "US", remembered: list), .lakes)
        #expect(s.earned.last?.id == "interest.lakes.all" && s.earned.last?.earnedAt == A.date(100) && s.next == nil)
        #expect(Awards.newlyCompleted(visits: visits(12), catalog: c, homeCountry: "US", remembered: []).map(\.id).contains("interest.lakes.all"))
    }

    @Test func curiosityNeedsTheLakesGroupToo() throws {
        var specs = [I.place("g_nat", ["US"], "national", "x"), I.place("g_reg", ["US"], "regional", "x"),
                     I.place("g_pro", ["US"], "protected", "x"),
                     I.place("g_his", ["US"], "landmark", "castle"), I.place("g_lm", ["US"], "landmark", "tower")]
        var ids = ["g_nat", "g_reg", "g_pro", "g_his", "g_lm"]
        for i in CategorySets.award18 {
            specs.append(I.place("i_\(i.rawValue)", ["US"], "landmark", "x", feat: false, interests: [i.rawValue])); ids.append("i_\(i.rawValue)")
        }
        let c = try I.catalog(specs)
        let withoutLake = ids.filter { $0 != "i_lakes" }.enumerated().map { A.visit($0.element, day: Double($0.offset + 1)) }
        let s = try A.series(Awards.compute(visits: withoutLake, catalog: c, homeCountry: "US"), .curiosity)
        #expect(s.earned.isEmpty && s.next?.progress == Award.Progress(current: 22, target: 23))
        let all = try A.series(Awards.compute(visits: withoutLake + [A.visit("i_lakes", day: 40)], catalog: c, homeCountry: "US"), .curiosity)
        #expect(all.earned.map(\.id) == ["curiosity.all"] && all.earned.first?.earnedAt == A.date(40))
        #expect(all.earned.first?.progress == Award.Progress(current: 23, target: 23))
    }

    @Test func theLakesRingFollowsTheGenericInterestRules() throws {
        let c = try lakes(3, extra: [I.place("base")])
        let s = Progress.summary(catalog: c, visits: [A.visit("lk001", day: 1)], scope: .global, homeCountry: "US", enabled: Enabled.of())
        let ring = try #require(s.groups.first { $0.group == .lakes })
        #expect(ring.total == 3 && ring.visited == 1, "counted whatever is enabled, like the other award interests")
        #expect(s.total == 4)
    }

    // MARK: Real catalog

    @Test func realCatalogLakesAreConsistentWhateverTheData() throws {
        let c = try CatalogDataTests.load()
        let lakeSubtype = c.places.filter { !$0.retired && $0.subtype == "lake" }
        #expect(lakeSubtype.allSatisfy { $0.kind == .landmark && $0.interests.contains(.lakes) }, "every lake-subtype place carries the tag")
        let r = Awards.compute(visits: [], catalog: c, homeCountry: "US")
        #expect(r.filter { $0.series == .interest }.count == 18)
    }

    /// Expected RED until the catalog rebuild adds lakes.
    @Test func realCatalogHasLakes() throws {
        let c = try CatalogDataTests.load()
        let tagged = c.places.filter { !$0.retired && $0.interests.contains(.lakes) }
        #expect((480...610).contains(tagged.count), "places tagged lakes: \(tagged.count)")
        let bySubtype = c.places.filter { !$0.retired && $0.subtype == "lake" }
        #expect(!bySubtype.isEmpty && bySubtype.allSatisfy { $0.interests.contains(.lakes) }, "lake-subtype places: \(bySubtype.count)")
    }
}
