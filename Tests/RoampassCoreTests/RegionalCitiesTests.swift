import Testing
import Foundation
@testable import RoampassCore

// The new interest `regionalCities` (UI title "Cities", default OFF): a BROWSING layer only. It is listed and ringed when its
// group is enabled, and it creates no awards and no Curiosity group.
//
// Assumed Core API (names are my pick):
//   Interest.regionalCities                       last case of Interest.allCases (raw value "regionalCities")
//   PlaceGroup.regionalCities                     last case of PlaceGroup.allCases (raw value "regionalCities")
//   Interest.awardInterests: [Interest]           allCases without regionalCities (the 15 interests with award series)
//   PlaceGroup.curiosityGroups: [PlaceGroup]      the 5 base groups + the award interests' groups (22)
// Behaviour pinned:
//   * listing/rings follow the enabled set exactly like other interests; popular() does NOT widen suggestions for it
//     (the featured flag decides);
//   * Progress.summary: unlike the 17 award interests (always counted), the regionalCities ring/total is included only when
//     `.regionalCities` is in the `interests` argument (assumption, see the report);
//   * Awards, Journal, Curiosity, interest series and completion totals are exactly as if the tag did not exist.
// Not covered here (Store target, not in the Core test target): AppSettings default set ([.nationalParks, .landmarks, .cities],
// regionalCities OFF) and the enabledGroups string round trip.
struct RegionalCitiesTests {
    typealias I = InterestFixture
    typealias A = AwardFixture
    typealias X = AwardsExtendedTests
    private static let tag = Interest.regionalCities.rawValue

    /// US: n1 national (featured); rc1 landmark tagged regionalCities (not featured); rc2 the same but featured;
    /// ic1 tagged cities only (not featured); both tagged cities + regionalCities (not featured);
    /// FR: rcfr tagged regionalCities (not featured); retired rcold tagged regionalCities.
    private static func specs(tagged: Bool = true) -> [String] {
        let t: [String]? = tagged ? [tag] : nil
        return [
            I.place("n1"),
            I.place("rc1", ["US"], "landmark", "x", feat: false, interests: t),
            I.place("rc2", ["US"], "landmark", "x", feat: true, interests: t),
            I.place("ic1", ["US"], "landmark", "x", feat: false, interests: ["cities"]),
            I.place("both", ["US"], "landmark", "x", feat: false, interests: tagged ? ["cities", tag] : ["cities"]),
            I.place("rcfr", ["FR"], "landmark", "x", feat: false, interests: t),
            I.place("rcold", ["US"], "landmark", "x", feat: false, interests: t, retired: true),
        ]
    }
    private func catalog(tagged: Bool = true) throws -> Catalog { try I.catalog(Self.specs(tagged: tagged)) }

    private func ids(_ c: Catalog, _ g: PlaceGroup, _ enabled: Set<Interest>, scope: Scope = .global, home: String = "US") -> [String] {
        I.ids(c.places(in: scope, homeCountry: home, group: g, query: "", featuredOnly: true, interests: enabled))
    }

    // MARK: Enum, order, decoding

    @Test func theNewInterestIsLastAndTheAwardAndCuriosityListsStayAtThirteenAndNineteen() {
        #expect(Interest.allCases.last == .regionalCities && Interest.regionalCities.rawValue == "regionalCities")
        #expect(PlaceGroup.allCases.last == .regionalCities && PlaceGroup(rawValue: "regionalCities")?.interest == .regionalCities)
        #expect(Interest.allCases.count == 19 && PlaceGroup.allCases.count == 24)
        #expect(Interest.awardInterests == Array(Interest.allCases.dropLast()) && Interest.awardInterests.count == 18)
        #expect(PlaceGroup.curiosityGroups == PlaceGroup.baseGroups + Interest.awardInterests.compactMap { PlaceGroup(rawValue: $0.rawValue) })
        #expect(PlaceGroup.curiosityGroups.count == 23 && !PlaceGroup.curiosityGroups.contains(.regionalCities))
        #expect(PlaceGroup.groups(enabling: Set(Interest.allCases)) == PlaceGroup.allCases)
        #expect(PlaceGroup.groups(enabling: [.regionalCities]) == PlaceGroup.baseGroups + [.regionalCities])
        #expect(PlaceGroup.groups(enabling: [.cities, .regionalCities]) == PlaceGroup.baseGroups + [.cities, .regionalCities])
    }

