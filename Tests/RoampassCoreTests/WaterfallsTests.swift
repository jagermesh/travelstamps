import Testing
import Foundation
@testable import RoampassCore

// New interest `waterfalls` (UI title "Waterfalls", footnote "Waterfalls and cascades. Off by default."), a full award interest built
// like museums and lakes: after lakes and BEFORE unesco and regionalCities. Same award series (interest.waterfalls.N / .all), one
// Curiosity group (22 groups: 5 base + 17 award interests). A waterfall-subtype place keeps its base group (kind landmark: Landmarks
// when featured) and also belongs to the waterfalls group when the interest is enabled. Assumed API: `Category.waterfalls`,
// `Category.waterfalls`; nothing else new. The check-in radius for subtype waterfall is the existing 1,000 m row (CheckInMatchTests).
struct WaterfallsTests {
    typealias I = InterestFixture
    typealias A = AwardFixture
    typealias X = AwardsExtendedTests

    // MARK: Order and decoding

    @Test func waterfallsSitsAfterLakesAndBeforeUnescoAndRegionalCities() {
        #expect(Category.waterfalls.rawValue == "waterfalls" && Category.waterfalls.rawValue == "waterfalls")
        #expect(!Category.waterfalls.isKindDerived)
        let all = CategorySets.stored
        #expect(all.count == 19 && all[all.count - 5] == .lakes && all[all.count - 4] == .waterfalls && all[all.count - 3] == .unesco && all[all.count - 2] == .filmLocations && all.last == .regionalCities)
        let groups = Category.allCases
        #expect(groups.count == 24 && groups[groups.count - 5] == .lakes && groups[groups.count - 4] == .waterfalls && groups[groups.count - 3] == .unesco && groups[groups.count - 2] == .filmLocations && groups.last == .regionalCities)
        #expect(CategorySets.award18.count == 18 && CategorySets.award18.contains(.waterfalls))
        #expect(Category.awarded.count == 23 && Category.awarded.contains(.waterfalls))
        #expect(Category.ordered(Enabled.of([.waterfalls, .regionalCities])) == Category.kindDerived + [.waterfalls, .regionalCities])
    }

    @Test func aPlaceMayCarryWaterfallsPlusOtherInterests() throws {
        let c = try I.catalog([
            I.place("tahoe", ["FR"], "landmark", "castle", feat: true, interests: ["waterfalls", "castles", "bogus"]),
            I.place("l1", ["FR"], "landmark", "waterfall", feat: false, interests: ["waterfalls"]),
            I.place("l2", ["FR"], "landmark", "waterfall", feat: true, interests: ["waterfalls"]),
        ])
        let tahoe = try #require(c.place(id: "tahoe"))
        #expect(tahoe.interests == [.castles, .waterfalls], "canonical order, unknown dropped")
        #expect(tahoe.categories(in: Enabled.of([], hidden: [])) == [.historicSites])
        #expect(tahoe.categories(in: Enabled.of([.waterfalls], hidden: [])) == [.historicSites, .waterfalls])
        #expect(tahoe.categories(in: Enabled.of([.castles, .waterfalls], hidden: [])) == [.historicSites, .castles, .waterfalls])
        #expect(tahoe.categories(in: Enabled.of([.castles, .waterfalls], hidden: [.historicSites])) == [.castles, .waterfalls])
        #expect(tahoe.primaryCategory(enabled: Enabled.of([.waterfalls])) == .waterfalls && tahoe.primaryCategory(enabled: Enabled.of([.castles, .waterfalls])) == .castles)
    }

