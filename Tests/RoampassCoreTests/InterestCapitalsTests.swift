import Testing
import Foundation
@testable import RoampassCore

/// The sixth interest: capital cities.
struct InterestCapitalsTests {
    typealias I = InterestFixture
    typealias A = AwardFixture

    @Test func capitalsFollowsCavesAndPrecedesCities() {
        #expect(CategorySets.stored[4...6] == [.caves, .capitals, .cities])
        #expect(Category.capitals.rawValue == "capitals")
        #expect(Category.allCases[9...11] == [.caves, .capitals, .cities])
        #expect(Category.capitals.rawValue == "capitals")
        #expect(!Category.capitals.isKindDerived)
        #expect(Category.ordered(Enabled.of([.capitals, .caves])) == Category.kindDerived + [.caves, .capitals])
        #expect(Category.ordered(Enabled.of(Set(CategorySets.stored))) == Category.allCases)
    }

    @Test func capitalPlaceDecodesItsInterest() throws {
        #expect(try I.single(I.place("a", ["FR"], "landmark", "capital", feat: false, interest: "capitals")).interests == [.capitals])
    }

    /// kp: plain capital (not featured); wh: capital that is also a World Heritage place (featured);
    /// pop: featured capital that is not World Heritage.
    private func catalog() throws -> Catalog {
        try I.catalog([
            I.place("kp", ["FR"], "landmark", "capital", feat: false, interest: "capitals"),
            I.place("wh", ["BR"], "landmark", "castle", feat: true, interest: "capitals"),
            I.place("pop", ["JP"], "landmark", "capital", feat: true, interest: "capitals"),
            I.place("other", ["US"], "landmark", "tower"),
        ])
    }

    private func ids(_ c: Catalog, _ g: Category, interests: Set<Category>, hidden: Set<Category> = [], featuredOnly: Bool = true) -> [String] {
        I.ids(c.places(in: .global, homeCountry: "US", group: g, query: "", featuredOnly: featuredOnly, enabled: Enabled.of(interests, hidden: hidden)))
    }

    @Test func enabledCapitalsAddAMembershipAndKeepTheBaseGroup() throws {
        let c = try catalog()
        #expect(ids(c, .capitals, interests: [.capitals]) == ["pop", "wh"], "featured-only: kp is not featured")
        #expect(ids(c, .capitals, interests: [.capitals], featuredOnly: false) == ["kp", "pop", "wh"])
        #expect(ids(c, .historicSites, interests: [.capitals]) == ["wh"])          // Brasilia: in BOTH lists
        #expect(Set(ids(c, .landmarks, interests: [.capitals])) == ["other"], "a capital has no base group")
        let wh = try #require(c.place(id: "wh"))
        #expect(wh.kindCategory == .historicSites)
        #expect(wh.primaryCategory(enabled: Enabled.of([.capitals])) == .capitals)
        #expect(wh.categories(in: Enabled.of([.capitals], hidden: [])) == [.historicSites, .capitals])
    }

    @Test func brasiliaLikeCapitalFollowsWhichGroupsAreShown() throws {
        let c = try catalog()
        // Both shown: in both lists. Only capitals (UNESCO hidden): only capitals. Only UNESCO: only UNESCO.
        #expect(ids(c, .historicSites, interests: [.capitals]) == ["wh"])
        #expect(ids(c, .capitals, interests: [.capitals]).contains("wh"))
        #expect(ids(c, .historicSites, interests: [.capitals], hidden: [.historicSites]).isEmpty)
        #expect(ids(c, .capitals, interests: [.capitals], hidden: [.historicSites]).contains("wh"))
        #expect(ids(c, .historicSites, interests: []) == ["wh"])
        #expect(ids(c, .capitals, interests: []).isEmpty)
    }

    @Test func disabledCapitalsStayInTheirBaseGroupOrAreHidden() throws {
        let c = try catalog()
        #expect(ids(c, .capitals, interests: []).isEmpty)
        #expect(ids(c, .historicSites, interests: []) == ["wh"])        // Brasilia-like: base group, featured
        #expect(Set(ids(c, .landmarks, interests: [])) == ["other"], "a featured capital is not under Landmarks")
        #expect(!ids(c, .landmarks, interests: []).contains("kp"))      // not featured, interest off: hidden
        let hiddenWH = ids(c, .historicSites, interests: [], hidden: [.historicSites])
        #expect(hiddenWH.isEmpty)
        // Enabled capitals show even if the base group is hidden.
        #expect(ids(c, .capitals, interests: [.capitals], hidden: [.historicSites, .landmarks], featuredOnly: false) == ["kp", "pop", "wh"])
    }

    @Test func progressCountsCapitalsWhetherOrNotEnabled() throws {
        let c = try catalog()
        let visits = ["kp", "wh"].map { A.visit($0, day: 1) }
        let off = Progress.summary(catalog: c, visits: visits, scope: .global, homeCountry: "US", enabled: Enabled.of([]))
        let on = Progress.summary(catalog: c, visits: visits, scope: .global, homeCountry: "US", enabled: Enabled.of([.capitals]))
        #expect(off == on)
        let cap = try #require(on.groups.first { $0.group == .capitals })
        #expect(cap.visited == 2 && cap.total == 3)
        #expect(on.groups.last?.group == .capitals)
        #expect(on.extraVisited == 0)
        // wh is counted in worldHeritage and in capitals, but once overall: group sums exceed the overall figures.
        #expect(on.groups.reduce(0) { $0 + $1.total } > on.total)
        #expect(on.groups.reduce(0) { $0 + $1.visited } > on.visited)
        #expect(on.groups.first { $0.group == .historicSites }?.visited == 1)
    }

    // MARK: Awards and journal

