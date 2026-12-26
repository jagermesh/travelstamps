import Testing
import Foundation
import SQLite3
@testable import RoampassCore

// Owner decision 2026-12-23 (support/BACKLOG.md, option B): base groups and interests are the same thing for the user, "categories",
// and a place may belong to several. The featured threshold (`Place.isFeatured` = `rps_featured`, best RPS >= 7) applies to every
// category alike:
//  - progress (`Progress.summary`) and the award denominators (`Catalog.interestTotals`, `Awards.compute`) count an UNVISITED place
//    only when it is featured, whichever category (base group or interest) brings it in;
//  - a VISITED place that is not featured still counts on both sides (numerator and the denominator of its kinds / groups), exactly
//    like a visited country-only place: a visit never drops out and a ratio never exceeds 100%.
// Unchanged: scope, country-only (RU / UA), umbrellas, retired places, aliases, the Cities layer counted only while enabled.

private typealias I = InterestFixture
private typealias A = AwardFixture

private func visit(_ id: String, day: Double = 1) -> Visit { A.visit(id, day: day) }

private func catalog(_ places: [String], aliases: [String: String] = [:]) throws -> Catalog {
    let a = aliases.isEmpty ? "" : ",\"aliases\":{" + aliases.map { "\"\($0.key)\":\"\($0.value)\"" }.sorted().joined(separator: ",") + "}"
    let profiles = [TestFixtures.usProfile, TestFixtures.chProfile, TestFixtures.frProfile, TestFixtures.aqProfile]
    return try Catalog.decode(from: Data("{\"places\":[\(places.joined(separator: ","))],\"countries\":[\(profiles.joined(separator: ","))]\(a)}".utf8))
}

private func group(_ s: ProgressSummary, _ g: Category) -> GroupProgress? { s.groups.first { $0.group == g } }
private func kind(_ s: ProgressSummary, _ k: PlaceKind) -> KindProgress? { s.kinds.first { $0.kind == k } }