    @Test func aWaterfallThatIsAlsoAParkOrHeritageSiteKeepsItsBaseGroupAndGetsTheTag() throws {
        let c = try I.catalog([
            I.place("np", ["US"], "national", "national_park", feat: true, interests: ["waterfalls"]),
            I.place("wh", ["US"], "landmark", "castle", feat: true, interests: ["waterfalls"]),
            I.place("plain", ["US"], "landmark", "waterfall", feat: true, interests: ["waterfalls"]),
            I.place("untagged", ["US"], "landmark", "waterfall", feat: true),
        ])
        #expect(try #require(c.place(id: "np")).categories(in: Enabled.of([.waterfalls], hidden: [])) == [.nationalParks, .waterfalls])
        #expect(try #require(c.place(id: "wh")).categories(in: Enabled.of([.waterfalls], hidden: [])) == [.historicSites, .waterfalls])
        // Subtype "waterfall" is not in the no-base-group set: a featured waterfall is a Landmark (only city, capital, airport are not).
        let plain = try #require(c.place(id: "plain"))
        #expect(plain.hasKindCategory && plain.categories(in: Enabled.of([], hidden: [])) == [.landmarks] && plain.isShown(in: Enabled.of([], hidden: [])))
        #expect(try #require(c.place(id: "untagged")).categories(in: Enabled.of([], hidden: [])) == [.landmarks])
    }

    // MARK: Default off

    @Test func aWaterfallPlaceJoinsItsListOnlyWhenTheInterestIsOn() throws {
        let c = try I.catalog([I.place("l1", ["FR"], "landmark", "waterfall", feat: false, interests: ["waterfalls"]),
                               I.place("l2", ["FR"], "landmark", "waterfall", feat: true, interests: ["waterfalls"]),
                               I.place("base", ["FR"], "landmark", "tower")])
        let l1 = try #require(c.place(id: "l1")), l2 = try #require(c.place(id: "l2"))
        #expect(l1.categories(in: Enabled.of([], hidden: [])) == [.landmarks], "not featured: still in its kind category")
        #expect(!l1.isShown(in: []))
        #expect(l1.isShown(in: Enabled.of([.waterfalls], hidden: Set(Category.kindDerived))) && l1.categories(in: Enabled.of([.waterfalls], hidden: [])) == [.landmarks, .waterfalls])
        #expect(l2.categories(in: Enabled.of([], hidden: [])) == [.landmarks], "a featured waterfall keeps its base group")
        func list(_ enabled: Set<Category>, _ scope: Scope = .global, _ home: String = "FR") -> [String] {
            I.ids(c.places(in: scope, homeCountry: home, group: .waterfalls, query: "", featuredOnly: true, enabled: Enabled.of(enabled)))
        }
        #expect(list([]).isEmpty && list([.cities]).isEmpty)
        #expect(Set(list([.waterfalls])) == ["l2"] && Set(list([.waterfalls], .home, "FR")) == ["l2"] && list([.waterfalls], .home, "US").isEmpty, "featured-only: l1 is not featured")
        let every = c.places(in: .global, homeCountry: "FR", group: .waterfalls, query: "", featuredOnly: false, enabled: Enabled.of([.waterfalls]))
        #expect(Set(I.ids(every)) == ["l1", "l2"])
        let off = I.ids(c.places(in: .global, homeCountry: "FR", kind: .landmark, query: "", featuredOnly: true, enabled: Enabled.of()))
        #expect(!off.contains("l1") && off.contains("l2"))
        // Search still reaches both.
        #expect(I.ids(c.places(in: .global, homeCountry: "FR", kind: nil, query: "l1", enabled: Enabled.of())) == ["l1"])
    }

    // MARK: Awards

    private func waterfalls(_ n: Int, extra: [String] = []) throws -> Catalog {
        try I.catalog((1...n).map { I.place(String(format: "wf%03d", $0), ["FR"], "landmark", "waterfall", feat: true, interests: ["waterfalls"]) } + extra)
    }
    private func visits(_ n: Int) -> [Visit] { (1...n).map { A.visit(String(format: "wf%03d", $0), day: Double($0)) } }