    private func capitalsCatalog(_ n: Int) throws -> Catalog {
        try I.catalog((1...n).map { I.place(String(format: "cap%03d", $0), ["FR"], "landmark", "capital",
                                              feat: true, interest: "capitals") } + [I.place("n1")])
    }

    private func visits(_ n: Int) -> [Visit] { (1...n).map { A.visit(String(format: "cap%03d", $0), day: Double($0)) } }

    @Test func capitalsSeriesFollowsTheSameThresholds() throws {
        let c = try capitalsCatalog(30)
        let r = Awards.compute(visits: visits(7), catalog: c, homeCountry: "US")
        let s = try #require(r.interest(.capitals))
        #expect(s.interest == .capitals)
        #expect(s.earned.map(\.id) == ["interest.capitals.1", "interest.capitals.5"])
        #expect(s.earned.map(\.earnedAt) == [A.date(1), A.date(5)])
        #expect(s.next?.id == "interest.capitals.10")
        #expect(s.next?.progress.current == 7 && s.next?.progress.target == 10)
    }

    @Test func firstCapitalEarnsTheFirstMedalAndEmptyVisitsPointAtIt() throws {
        let c = try capitalsCatalog(3)
        let empty = try #require(Awards.compute(visits: [], catalog: c, homeCountry: "US").interest(.capitals))
        #expect(empty.earned.isEmpty && empty.next?.id == "interest.capitals.1" && empty.next?.progress.current == 0)
        let one = try #require(Awards.compute(visits: visits(1), catalog: c, homeCountry: "US").interest(.capitals))
        #expect(one.earned.map(\.id) == ["interest.capitals.1"])
    }

    @Test func capitalsSeriesIsAlwaysThereAfterTheEarlierInterests() throws {
        let c = try capitalsCatalog(3)
        let off = Awards.compute(visits: visits(2), catalog: c, homeCountry: "US")
        let on = Awards.compute(visits: visits(2), catalog: c, homeCountry: "US")
        #expect(A.snapshot(off) == A.snapshot(on))
        let order = off.filter { $0.series == .interest }.compactMap(\.interest)
        #expect(order == CategorySets.award18)
        #expect(try #require(order.firstIndex(of: .capitals)) > (try #require(order.firstIndex(of: .lighthouses))))
        #expect(off.interest(.capitals)?.earned.map(\.id) == ["interest.capitals.1"])
    }

    @Test func journalHasCapitalsAwardEventsWhetherOrNotEnabled() throws {
        let c = try capitalsCatalog(6)
        func labels(_ i: Set<Category>) -> Set<String> {
            Set(ActivityJournal.build(visits: visits(6), catalog: c, homeCountry: "US").map { e -> String in
                switch e.kind {
                case .visited(let id): return "visited:\(id)"
                case .newCountry(let code): return "country:\(code)"
                case .award(let id): return "award:\(id)"
                case .checkedIn(let id): return "checkin:\(id)"
                case .tip(let id): return "tip:\(id)"
                }
            })
        }
        #expect(labels([.capitals]).isSuperset(of: ["award:interest.capitals.1", "award:interest.capitals.5"]))
        #expect(labels([]) == labels([.capitals]))
    }

    // MARK: Real catalog (red until the catalog agent tags the capitals)

    private func tagged(_ c: Catalog) -> [Place] { c.places.filter { !$0.retired && $0.interests.contains(.capitals) } }

    @Test func realCatalogHasAboutTwoHundredCapitals() throws {
        let t = tagged(try CatalogDataTests.load())
        #expect((150...230).contains(t.count), "tagged capitals: \(t.count)")
    }

    @Test func everyTaggedCapitalIsALandmarkWithACountry() throws {
        let t = tagged(try CatalogDataTests.load())
        try #require(!t.isEmpty, "no capitals tagged yet")
        let notLandmark = t.filter { $0.kind != .landmark }.map(\.id)
        #expect(notLandmark.isEmpty, "tagged capitals that are not landmarks: \(notLandmark.prefix(10))")
        let noCountry = t.filter { $0.countryCodes.isEmpty }.map(\.id)
        #expect(noCountry.isEmpty, "tagged capitals without a country: \(noCountry.prefix(10))")
        let capitalSubtype = t.filter { $0.subtype == "capital" }.count
        #expect(capitalSubtype * 10 >= t.count * 7, "capital subtype: \(capitalSubtype) of \(t.count); the rest must be existing places")
    }

    @Test func capitalsPerCountryAreOneExceptAFewMultiCapitalCountries() throws {
        let t = tagged(try CatalogDataTests.load())
        try #require(!t.isEmpty, "no capitals tagged yet")
        var perCountry: [String: Int] = [:]
        for p in t { if let code = p.countryCodes.first { perCountry[code, default: 0] += 1 } }
        // Documented multi-capital countries, e.g. South Africa, Bolivia, Eswatini, Malaysia, Netherlands.
        let multi = perCountry.filter { $0.value > 1 }
        #expect(multi.count <= 10, "countries with several capitals: \(multi)")
        #expect(multi.allSatisfy { $0.value <= 3 }, "more than three capitals: \(multi)")
    }

    @Test(arguments: [("wd:Q61", "Washington, D.C."), ("wd:Q90", "Paris"), ("wd:Q1490", "Tokyo"),
                      ("wd:Q2844", "Brasilia"), ("wd:Q3114", "Canberra")])
    func famousCapitalsAreTagged(_ pair: (String, String)) throws {
        let c = try CatalogDataTests.load()
        let p = try #require(c.place(id: pair.0), "\(pair.1) (\(pair.0)) missing")
        #expect(p.interests.contains(.capitals), "\(pair.1) is not tagged as a capital")
        #expect(!p.retired)
    }
}