    @Test func theCatalogKeyIsAcceptedUnknownValuesAreStillDropped() throws {
        let c = try I.catalog([
            I.place("a", ["US"], "landmark", "x", interests: [Self.tag, "bogus", "cities"]),
            I.place("b", ["US"], "landmark", "x", interest: Self.tag),
            I.place("c", ["US"], "landmark", "x", interests: ["bogus"]),
        ])
        #expect(try #require(c.place(id: "a")).interests == [.cities, .regionalCities], "canonical order, unknown dropped")
        #expect(try #require(c.place(id: "b")).interests == [.regionalCities], "legacy single key")
        #expect(try #require(c.place(id: "c")).interests.isEmpty)
    }

    // MARK: Membership and listing (default OFF)

    @Test func aTaggedPlaceBelongsToTheCitiesGroupOnlyWhileItIsEnabled() throws {
        let c = try catalog()
        let rc1 = try #require(c.place(id: "rc1")), rc2 = try #require(c.place(id: "rc2"))
        #expect(!rc1.isShown(enabled: [], hiddenBase: []) && rc1.groups(enabled: [], hiddenBase: []).isEmpty)
        #expect(rc1.isShown(enabled: [.regionalCities], hiddenBase: Set(PlaceGroup.baseGroups)))
        #expect(rc1.groups(enabled: [.regionalCities], hiddenBase: []) == [.regionalCities])
        #expect(rc1.group(enabled: [.regionalCities]) == .regionalCities)
        // Featured: base group always (unless hidden) plus the Cities group when enabled.
        #expect(rc2.groups(enabled: [], hiddenBase: []) == [.landmarks])
        #expect(rc2.groups(enabled: [.regionalCities], hiddenBase: []) == [.landmarks, .regionalCities])
        #expect(rc2.groups(enabled: [.regionalCities], hiddenBase: [.landmarks]) == [.regionalCities])
    }

    @Test func iconicCitiesAndCitiesAreDistinctSwitches() throws {
        let c = try catalog()
        let ic1 = try #require(c.place(id: "ic1")), both = try #require(c.place(id: "both")), rc1 = try #require(c.place(id: "rc1"))
        #expect(ic1.groups(enabled: [.regionalCities], hiddenBase: []).isEmpty && !ic1.isShown(enabled: [.regionalCities], hiddenBase: []))
        #expect(!rc1.isShown(enabled: [.cities], hiddenBase: []))
        #expect(both.groups(enabled: [.cities], hiddenBase: []) == [.cities])
        #expect(both.groups(enabled: [.regionalCities], hiddenBase: []) == [.regionalCities])
        #expect(both.groups(enabled: [.cities, .regionalCities], hiddenBase: []) == [.cities, .regionalCities])
        #expect(!both.isShown(enabled: [], hiddenBase: []))
    }

    @Test func listsFollowTheSwitchAndTheScope() throws {
        let c = try catalog()
        #expect(ids(c, .regionalCities, []).isEmpty, "OFF: invisible")
        #expect(ids(c, .regionalCities, [.cities]).isEmpty)
        #expect(Set(ids(c, .regionalCities, [.regionalCities])) == ["rc1", "rc2", "both", "rcfr"], "retired rcold is never listed")
        #expect(Set(ids(c, .regionalCities, [.regionalCities], scope: .home, home: "US")) == ["rc1", "rc2", "both"])
        #expect(ids(c, .regionalCities, [.regionalCities], scope: .home, home: "FR") == ["rcfr"])
        #expect(ids(c, .regionalCities, [.regionalCities], scope: .home, home: "CH").isEmpty)
        // Kind lists (category chips by kind) follow the same rule.
        let off = I.ids(c.places(in: .global, homeCountry: "US", kind: .landmark, query: "", featuredOnly: true))
        let on = I.ids(c.places(in: .global, homeCountry: "US", kind: .landmark, query: "", featuredOnly: true, interests: [.regionalCities]))
        #expect(!off.contains("rc1") && off.contains("rc2"))
        #expect(on.contains("rc1") && on.contains("rcfr") && !on.contains("rcold") && !on.contains("ic1"))
        #expect(c.featuredCount(in: .global, homeCountry: "US", group: .regionalCities, interests: [.regionalCities]) == 4)
        #expect(c.featuredCount(in: .global, homeCountry: "US", group: .regionalCities, interests: []) == 0)
        #expect(c.featuredCount(in: .home, homeCountry: "US", group: .regionalCities, interests: [.regionalCities]) == 3)
    }