/// Every ratio of the summary stays within 100%.
private func expectNoRatioAbove100(_ s: ProgressSummary, _ note: String = "") {
    #expect(s.visited <= s.total, "overall \(s.visited)/\(s.total) \(note)")
    for k in s.kinds { #expect(k.visited <= k.total, "kind \(k.kind) \(k.visited)/\(k.total) \(note)") }
    for g in s.groups { #expect(g.visited <= g.total, "group \(g.group) \(g.visited)/\(g.total) \(note)") }
}

struct FeaturedCategoriesProgressTests {
    /// US places of every shape. Featured: n_f, l_f, c_f, city_f, rc_f. Not featured: n_nf, l_nf, plain_nf, city_nf, cap_nf, rc_nf.
    /// l_*: landmark with the lighthouses interest; c_f: a castle (historic site) with the castles interest;
    /// city_* / cap_*: no base group, interest only; rc_*: a city carrying only the browsing-layer interest regionalCities.
    private static func shapes() throws -> Catalog {
        try catalog([
            I.place("n_f", ["US"], "national", "national_park"),
            I.place("n_nf", ["US"], "national", "national_park", feat: false),
            I.place("l_f", ["US"], "landmark", "x", interests: ["lighthouses"]),
            I.place("l_nf", ["US"], "landmark", "x", feat: false, interests: ["lighthouses"]),
            I.place("c_f", ["US"], "landmark", "castle", interests: ["castles"]),
            I.place("plain_nf", ["US"], "landmark", "x", feat: false),
            I.place("city_f", ["US"], "landmark", "city", interests: ["cities"]),
            I.place("city_nf", ["US"], "landmark", "city", feat: false, interests: ["cities"]),
            I.place("cap_nf", ["US"], "landmark", "capital", feat: false, interests: ["capitals"]),
            I.place("rc_f", ["US"], "landmark", "city", interests: ["regionalCities"]),
            I.place("rc_nf", ["US"], "landmark", "city", feat: false, interests: ["regionalCities"]),
        ])
    }

    // MARK: Unvisited places

    @Test func anUnvisitedNonFeaturedPlaceCountsNowhereWhateverBringsItIn() throws {
        let s = Progress.summary(catalog: try Self.shapes(), visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        // n_f (national), l_f + c_f + city_f (landmark). Not counted: n_nf, l_nf, plain_nf, city_nf, cap_nf (and both regional cities).
        #expect(s.total == 4 && s.visited == 0 && s.extraVisited == 0)
        #expect(s.kinds == [KindProgress(kind: .national, visited: 0, total: 1), KindProgress(kind: .landmark, visited: 0, total: 3)])
        #expect(s.groups == [GroupProgress(group: .nationalParks, visited: 0, total: 1),
                             GroupProgress(group: .historicSites, visited: 0, total: 1),
                             GroupProgress(group: .landmarks, visited: 0, total: 1),
                             GroupProgress(group: .lighthouses, visited: 0, total: 1),
                             GroupProgress(group: .castles, visited: 0, total: 1),
                             GroupProgress(group: .cities, visited: 0, total: 1)])
    }

    @Test func aNonFeaturedPlaceWithAnInterestNoLongerAddsToTheInterestGroup() throws {
        let c = try catalog([I.place("a", ["US"], "landmark", "x", feat: false, interests: ["castles"])])
        let s = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.total == 0 && s.kinds.isEmpty && s.groups.isEmpty)
    }

    @Test func aFeaturedPlaceOfSeveralCategoriesCountsOnceInTheTotalAndInEachGroup() throws {
        let c = try catalog([I.place("multi", ["US"], "landmark", "castle", interests: ["castles", "mountains", "unesco"])])
        let s = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.total == 1)
        #expect(s.kinds == [KindProgress(kind: .landmark, visited: 0, total: 1)])
        #expect(s.groups.map(\.group) == [.historicSites, .castles, .mountains, .unesco])
        #expect(s.groups.allSatisfy { $0.total == 1 })
    }

    @Test func aFeaturedPlaceWithNoBaseGroupCountsOnlyThroughItsInterest() throws {
        let c = try catalog([I.place("city", ["US"], "landmark", "city", interests: ["cities"]),
                             I.place("airport", ["US"], "landmark", "airport", interests: ["airports"]),
                             I.place("lonely", ["US"], "landmark", "capital")])
        let s = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.total == 2, "the capital with no interest belongs to no category")
        #expect(s.groups.map(\.group) == [.cities, .airports])
        #expect(!s.groups.map(\.group).contains(.landmarks))
    }

    @Test func theCitiesLayerCountsOnlyWhileEnabledAndOnlyFeaturedPlaces() throws {
        let c = try Self.shapes()
        let off = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        let on = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of([.regionalCities]))
        #expect(off.total == 4 && group(off, .regionalCities) == nil)
        #expect(on.total == 5, "rc_f joins; the non-featured rc_nf does not")
        #expect(group(on, .regionalCities) == GroupProgress(group: .regionalCities, visited: 0, total: 1))
        #expect(kind(on, .landmark)?.total == 4)
    }

    @Test func theEnabledInterestsAndHiddenBaseArgumentsStillChangeNothingForTheAwardInterests() throws {
        let c = try Self.shapes()
        let plain = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        let hidden = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of([], hidden: Set(Category.kindDerived)))
        #expect(plain == hidden)
    }

    // MARK: Visited non-featured places

    @Test func aVisitedNonFeaturedBaseGroupPlaceCountsOnBothSides() throws {
        let s = Progress.summary(catalog: try Self.shapes(), visits: [visit("n_nf")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 1 && s.total == 5 && s.extraVisited == 0)
        #expect(kind(s, .national) == KindProgress(kind: .national, visited: 1, total: 2))
        #expect(group(s, .nationalParks) == GroupProgress(group: .nationalParks, visited: 1, total: 2))
        #expect(kind(s, .landmark)?.total == 3, "other kinds are unchanged")
        expectNoRatioAbove100(s)
    }

    @Test func aVisitedNonFeaturedInterestPlaceCountsInItsInterestGroupAndItsBaseGroup() throws {
        let s = Progress.summary(catalog: try Self.shapes(), visits: [visit("l_nf")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 1 && s.total == 5 && s.extraVisited == 0)
        #expect(group(s, .lighthouses) == GroupProgress(group: .lighthouses, visited: 1, total: 2))
        #expect(group(s, .landmarks) == GroupProgress(group: .landmarks, visited: 1, total: 2), "it also belongs to its base group")
        #expect(kind(s, .landmark) == KindProgress(kind: .landmark, visited: 1, total: 4))
        #expect(group(s, .nationalParks)?.total == 1 && group(s, .castles)?.total == 1)
        expectNoRatioAbove100(s)
    }

    @Test func aVisitedNonFeaturedPlaceWithNoBaseGroupCountsInItsInterestAndKindOnly() throws {
        let s = Progress.summary(catalog: try Self.shapes(), visits: [visit("city_nf"), visit("cap_nf")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 2 && s.total == 6 && s.extraVisited == 0)
        #expect(group(s, .cities) == GroupProgress(group: .cities, visited: 1, total: 2))
        #expect(group(s, .capitals) == GroupProgress(group: .capitals, visited: 1, total: 1))
        #expect(group(s, .landmarks)?.visited == 0 && group(s, .landmarks)?.total == 1, "a city is not a landmark")
        #expect(kind(s, .landmark) == KindProgress(kind: .landmark, visited: 2, total: 5))
        expectNoRatioAbove100(s)
    }

    @Test func visitingEveryPlaceOfEveryShapeGivesExactlyOneHundredPercentOfTheCountedOnes() throws {
        let c = try Self.shapes()
        let all = c.places.map(\.id).enumerated().map { visit($0.element, day: Double($0.offset + 1)) }
        let s = Progress.summary(catalog: c, visits: all, scope: .global, homeCountry: "US", enabled: Enabled.of())
        // Eleven places, the two regional cities carry only the disabled layer: nine counted, both of those extra.
        #expect(s.visited == 9 && s.total == 9 && s.extraVisited == 2)
        for k in s.kinds { #expect(k.visited == k.total, "kind \(k.kind)") }
        for g in s.groups { #expect(g.visited == g.total, "group \(g.group)") }
        let layer = Progress.summary(catalog: c, visits: all, scope: .global, homeCountry: "US", enabled: Enabled.of([.regionalCities]))
        #expect(layer.visited == 11 && layer.total == 11 && layer.extraVisited == 0)
        expectNoRatioAbove100(layer)
    }

    @Test func aVisitedFeaturedPlaceCountsOnceAndAddsNothingToTheDenominator() throws {
        let c = try Self.shapes()
        let base = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        let s = Progress.summary(catalog: c, visits: [visit("l_f"), visit("l_f", day: 2)], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.total == base.total && s.visited == 1)
        #expect(group(s, .lighthouses) == GroupProgress(group: .lighthouses, visited: 1, total: 1))
    }

    @Test func aVisitedNonFeaturedPlaceOfTheCitiesLayerCountsOnlyWhileTheLayerIsEnabled() throws {
        let c = try Self.shapes()
        let off = Progress.summary(catalog: c, visits: [visit("rc_nf")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(off.visited == 0 && off.total == 4 && off.extraVisited == 1, "in no category while the layer is off: an extra visit")
        let on = Progress.summary(catalog: c, visits: [visit("rc_nf")], scope: .global, homeCountry: "US", enabled: Enabled.of([.regionalCities]))
        #expect(on.visited == 1 && on.total == 6 && on.extraVisited == 0, "rc_f and the visited rc_nf")
        #expect(group(on, .regionalCities) == GroupProgress(group: .regionalCities, visited: 1, total: 2))
    }

    @Test func aVisitedPlaceOutsideTheHomeScopeCountsNowhere() throws {
        let c = try catalog([I.place("us_f", ["US"], "national", "x"), I.place("ch_nf", ["CH"], "landmark", "x", feat: false)])
        let s = Progress.summary(catalog: c, visits: [visit("ch_nf")], scope: .home, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 0 && s.total == 1 && s.extraVisited == 0)
        let global = Progress.summary(catalog: c, visits: [visit("ch_nf")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(global.visited == 1 && global.total == 2)
    }

    @Test func aVisitedNonFeaturedPlaceInANonRussianHomeCountryCountsAtHomeAndInGlobal() throws {
        let c = try catalog([I.place("ch_f", ["CH"], "national", "x"), I.place("ch_nf", ["CH"], "landmark", "x", feat: false, interests: ["castles"]),
                             I.place("ch_nf2", ["CH"], "landmark", "x", feat: false), I.place("us_f", ["US"], "national", "x")])
        let home = Progress.summary(catalog: c, visits: [visit("ch_nf")], scope: .home, homeCountry: "CH", enabled: Enabled.of())
        #expect(home.visited == 1 && home.total == 2 && home.extraVisited == 0, "ch_f and the visited ch_nf; ch_nf2 is out")
        #expect(group(home, .castles) == GroupProgress(group: .castles, visited: 1, total: 1))
        let global = Progress.summary(catalog: c, visits: [visit("ch_nf")], scope: .global, homeCountry: "CH", enabled: Enabled.of())
        #expect(global.visited == 1 && global.total == 3, "ch_f, us_f and the visited ch_nf")
        let none = Progress.summary(catalog: c, visits: [], scope: .home, homeCountry: "CH", enabled: Enabled.of())
        #expect(none.total == 1)
    }

    @Test func theMirroredBaseGroupMappingOfTheRealDataTestsEqualsCore() throws {
        // FeaturedCategoriesRealDataTests derives categories from the tables with its own copy of the subtype mapping; this pins the copy to Core.
        let historic = ["historic_town", "archaeological_site", "historical_park", "historical_monument", "castle", "temple", "mosque", "cathedral", "basilica", "gate"]
        let other = ["tower", "x", "City", "Capital", "Airport", "museum", "world_heritage", ""]
        let noBase = ["city", "capital", "airport"]
        var specs: [(String, String, String)] = []
        for k in ["national", "regional", "protected"] { for s in historic + other + noBase { specs.append((k, s, "\(k)_\(s)")) } }
        for s in historic + other + noBase { specs.append(("landmark", s, "landmark_\(s)")) }
        let c = try catalog(specs.map { I.place($0.2, ["US"], $0.0, $0.1) })
        for (k, s, id) in specs {
            let p = try #require(c.place(id: id))
            let r = TableRow(id: id, kind: k, subtype: s)
            #expect(r.hasKindCategory == p.hasKindCategory, "\(k)/\(s) hasBaseGroup")
            if p.hasKindCategory { #expect(r.baseGroup == p.kindCategory!.rawValue, "\(k)/\(s): \(r.baseGroup) vs \(String(describing: p.kindCategory))") }
        }
    }

    @Test func aRetiredOrUnknownVisitedPlaceCountsNowhere() throws {
        let c = try catalog([I.place("a", ["US"], "national", "x"),
                             I.place("gone", ["US"], "landmark", "x", feat: false, interests: ["castles"], retired: true)])
        let s = Progress.summary(catalog: c, visits: [visit("gone"), visit("nope")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 0 && s.total == 1 && s.extraVisited == 0)
        #expect(group(s, .castles) == nil)
    }

    // MARK: Country-only places (RU)

    @Test func globalKeepsAVisitedNonFeaturedCountryOnlyPlaceOnBothSidesOnce() throws {
        let c = try catalog([I.place("us_f", ["US"], "national", "x"),
                             I.place("ru_f", ["RU"], "landmark", "x"),
                             I.place("ru_nf", ["RU"], "landmark", "x", feat: false),
                             I.place("ru_castle_nf", ["RU"], "landmark", "castle", feat: false, interests: ["castles"])])
        let none = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(none.total == 1, "no Russian place is listed in Global")
        let s = Progress.summary(catalog: c, visits: [visit("ru_nf"), visit("ru_castle_nf")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 2 && s.total == 3 && s.extraVisited == 0)
        #expect(kind(s, .landmark) == KindProgress(kind: .landmark, visited: 2, total: 2))
        #expect(group(s, .castles) == GroupProgress(group: .castles, visited: 1, total: 1))
        #expect(group(s, .historicSites) == GroupProgress(group: .historicSites, visited: 1, total: 1))
        expectNoRatioAbove100(s)
    }

    @Test func atHomeInRussiaOnlyFeaturedPlacesCountAndAVisitedNonFeaturedOneIsNotCountedTwice() throws {
        let c = try catalog([I.place("ru_f", ["RU"], "landmark", "x"),
                             I.place("ru_nf", ["RU"], "landmark", "x", feat: false),
                             I.place("ru_castle_nf", ["RU"], "landmark", "castle", feat: false, interests: ["castles"])])
        let none = Progress.summary(catalog: c, visits: [], scope: .home, homeCountry: "RU", enabled: Enabled.of())
        #expect(none.total == 1 && none.visited == 0)
        let s = Progress.summary(catalog: c, visits: [visit("ru_nf"), visit("ru_f")], scope: .home, homeCountry: "RU", enabled: Enabled.of())
        #expect(s.visited == 2 && s.total == 2 && s.extraVisited == 0)
        #expect(group(s, .castles) == nil)
    }

    @Test func aFeaturedCountryOnlyPlaceStaysOutOfGlobalWhenUnvisitedAndIsCountedWhenVisited() throws {
        let c = try catalog([I.place("ru_f", ["RU"], "landmark", "x", interests: ["lighthouses"])])
        #expect(Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of()).total == 0)
        let s = Progress.summary(catalog: c, visits: [visit("ru_f")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 1 && s.total == 1)
        #expect(group(s, .lighthouses) == GroupProgress(group: .lighthouses, visited: 1, total: 1))
    }

    // MARK: Umbrellas and aliases

    @Test func aVisitedNonFeaturedUmbrellaCountsAndAnUnvisitedOneIsAbsent() throws {
        typealias U = UmbrellaFixture
        let rows = [U.row("wd:um", "Alpha Umbrella", ["DE"], pop: 100, umbrella: "true", featured: false),
                    U.row("wd:part", "Alpha Part", ["DE"], pop: 50),
                    U.row("wd:nat", "Alpha Park", ["DE"], pop: 30, kind: "national", interests: [])]
        let c = try U.catalog(rows)
        let none = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "DE", enabled: Enabled.of())
        #expect(none.total == 2 && group(none, .unesco)?.total == 1)
        let s = Progress.summary(catalog: c, visits: [U.visit("wd:um")], scope: .global, homeCountry: "DE", enabled: Enabled.of())
        #expect(s.visited == 1 && s.total == 3 && s.extraVisited == 0)
        #expect(group(s, .unesco) == GroupProgress(group: .unesco, visited: 1, total: 2))
        #expect(kind(s, .landmark) == KindProgress(kind: .landmark, visited: 1, total: 2))
        expectNoRatioAbove100(s)
    }

    @Test func aVisitUnderAnAliasOfANonFeaturedPlaceCountsTheKeptPlaceOnceOnBothSides() throws {
        let c = try catalog([I.place("kept", ["US"], "landmark", "x", feat: false, interests: ["castles"]), I.place("n1", ["US"], "national", "x")],
                            aliases: ["old": "kept"])
        let viaAlias = Progress.summary(catalog: c, visits: [visit("old")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(viaAlias.visited == 1 && viaAlias.total == 2 && viaAlias.extraVisited == 0)
        #expect(group(viaAlias, .castles) == GroupProgress(group: .castles, visited: 1, total: 1))
        let both = Progress.summary(catalog: c, visits: [visit("old"), visit("kept", day: 2)], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(both == viaAlias, "the alias and the kept id are one place")
        let unvisited = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(unvisited.total == 1)
    }

    // MARK: Award denominators

    private static func castles() throws -> Catalog {
        try catalog([I.place("f1", ["US"], "landmark", "x", interests: ["castles"]),
                     I.place("f2", ["US"], "landmark", "x", interests: ["castles"]),
                     I.place("f3", ["US"], "landmark", "x", interests: ["castles", "mountains"]),
                     I.place("u1", ["US"], "landmark", "x", feat: false, interests: ["castles"]),
                     I.place("u2", ["US"], "landmark", "x", feat: false, interests: ["castles", "mountains"]),
                     I.place("gone", ["US"], "landmark", "x", feat: false, interests: ["castles"], retired: true),
                     I.place("ru_u", ["RU"], "landmark", "x", feat: false, interests: ["castles"])],
                    aliases: ["u1_old": "u1"])
    }

    @Test func theInterestTotalCountsOnlyFeaturedPlacesUntilANonFeaturedOneIsVisited() throws {
        let c = try Self.castles()
        #expect(c.interestTotals()[.castles] == 3)
        #expect(c.interestTotals()[.mountains] == 1, "f3 only")
        #expect(c.interestTotals(visitedIDs: ["f1"])[.castles] == 3, "visiting a featured place changes nothing")
        #expect(c.interestTotals(visitedIDs: ["u1"])[.castles] == 4)
        #expect(c.interestTotals(visitedIDs: ["u1"])[.mountains] == 1)
        #expect(c.interestTotals(visitedIDs: ["u2"])[.castles] == 4 && c.interestTotals(visitedIDs: ["u2"])[.mountains] == 2, "every interest of the place")
    }

    @Test func theInterestTotalAddsAVisitedNonFeaturedPlaceOnceEvenThroughItsAlias() throws {
        let c = try Self.castles()
        #expect(c.interestTotals(visitedIDs: ["u1_old"])[.castles] == 4)
        #expect(c.interestTotals(visitedIDs: ["u1_old", "u1"])[.castles] == 4)
        #expect(c.interestTotals(visitedIDs: ["u1", "u2"])[.castles] == 5)
    }

    @Test func theInterestTotalIgnoresRetiredAndUnknownVisitedPlacesAndKeepsCountryOnlyOnesOnlyWhenVisited() throws {
        let c = try Self.castles()
        #expect(c.interestTotals(visitedIDs: ["gone", "nope"])[.castles] == 3)
        #expect(c.interestTotals(visitedIDs: ["ru_u"])[.castles] == 4, "the worldwide totals never hid country-only places; a visit adds it")
    }

    @Test func theInterestTotalIsStableAcrossRepeatedCalls() throws {
        let c = try Self.castles()
        let first = c.interestTotals(visitedIDs: ["u1"])
        _ = c.interestTotals(visitedIDs: ["u1", "u2"])
        let plain = c.interestTotals()
        #expect(plain[.castles] == 3 && plain[.mountains] == 1, "a visit set never leaks into the cached catalog-wide totals")
        #expect(CategorySets.stored.filter { $0 != .castles && $0 != .mountains }.allSatisfy { (plain[$0] ?? 0) == 0 })
        #expect(c.interestTotals(visitedIDs: ["u1"]) == first)
    }

    @Test func theCompletionMedalNeedsOnlyTheFeaturedPlacesOfTheInterest() throws {
        let c = try Self.castles()
        let r = Awards.compute(visits: [visit("f1", day: 1), visit("f2", day: 2), visit("f3", day: 3)], catalog: c, homeCountry: "US")
        let s = try #require(r.first { $0.interest == .castles })
        #expect(s.earned.map(\.id) == ["interest.castles.1", "interest.castles.all"], "3 featured castles are all of them")
        #expect(s.earned.last?.earnedAt == A.date(3) && s.next == nil)
    }

    @Test func aVisitedNonFeaturedPlaceJoinsTheTotalSoCompletionNeedsIt() throws {
        let c = try Self.castles()
        let three = Awards.compute(visits: [visit("f1", day: 1), visit("f2", day: 2), visit("f3", day: 3), visit("u1", day: 4)], catalog: c, homeCountry: "US")
        let s = try #require(three.first { $0.interest == .castles })
        #expect(s.earned.map(\.id) == ["interest.castles.1", "interest.castles.all"])
        #expect(s.earned.last?.progress == Award.Progress(current: 4, target: 4), "the visited non-featured place is in the total")
        #expect(s.earned.last?.earnedAt == A.date(4))
        let only = Awards.compute(visits: [visit("u1", day: 1)], catalog: c, homeCountry: "US")
        let o = try #require(only.first { $0.interest == .castles })
        #expect(o.earned.map(\.id) == ["interest.castles.1"])
        #expect(o.next?.id == "interest.castles.all" && o.next?.progress == Award.Progress(current: 1, target: 4))
    }

    @Test func noLockedMedalOfAnInterestEverShowsMoreThanTheTotal() throws {
        let c = try Self.castles()
        let r = Awards.compute(visits: [visit("u1", day: 1), visit("u2", day: 2), visit("ru_u", day: 3)], catalog: c, homeCountry: "US")
        for s in r where s.series == .interest {
            for a in s.earned + (s.next.map { [$0] } ?? []) { #expect(a.progress.current <= a.progress.target, "\(a.id)") }
        }
        let castles = try #require(r.first { $0.interest == .castles })
        // 3 featured castles + 3 visited non-featured ones (u1, u2 and the Russian one) = 6; three visited so far.
        #expect(castles.earned.map(\.id) == ["interest.castles.1"])
        #expect(castles.next?.id == "interest.castles.5" && castles.next?.progress == Award.Progress(current: 3, target: 5))
    }

    @Test func anInterestWithOnlyNonFeaturedPlacesHasNoSeriesUntilOneIsVisited() throws {
        let c = try catalog([I.place("a", ["US"], "landmark", "x", feat: false, interests: ["lakes"]), I.place("n1", ["US"], "national", "x")])
        let none = try #require(Awards.compute(visits: [], catalog: c, homeCountry: "US").first { $0.interest == .lakes })
        #expect(none.earned.isEmpty && none.next == nil, "no featured lake: no medal to go for")
        let done = try #require(Awards.compute(visits: [visit("a")], catalog: c, homeCountry: "US").first { $0.interest == .lakes })
        #expect(done.earned.map(\.id) == ["interest.lakes.all"] && done.next == nil)
    }
}

// MARK: - Bundled data: totals derived independently from the database tables

private struct SQLFail: Error { let message: String }

private func rows(_ sql: String, _ row: (OpaquePointer) -> Void) throws {
    var db: OpaquePointer?
    guard sqlite3_open_v2("file:\(BundledRpsCatalog.url.path)?mode=ro&immutable=1", &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI, nil) == SQLITE_OK else {
        throw SQLFail(message: "open")
    }
    defer { sqlite3_close(db) }
    var stmt: OpaquePointer?
    guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let s = stmt else { throw SQLFail(message: String(cString: sqlite3_errmsg(db))) }
    defer { sqlite3_finalize(s) }
    while sqlite3_step(s) == SQLITE_ROW { row(s) }
}

private func str(_ s: OpaquePointer, _ i: Int32) -> String { sqlite3_column_text(s, i).map { String(cString: $0) } ?? "" }

/// One place as the tables describe it (no Core model involved).
private struct TableRow {
    let id: String, kind: String, subtype: String
    var countries: [String] = [], interests: [String] = []
    var best: Double? = nil
    var retired = false, umbrella = false, countryOnly = false

    var featured: Bool { (best ?? -1) >= 7.0 }
    /// Country-only: the catalog flag, or Russia (owner decision 2026-12-15).
    var hiddenInGlobal: Bool { countryOnly || countries.contains("RU") }
    var hasKindCategory: Bool { !(kind == "landmark" && ["city", "capital", "airport"].contains(subtype)) }
    var baseGroup: String {
        switch kind {
        case "national": return "nationalParks"
        case "regional": return "stateAndRegionalParks"
        case "protected": return "natureReserves"
        default:
            return ["historic_town", "archaeological_site", "historical_park", "historical_monument", "castle", "temple", "mosque",
                    "cathedral", "basilica", "gate"].contains(subtype) ? "historicSites" : "landmarks"
        }
    }
    /// The categories of the place for progress with the Cities layer off: the base group (when it has one) and the award interests.
    var categories: [String] { (hasKindCategory ? [baseGroup] : []) + interests.filter { $0 != "regionalCities" } }
}

private func loadRows() throws -> [TableRow] {
    var byID: [String: TableRow] = [:]
    try rows("SELECT id, kind, subtype, COALESCE(retired,0), COALESCE(umbrella,0), COALESCE(country_only,0) FROM places") { s in
        var r = TableRow(id: str(s, 0), kind: str(s, 1), subtype: str(s, 2))
        r.retired = sqlite3_column_int(s, 3) != 0; r.umbrella = sqlite3_column_int(s, 4) != 0; r.countryOnly = sqlite3_column_int(s, 5) != 0
        byID[r.id] = r
    }
    try rows("SELECT place_id, country FROM place_country") { s in byID[str(s, 0)]?.countries.append(str(s, 1)) }
    try rows("SELECT place_id, interest FROM place_interest") { s in byID[str(s, 0)]?.interests.append(str(s, 1)) }
    try rows("SELECT place_id, MAX(score) FROM rps GROUP BY place_id") { s in byID[str(s, 0)]?.best = sqlite3_column_double(s, 1) }
    return byID.values.sorted { $0.id < $1.id }
}

struct FeaturedCategoriesRealDataTests {
    private static let awardInterests = Set(CategorySets.award18.map(\.rawValue))

    private func visit(_ id: String, _ n: Int) -> Visit { A.visit(id, day: Double(n)) }

    @Test func theGlobalDenominatorIsTheFeaturedPlacesOfAnyCategoryDerivedFromTheTables() throws {
        let catalog = try BundledRpsCatalog.load()
        let all = try loadRows()
        let counted = all.filter { !$0.retired && !$0.umbrella && !$0.hiddenInGlobal && $0.featured && !$0.categories.isEmpty }
        #expect(counted.count > 1000)
        let s = Progress.summary(catalog: catalog, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.total == counted.count, "total \(s.total) vs \(counted.count)")
        #expect(s.visited == 0 && s.extraVisited == 0)
        // Per kind.
        for k in PlaceKind.allCases {
            let expected = counted.filter { $0.kind == k.rawValue }.count
            #expect((kind(s, k)?.total ?? 0) == expected, "kind \(k): \(kind(s, k)?.total ?? 0) vs \(expected)")
        }
        // Per group (base groups and interests alike).
        for g in Category.awarded {
            let expected = counted.filter { $0.categories.contains(g.rawValue) }.count
            #expect((group(s, g)?.total ?? 0) == expected, "group \(g): \(group(s, g)?.total ?? 0) vs \(expected)")
        }
        #expect(group(s, .regionalCities) == nil, "the Cities layer is off")
        // The category totals sum to at least the place total (a place may sit in several).
        #expect(s.groups.reduce(0) { $0 + $1.total } >= s.total)
    }

    @Test func noUnvisitedNonFeaturedPlaceIsInTheDenominatorEvenWithAnAwardInterest() throws {
        let all = try loadRows()
        // Premise: the data has non-featured places with an award interest (they were counted before this change).
        let throughInterest = all.filter { !$0.retired && !$0.umbrella && !$0.hiddenInGlobal && !$0.featured && $0.interests.contains { Self.awardInterests.contains($0) } }
        #expect(throughInterest.count > 100, "premise: \(throughInterest.count)")
        let s = Progress.summary(catalog: try BundledRpsCatalog.load(), visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        let counted = all.filter { !$0.retired && !$0.umbrella && !$0.hiddenInGlobal && !$0.categories.isEmpty }
        #expect(s.total == counted.filter(\.featured).count)
        #expect(s.total < counted.count, "the non-featured places are out")
    }

    @Test func visitedNonFeaturedPlacesOfEveryShapeJoinBothSidesOnTheRealData() throws {
        let catalog = try BundledRpsCatalog.load()
        let all = try loadRows()
        let base = Progress.summary(catalog: catalog, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        let candidates = all.filter { !$0.retired && !$0.umbrella && !$0.hiddenInGlobal && !$0.featured && !$0.categories.isEmpty }
        // One of each shape, the first by id: a base group only, a base group and an interest, an interest and no base group.
        let baseOnly = try #require(candidates.first { $0.hasKindCategory && $0.interests.isEmpty })
        let both = try #require(candidates.first { $0.hasKindCategory && $0.interests.contains { Self.awardInterests.contains($0) } })
        let interestOnly = try #require(candidates.first { !$0.hasKindCategory })
        let picked = [baseOnly, both, interestOnly]
        let s = Progress.summary(catalog: catalog, visits: picked.enumerated().map { visit($0.element.id, $0.offset + 1) },
                                 scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 3 && s.total == base.total + 3 && s.extraVisited == 0)
        for k in PlaceKind.allCases {
            let n = picked.filter { $0.kind == k.rawValue }.count
            #expect((kind(s, k)?.visited ?? 0) == n && (kind(s, k)?.total ?? 0) == (kind(base, k)?.total ?? 0) + n, "kind \(k)")
        }
        for g in Category.awarded {
            let n = picked.filter { $0.categories.contains(g.rawValue) }.count
            #expect((group(s, g)?.visited ?? 0) == n && (group(s, g)?.total ?? 0) == (group(base, g)?.total ?? 0) + n, "group \(g)")
        }
        expectNoRatioAbove100(s)
    }

    @Test func visitingEverythingTheDatabaseCountsNeverExceedsOneHundredPercent() throws {
        let catalog = try BundledRpsCatalog.load()
        let all = try loadRows()
        // A mixed sample: every 7th active place, whatever its flag (country-only and umbrella ones included).
        let sample = all.filter { !$0.retired }.enumerated().filter { $0.offset % 7 == 0 }.map(\.element)
        let sampleIDs = Set(sample.map(\.id))
        let s = Progress.summary(catalog: catalog, visits: sample.enumerated().map { visit($0.element.id, $0.offset % 300 + 1) },
                                 scope: .global, homeCountry: "US", enabled: Enabled.of())
        expectNoRatioAbove100(s)
        // Independent expectation: counted = featured and listed in Global, or visited and in any category.
        let expected = all.filter { r in
            guard !r.retired, !r.categories.isEmpty else { return false }
            if sampleIDs.contains(r.id) { return true }
            return !r.umbrella && !r.hiddenInGlobal && r.featured
        }.count
        #expect(s.total == expected, "total \(s.total) vs \(expected)")
        #expect(s.visited == sample.filter { !$0.categories.isEmpty }.count)
    }

    @Test func theAwardTotalsPerInterestAreTheFeaturedPlacesOfTheInterestFromTheTables() throws {
        let catalog = try BundledRpsCatalog.load()
        let all = try loadRows()
        let totals = catalog.interestTotals()
        for i in CategorySets.award18 {
            let expected = all.filter { !$0.retired && !$0.umbrella && $0.featured && $0.interests.contains(i.rawValue) }.count
            #expect((totals[i] ?? 0) == expected, "\(i): \(totals[i] ?? 0) vs \(expected)")
        }
        // A visited non-featured place of an interest adds exactly one to each of its interests.
        let nf = try #require(all.first { !$0.retired && !$0.umbrella && !$0.featured && $0.interests.filter { Self.awardInterests.contains($0) }.count >= 1 })
        let with = catalog.interestTotals(visitedIDs: [nf.id])
        for i in CategorySets.award18 {
            let plus = nf.interests.contains(i.rawValue) ? 1 : 0
            #expect((with[i] ?? 0) == (totals[i] ?? 0) + plus, "\(i)")
        }
    }
}