    @Test func waterfallsHaveTheSameThresholdsAndACompletionMedal() throws {
        let c = try waterfalls(12)
        let s = try X.interest(Awards.compute(visits: visits(10), catalog: c, homeCountry: "US"), .waterfalls)
        #expect(s.earned.map(\.id) == ["interest.waterfalls.1", "interest.waterfalls.5", "interest.waterfalls.10"])
        #expect(s.next?.id == "interest.waterfalls.all" && s.next?.isCompletion == true && s.next?.progress == Award.Progress(current: 10, target: 12))
        let done = try X.interest(Awards.compute(visits: visits(12), catalog: c, homeCountry: "US"), .waterfalls)
        #expect(done.earned.map(\.id) == ["interest.waterfalls.1", "interest.waterfalls.5", "interest.waterfalls.10", "interest.waterfalls.all"])
        #expect(done.earned.last?.earnedAt == A.date(12) && done.earned.last?.isCompletion == true)
        let big = try X.interest(Awards.compute(visits: visits(210).prefix(210).map { $0 }, catalog: try waterfalls(250), homeCountry: "US"), .waterfalls)
        #expect(big.earned.map(\.id) == ["interest.waterfalls.1", "interest.waterfalls.5", "interest.waterfalls.10", "interest.waterfalls.25",
                                         "interest.waterfalls.50", "interest.waterfalls.100", "interest.waterfalls.200"])
    }

    @Test func waterfallsAppearInTheSeriesListInInterestOrderAndTheJournal() throws {
        let c = try waterfalls(6)
        let r = Awards.compute(visits: visits(5), catalog: c, homeCountry: "US")
        let order = r.filter { $0.series == .interest }.compactMap(\.interest)
        #expect(order == CategorySets.award18)
        let events = ActivityJournal.build(visits: visits(5), catalog: c, homeCountry: "US")
        #expect(events.contains { $0.id == "award:interest.waterfalls.5" && $0.date == A.date(5) })
    }

    @Test func aCastleThatIsAWaterfallCountsForBothSeries() throws {
        let c = try I.catalog([I.place("tahoe", ["FR"], "landmark", "castle", feat: true, interests: ["castles", "waterfalls"])])
        let r = Awards.compute(visits: [A.visit("tahoe", day: 3)], catalog: c, homeCountry: "US")
        #expect(try X.interest(r, .castles).earned.map(\.id) == ["interest.castles.all"])
        #expect(try X.interest(r, .waterfalls).earned.map(\.id) == ["interest.waterfalls.all"])
    }

    @Test func aRememberedWaterfallsCompletionSurvivesCatalogGrowth() throws {
        let c = try waterfalls(12)
        let list = [RememberedCompletion(id: "interest.waterfalls.all", date: A.date(100))]
        let s = try X.interest(Awards.compute(visits: visits(10), catalog: c, homeCountry: "US", remembered: list), .waterfalls)
        #expect(s.earned.last?.id == "interest.waterfalls.all" && s.earned.last?.earnedAt == A.date(100) && s.next == nil)
        #expect(Awards.newlyCompleted(visits: visits(12), catalog: c, homeCountry: "US", remembered: []).map(\.id).contains("interest.waterfalls.all"))
    }

    @Test func curiosityNeedsTheWaterfallsGroupToo() throws {
        var specs = [I.place("g_nat", ["US"], "national", "x"), I.place("g_reg", ["US"], "regional", "x"),
                     I.place("g_pro", ["US"], "protected", "x"),
                     I.place("g_his", ["US"], "landmark", "castle"), I.place("g_lm", ["US"], "landmark", "tower")]
        var ids = ["g_nat", "g_reg", "g_pro", "g_his", "g_lm"]
        for i in CategorySets.award18 {
            specs.append(I.place("i_\(i.rawValue)", ["US"], "landmark", "x", feat: false, interests: [i.rawValue])); ids.append("i_\(i.rawValue)")
        }
        let c = try I.catalog(specs)
        let withoutWaterfall = ids.filter { $0 != "i_waterfalls" }.enumerated().map { A.visit($0.element, day: Double($0.offset + 1)) }
        let s = try A.series(Awards.compute(visits: withoutWaterfall, catalog: c, homeCountry: "US"), .curiosity)
        #expect(s.earned.isEmpty && s.next?.progress == Award.Progress(current: 22, target: 23))
        let all = try A.series(Awards.compute(visits: withoutWaterfall + [A.visit("i_waterfalls", day: 40)], catalog: c, homeCountry: "US"), .curiosity)
        #expect(all.earned.map(\.id) == ["curiosity.all"] && all.earned.first?.earnedAt == A.date(40))
        #expect(all.earned.first?.progress == Award.Progress(current: 23, target: 23))
    }

    @Test func theWaterfallsRingFollowsTheGenericInterestRules() throws {
        let c = try waterfalls(3, extra: [I.place("base")])
        let s = Progress.summary(catalog: c, visits: [A.visit("wf001", day: 1)], scope: .global, homeCountry: "US", enabled: Enabled.of())
        let ring = try #require(s.groups.first { $0.group == .waterfalls })
        #expect(ring.total == 3 && ring.visited == 1, "counted whatever is enabled, like the other award interests")
        #expect(s.total == 4)
    }

    // MARK: Real catalog

    @Test func realCatalogWaterfallsAreConsistentWhateverTheData() throws {
        let c = try CatalogDataTests.load()
        let r = Awards.compute(visits: [], catalog: c, homeCountry: "US")
        #expect(r.filter { $0.series == .interest }.count == 18)
        // Whatever the data, a place that carries the tag and a base group behaves as a normal place.
        let tagged = c.places.filter { !$0.retired && $0.interests.contains(.waterfalls) }
        #expect(tagged.allSatisfy { $0.hasKindCategory })
    }

    /// DATA-BOUND (red until the catalog agent adds the tag): every waterfall-subtype place carries the tag, and every tagged
    /// place has subtype waterfall.
    @Test func realCatalogHasWaterfalls() throws {
        let c = try CatalogDataTests.load()
        let tagged = c.places.filter { !$0.retired && $0.interests.contains(.waterfalls) }
        let bySubtype = c.places.filter { !$0.retired && $0.subtype == "waterfall" }
        #expect(bySubtype.count >= 30, "waterfall-subtype places: \(bySubtype.count)")
        let untagged = bySubtype.filter { !$0.interests.contains(.waterfalls) }
        #expect(untagged.isEmpty, "\(untagged.count) waterfall places without the tag, e.g. \(untagged.prefix(3).map(\.id))")
        let wrongType = tagged.filter { $0.subtype != "waterfall" }
        #expect(wrongType.isEmpty, "tagged but not subtype waterfall: \(wrongType.prefix(5).map(\.id))")
        #expect(tagged.count == bySubtype.count && tagged.count <= 600, "tagged \(tagged.count)")
    }

    /// DATA-BOUND: the famous ones must be found, tagged and featured.
    @Test(arguments: [("wd:Q34221", "Niagara Falls"), ("wd:Q43278", "Victoria Falls"), ("wd:Q36332", "Iguazu Falls"),
                      ("wd:Q80299", "Angel Falls"), ("wd:Q214924", "Rhine Falls"), ("wd:Q38519", "Gullfoss"),
                      ("wd:Q210280", "Dettifoss"), ("wd:Q223649", "Tugela Falls"), ("wd:Q672241", "Jog Falls"),
                      ("wd:Q777882", "Seljalandsfoss")])
    func famousWaterfallsAreTaggedAndFeatured(_ row: (String, String)) throws {
        let p = try #require(try CatalogDataTests.load().place(id: row.0), "\(row.1) \(row.0) not found")
        #expect(p.name == row.1 && p.subtype == "waterfall", "\(row.1): \(p.name) \(p.subtype)")
        #expect(p.interests.contains(.waterfalls), "\(row.1) lacks the waterfalls tag")
        #expect(p.isFeatured && p.categories(in: Enabled.of([], hidden: [])) == [.landmarks], "\(row.1) keeps its Landmarks base group")
    }
}