    @Test func searchStillReachesTheWholeCatalogWhateverIsEnabled() throws {
        let c = try catalog()
        for q in ["rc1", "rcfr", "both"] {
            let hits = I.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: q))
            #expect(hits == [q], "\(q)")
        }
    }

    // MARK: Progress

    private func summary(_ c: Catalog, _ visits: [Visit] = [], _ enabled: Set<Interest>, scope: Scope = .global, home: String = "US") -> ProgressSummary {
        Progress.summary(catalog: c, visits: visits, scope: scope, homeCountry: home, interests: enabled)
    }

    @Test func theCitiesRingExistsOnlyWhileEnabledAndCountsTheVisibleTaggedPlaces() throws {
        let c = try catalog()
        let off = summary(c, [], [])
        #expect(!off.groups.contains { $0.group == .regionalCities })
        // Only featured places count while unvisited: n1 and rc2. ic1 and both (tagged cities) and rc1 / rcfr are not featured.
        #expect(off.total == 2)
        let on = summary(c, [], [.regionalCities])
        let ring = try #require(on.groups.first { $0.group == .regionalCities })
        #expect(ring.total == 1 && ring.visited == 0, "rc2 only; rc1, both and rcfr are not featured, retired rcold never")
        #expect(on.total == 2, "rc2 is already counted as a landmark")
        #expect(try #require(summary(c, [], [.regionalCities], scope: .home, home: "US").groups.first { $0.group == .regionalCities }).total == 1)
        #expect(summary(c, [], [.regionalCities], scope: .home, home: "FR").groups.first { $0.group == .regionalCities } == nil, "rcfr is not featured")
        // Visited non-featured tagged places join the ring and the total on both sides (rc1, rcfr, both; the retired one never).
        let seen = summary(c, [A.visit("rc1", day: 1), A.visit("rcfr", day: 2), A.visit("both", day: 3), A.visit("rcold", day: 4)], [.regionalCities])
        #expect(seen.groups.first { $0.group == .regionalCities } == GroupProgress(group: .regionalCities, visited: 3, total: 4))
        #expect(seen.visited == 3 && seen.total == 5 && seen.extraVisited == 0)
        #expect(on.groups.last?.group == .regionalCities, "the Cities ring comes last, in group order")
        // The other rings are unaffected by the switch.
        #expect(on.groups.filter { $0.group != .regionalCities } == off.groups)
    }

    @Test func visitedTaggedPlacesCountInTheRingWhenEnabledAndNeverVanish() throws {
        let c = try catalog()
        let v = [A.visit("rc1", day: 1), A.visit("rcold", day: 2), A.visit("rc2", day: 3)]
        let on = summary(c, v, [.regionalCities])
        let ring = try #require(on.groups.first { $0.group == .regionalCities })
        #expect(ring.visited == 2 && ring.total == 2, "rc2 (featured) and the visited non-featured rc1")
        #expect(on.visited == 2 && on.extraVisited == 0)
        // OFF: rc2 is featured and rc1 is a visited non-featured landmark: both count through the Landmarks base group.
        let off = summary(c, v, [])
        #expect(off.visited == 2 && off.extraVisited == 0)
        #expect(!off.groups.contains { $0.group == .regionalCities })
    }

    @Test func visitedCountersOutsideTheRingsDoNotDependOnTheSwitch() throws {
        let c = try catalog()
        let v = [A.visit("rc1", day: 1), A.visit("rcfr", day: 2), A.visit("n1", day: 3)]
        let book = PassportPages.build(visits: v, catalog: c, homeCountry: "US")
        #expect(book.visitedCount == 3)
        let events = ActivityJournal.build(visits: v, catalog: c, homeCountry: "US")
        #expect(Set(events.map(\.id)).isSuperset(of: ["visited:rc1", "visited:rcfr", "visited:n1"]))
        #expect(VisitMilestones.after(marking: "rc1", visitedBefore: [], catalog: c, homeCountry: "US").first == .firstStampEver)
    }

    // MARK: Suggested

    @Test func theSwitchNeverMakesTaggedPlacesSuggestedTheFeaturedFlagDecides() throws {
        let c = try catalog()
        let off = I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 50, excluding: []))
        let on = I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 50, excluding: [], interests: [.regionalCities]))
        #expect(on == off)
        #expect(off.contains("rc2") && !off.contains("rc1") && !off.contains("rcfr") && !off.contains("both"))
        let awardsOn = Set(Interest.awardInterests)
        let a = I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 50, excluding: [], interests: awardsOn))
        let b = I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 50, excluding: [], interests: Set(Interest.allCases)))
        #expect(a == b)
        #expect(a.contains("both") && a.contains("ic1"), "other interests keep their behaviour")
    }

    // MARK: Awards: no series, no totals, no Curiosity group

    private let visitSets: [[Visit]] = [
        [], [A.visit("rc1", day: 1)], [A.visit("rc1", day: 1), A.visit("rc2", day: 2), A.visit("rcfr", day: 3), A.visit("both", day: 4)],
        [A.visit("n1", day: 1), A.visit("ic1", day: 2), A.visit("rcold", day: 3)],
    ]

    @Test func awardsAndJournalAreExactlyAsIfTheTagDidNotExist() throws {
        let tagged = try catalog(), plain = try catalog(tagged: false)
        let tips = [TipRecord(id: "t", date: A.date(2), tierID: "x")]
        for var v in visitSets {
            if let first = v.indices.first { v[first].checkedInAt = A.date(9) }
            for home in ["US", "FR", "ZZ"] {
                #expect(A.snapshot(Awards.compute(visits: v, catalog: tagged, homeCountry: home, tips: tips))
                        == A.snapshot(Awards.compute(visits: v, catalog: plain, homeCountry: home, tips: tips)), "\(v.count) \(home)")
                #expect(ActivityJournal.build(visits: v, catalog: tagged, homeCountry: home, tips: tips)
                        == ActivityJournal.build(visits: v, catalog: plain, homeCountry: home, tips: tips))
                for enabled in [Set<Interest>(), [.regionalCities], Set(Interest.allCases)] {
                    #expect(A.snapshot(Awards.compute(visits: v, catalog: tagged, homeCountry: home, interests: enabled))
                            == A.snapshot(Awards.compute(visits: v, catalog: tagged, homeCountry: home)))
                }
            }
        }
    }

    @Test func thereIsNoSeriesNoMedalIdAndNoNewTotalForRegionalCities() throws {
        let c = try catalog()
        let v = [A.visit("rc1", day: 1), A.visit("rc2", day: 2), A.visit("rcfr", day: 3)]
        let r = Awards.compute(visits: v, catalog: c, homeCountry: "US")
        #expect(r.map(\.series) == [.places, .checkIns, .countries, .continents, .firsts, .curiosity]
                + Array(repeating: AwardSeries.interest, count: 18))
        #expect(!r.contains { $0.interest == .regionalCities })
        let allIDs = r.flatMap { $0.earned + ($0.next.map { [$0] } ?? []) }.map(\.id)
        #expect(!allIDs.contains { $0.contains("regionalCities") })
        #expect(Awards.newlyCompleted(visits: v, catalog: c, homeCountry: "US", remembered: []).allSatisfy { !$0.id.contains("regionalCities") })
        // Remembering such an id is ignored like any unknown id.
        let remembered = Awards.compute(visits: v, catalog: c, homeCountry: "US",
                                        remembered: [RememberedCompletion(id: "interest.regionalCities.all", date: A.date(1))])
        #expect(A.snapshot(remembered) == A.snapshot(r))
    }

    @Test func visitsToTaggedPlacesCountForPlacesCountriesContinentsAndCheckIns() throws {
        let c = try catalog()
        var v = [A.visit("rc1", day: 1), A.visit("rcfr", day: 2)]
        v[0].checkedInAt = A.date(5)
        let r = Awards.compute(visits: v, catalog: c, homeCountry: "US")
        #expect(try A.series(r, .places).earned.map(\.id) == ["places.1"])
        #expect(try A.series(r, .checkIns).earned.map(\.id) == ["checkins.1"] && (try A.series(r, .checkIns).earned.first?.earnedAt == A.date(5)))
        #expect(try A.series(r, .countries).earned.first?.earnedAt != nil)
        #expect(try A.series(r, .continents).earned.count == 2, "North America and Europe")
        #expect(try A.series(r, .firsts).earned.map(\.id) == ["firsts.landmarks"])
    }

    @Test func curiosityStaysAtTwentyOneGroupsAndIgnoresTheNewGroup() throws {
        let c = try catalog()
        // A visit to a place that only carries regionalCities covers just its base group.
        let s = try A.series(Awards.compute(visits: [A.visit("rc1", day: 1)], catalog: c, homeCountry: "US"), .curiosity)
        #expect(s.earned.isEmpty && s.next?.id == "curiosity.next")
        #expect(s.next?.progress == Award.Progress(current: 1, target: 23))
        // One place with every interest (incl. regionalCities): 18 interest groups + its base group = 19 of 23.
        let multi = try I.catalog([I.place("multi", ["US"], "national", "x", interests: Interest.allCases.map(\.rawValue))])
        let m = try A.series(Awards.compute(visits: [A.visit("multi", day: 1)], catalog: multi, homeCountry: "US"), .curiosity)
        #expect(m.next?.progress == Award.Progress(current: 19, target: 23))
        // Covering the 22 groups completes Curiosity without any regionalCities visit.
        var specs = [I.place("g_nat", ["US"], "national", "x"), I.place("g_reg", ["US"], "regional", "x"),
                     I.place("g_pro", ["US"], "protected", "x"),
                     I.place("g_his", ["US"], "landmark", "castle"), I.place("g_lm", ["US"], "landmark", "tower")]
        var ids = ["g_nat", "g_reg", "g_pro", "g_his", "g_lm"]
        for i in Interest.awardInterests {
            specs.append(I.place("i_\(i.rawValue)", ["US"], "landmark", "x", feat: false, interests: [i.rawValue])); ids.append("i_\(i.rawValue)")
        }
        let full = try I.catalog(specs)
        let done = try A.series(Awards.compute(visits: ids.enumerated().map { A.visit($0.element, day: Double($0.offset + 1)) },
                                               catalog: full, homeCountry: "US"), .curiosity)
        #expect(done.earned.map(\.id) == ["curiosity.all"] && done.earned.first?.progress == Award.Progress(current: 23, target: 23))
    }

    // MARK: Real catalog (lenient until the data carries the tag)

    @Test func realCatalogBehavesWhateverTheTagDataIs() throws {
        let c = try CatalogDataTests.load()
        let tagged = c.places.filter { !$0.retired && $0.interests.contains(.regionalCities) }
        // OFF never widens the lists; ON adds exactly the tagged places that were not shown before.
        let off = summary(c, [], [])
        let on = summary(c, [], [.regionalCities])
        #expect(off.groups.allSatisfy { $0.group != .regionalCities })
        if tagged.isEmpty {
            #expect(on == off)
        } else {
            let ring = try #require(on.groups.first { $0.group == .regionalCities })
            #expect(ring.total == tagged.filter { !$0.isCountryOnly && $0.isFeatured }.count, "Global: hidden country-only places and unvisited non-featured ones are not counted")
            #expect(on.total >= off.total)
        }
        let awards = Awards.compute(visits: [], catalog: c, homeCountry: "US")
        #expect(awards.filter { $0.series == .interest }.count == 18)
        let a = I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 300, excluding: [], interests: Set(Interest.awardInterests)))
        let b = I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 300, excluding: [], interests: Set(Interest.allCases)))
        #expect(a == b, "the Cities switch must not change the suggestions")
    }

    // MARK: The 460 big cities (rule B)

    private struct SelectedCities: Decodable { struct Item: Decodable { let qid: String; let name: String }; let places: [Item] }

    private static func selectedCities() throws -> [SelectedCities.Item] {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Scripts/cities_pop_selected.json")
        return try JSONDecoder().decode(SelectedCities.self, from: Data(contentsOf: url)).places
    }

    /// Rule B (owner 2026-12-17): worldwide cities with population >= 300,000 and >= 20 sitelinks, frozen in Scripts/cities_pop_selected.json (460 ids).
    /// Each is a live city tagged regionalCities with a Claude opinion; 40 of them are featured (38 on merit, Makiivka and Kryvyi Rih with the Ukrainian city art).
    @Test func allFourHundredSixtyBigCitiesAreInTheCatalogAsRegionalCities() throws {
        let c = try CatalogDataTests.load()
        // The ORIGINAL 460 (rule B before the 2026-12-20 widening), frozen in OriginalBigCities.swift; the live Scripts file now lists more.
        let list = OriginalBigCities.cities.map { SelectedCities.Item(qid: $0.qid, name: $0.name) }
        #expect(list.count == 460 && Set(list.map(\.qid)).count == 460, "selected: \(list.count)")
        let live = try Self.selectedCities()
        #expect(Array(live.prefix(460).map(\.qid)) == list.map(\.qid), "the live file still starts with the original 460, in order")
        var bad: [String] = []
        for item in list {
            let id = "wd:" + item.qid
            guard let p = c.place(id: id) else { bad.append("\(id) \(item.name): missing"); continue }
            if p.retired || p.subtype != "city" || !p.interests.contains(.regionalCities) || p.opinions.claude == nil || p.name != item.name {
                bad.append("\(id) \(p.name) (list \(item.name)): subtype \(p.subtype) interests \(p.interests) retired \(p.retired)")
            }
        }
        #expect(bad.isEmpty, "\(bad.count) big cities off: \(bad.prefix(3))")
        #expect(list.filter { c.place(id: "wd:" + $0.qid)?.isFeatured == true }.count == 131, "big cities featured")   // 131 after audit phase 3 and the owner rule of 2026-12-22 (no limits, all good places are in Explore); 55 after phase 1, 40 before;   // 38 on merit + Makiivka (wd:Q157134) and Kryvyi Rih (wd:Q157137), which the Ukrainian city art batch made featured
        #expect(["wd:Q157134", "wd:Q157137"].allSatisfy { c.place(id: $0)?.isFeatured == true }, "Makiivka and Kryvyi Rih are featured")
    }

    /// Rule B widened (owner 2026-12-20): population >= 200,000 and >= 10 sitelinks. The live Scripts/cities_pop_selected.json lists the original
    /// 460 ids first and then the 372 widened ones (two hand additions among them: Bradford Q2834810 and Peterborough Q172438, an owner
    /// exception under the threshold). Two of the 372 were already in the catalog (Hofuf Q27136, Kimberley Q125905), so 370 became new places.
    @Test func theWidenedCitiesAreInTheCatalogAsCities() throws {
        let c = try CatalogDataTests.load()
        let all = try Self.selectedCities()
        let widened = Array(all.dropFirst(460))
        #expect(all.count == 832 && widened.count == 372 && Set(all.map(\.qid)).count == 832, "selected: \(all.count)")
        var bad: [String] = []
        for item in widened {
            let id = "wd:" + item.qid
            guard let p = c.place(id: id) else { bad.append("\(id) \(item.name): missing"); continue }
            if p.retired || p.subtype != "city" || !p.interests.contains(.regionalCities) || p.countryCodes.count != 1 {
                bad.append("\(id) \(p.name): subtype \(p.subtype) interests \(p.interests) countries \(p.countryCodes) retired \(p.retired)")
            }
            // A Russian city is Russian only (it is hidden from Global by the Russia rule), and no other city lists RU.
            if p.countryCodes.contains("RU") && p.countryCodes != ["RU"] { bad.append("\(id) \(p.name): RU mixed with \(p.countryCodes)") }
            // The name is not compared: the catalog may shorten the long official label (Nogales, Tapachula, Zamora).
        }
        #expect(bad.isEmpty, "\(bad.count) widened cities off: \(bad.prefix(3))")
        for id in ["wd:Q27136", "wd:Q125905"] { #expect(c.place(id: id) != nil, "\(id) (Hofuf / Kimberley) was already a place") }
        for (id, name) in [("wd:Q2834810", "Bradford"), ("wd:Q172438", "Peterborough"), ("wd:Q79848", "Southampton")] {
            let p = try #require(c.place(id: id), "\(name) missing")
            #expect(p.name == name && p.subtype == "city" && p.countryCodes == ["GB"], "\(name): \(p.countryCodes) \(p.subtype)")
        }
    }

    @Test func theSixtyTwoExcludedSuburbsAndDistrictsAreNotInTheCatalog() throws {
        let c = try CatalogDataTests.load()
        let list = ExcludedWideCities.cities
        #expect(list.count == 62 && Set(list.map(\.qid)).count == 62)
        let present = list.filter { c.place(id: "wd:" + $0.qid) != nil }
        #expect(present.isEmpty, "excluded ids in the catalog: \(present.map(\.name))")
        let selected = Set(try Self.selectedCities().map(\.qid))
        #expect(selected.isDisjoint(with: list.map(\.qid)), "an excluded id is also in the selected list")
    }

    @Test func buffaloRochesterAndSeattleAreThere() throws {
        let c = try CatalogDataTests.load()
        for (id, name, featured) in [("wd:Q40435", "Buffalo", true), ("wd:Q49218", "Rochester", true), ("wd:Q5083", "Seattle", true)] {
            let p = try #require(c.place(id: id), "\(name) missing")
            #expect(p.name == name && p.subtype == "city" && p.interests.contains(.regionalCities) && p.countryCodes == ["US"] && p.isFeatured == featured, "\(name): featured \(p.isFeatured) (want \(featured)) subtype \(p.subtype)")
        }
    }

    @Test func sevastopolMakiivkaAndKryvyiRihAreUkrainianOnlyAndSixCitiesAreRussian() throws {
        let c = try CatalogDataTests.load()
        for (id, name) in [("wd:Q7525", "Sevastopol"), ("wd:Q157134", "Makiivka"), ("wd:Q157137", "Kryvyi Rih")] {
            let p = try #require(c.place(id: id), "\(name) missing")
            #expect(p.name == name && p.countryCodes == ["UA"] && !p.isCountryOnly, "\(name): \(p.countryCodes)")
        }
        let russian: [(String, String)] = [("wd:Q1341", "Tolyatti"), ("wd:Q95041", "Naberezhnye Chelny"), ("wd:Q95449", "Magnitogorsk"), ("wd:Q98967", "Nizhny Tagil"),
                                           ("wd:Q98995", "Volzhsky"), ("wd:Q183002", "Surgut")]
        for (id, name) in russian {
            let p = try #require(c.place(id: id), "\(name) missing")
            #expect(p.name == name && p.countryCodes == ["RU"] && p.isCountryOnly, "\(name): \(p.countryCodes) countryOnly \(p.isCountryOnly)")
            // Hidden from Global by the existing Russia rule, found when Russia is the scope.
            let global = c.places(in: .global, homeCountry: "US", kind: nil, query: name, interests: [.regionalCities]).map(\.id)
            #expect(!global.contains(id), "\(name) must not appear in Global")
            let home = c.places(in: .home, homeCountry: "RU", kind: nil, query: name, interests: [.regionalCities]).map(\.id)
            #expect(home.contains(id), "\(name) is listed when Russia is the home scope")
        }
        // A Ukrainian one is visible in Global.
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "Kryvyi Rih", interests: [.regionalCities]).contains { $0.id == "wd:Q157137" })
    }

    /// Owner decision: living cities are retyped as subtype city (shown through the Cities / Capitals interests), ancient sites are
    /// archaeological sites; so the old rule "at least 5 regionalCities places of subtype world_heritage" is obsolete.
    @Test func realCatalogHasRegionalCities() throws {
        let c = try CatalogDataTests.load()
        let tagged = c.places.filter { !$0.retired && $0.interests.contains(.regionalCities) }
        #expect((4_570...4_850).contains(tagged.count), "places tagged regionalCities: \(tagged.count)")   // measured 4,712 after audit phase 2 (4,626 before)
        // The UNESCO-related places carry the tag whatever their subtype is. Cusco and Petra by id, the others by name.
        func find(_ name: String) throws -> Place {
            let hits = c.places.filter { !$0.retired && $0.name == name && ($0.countryCodes.contains("IT") || $0.countryCodes.contains("IN")
                || $0.countryCodes.contains("LA") || $0.countryCodes.contains("PE") || $0.countryCodes.contains("JO")) }
            return try #require(hits.first, "\(name) not found in the real catalog")
        }
        let named = [try #require(c.place(id: "wd:Q5582862"), "Cusco wd:Q5582862 missing"), try #require(c.place(id: "wd:Q5788"), "Petra wd:Q5788 missing"),
                     try find("Verona"), try find("Jaipur"), try find("Luang Prabang")]
        for p in named { #expect(p.interests.contains(.regionalCities), "\(p.name) (\(p.id), \(p.subtype)) lacks the regionalCities tag") }
    }

    @Test func everyLivingCityRetypeIsVisibleThroughAnInterest() throws {
        let c = try CatalogDataTests.load()
        let cityLike = c.places.filter { !$0.retired && $0.kind == .landmark && ($0.subtype == "city" || $0.subtype == "capital") }
        let invisible = cityLike.filter { p in !p.interests.contains { [.cities, .capitals, .regionalCities].contains($0) } }
        #expect(invisible.isEmpty, "\(invisible.count) city/capital places in no interest, e.g. \(invisible.prefix(5).map(\.id))")
    }
}
