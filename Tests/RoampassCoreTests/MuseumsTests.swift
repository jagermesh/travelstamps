import Testing
import Foundation
@testable import RoampassCore

// New interest `museums` (UI title "Museums", default OFF like every interest), inserted after zoosAndGardens and BEFORE
// regionalCities. It has the same award series as the other interests (interest.museums.N / .all) and one Curiosity group, so
// Curiosity now needs 20 groups (6 base + 14 award interests). Assumed API: `Interest.museums`, `PlaceGroup.museums`; nothing else new.
// Everything generic (thresholds, journal, remembered completions, independence) is also covered through the parametrised tests of
// InterestAllTests, which iterate `Interest.awardInterests`; this file pins the museum-specific cases.
struct MuseumsTests {
    typealias I = InterestFixture
    typealias A = AwardFixture
    typealias X = AwardsExtendedTests

    // MARK: Order and decoding

    @Test func museumsSitsAfterZoosAndBeforeRegionalCities() {
        #expect(Interest.museums.rawValue == "museums" && PlaceGroup.museums.rawValue == "museums")
        #expect(PlaceGroup.museums.interest == .museums)
        let all = Interest.allCases
        #expect(all.count == 19 && all[all.count - 7] == .zoosAndGardens && all[all.count - 6] == .museums && all[all.count - 5] == .lakes && all[all.count - 4] == .waterfalls && all[all.count - 3] == .unesco && all[all.count - 2] == .filmLocations && all.last == .regionalCities)
        let groups = PlaceGroup.allCases
        #expect(groups.count == 24 && groups[groups.count - 7] == .zoosAndGardens && groups[groups.count - 6] == .museums && groups[groups.count - 5] == .lakes && groups[groups.count - 4] == .waterfalls && groups[groups.count - 3] == .unesco && groups[groups.count - 2] == .filmLocations && groups.last == .regionalCities)
        #expect(Interest.awardInterests.count == 18 && Interest.awardInterests.contains(.museums))
        #expect(PlaceGroup.curiosityGroups.count == 23 && PlaceGroup.curiosityGroups.contains(.museums))
        #expect(PlaceGroup.groups(enabling: [.museums, .regionalCities]) == PlaceGroup.baseGroups + [.museums, .regionalCities])
    }

    @Test func aPlaceMayCarryMuseumsPlusOtherInterests() throws {
        let c = try I.catalog([
            I.place("louvre", ["FR"], "landmark", "castle", feat: true, interests: ["museums", "castles", "bogus"]),
            I.place("m1", ["FR"], "landmark", "museum", feat: false, interests: ["museums"]),
            I.place("m2", ["FR"], "landmark", "museum", feat: true, interests: ["museums"]),
        ])
        let louvre = try #require(c.place(id: "louvre"))
        #expect(louvre.interests == [.castles, .museums], "canonical order, unknown dropped")
        #expect(louvre.groups(enabled: [], hiddenBase: []) == [.historicSites])
        #expect(louvre.groups(enabled: [.museums], hiddenBase: []) == [.historicSites, .museums])
        #expect(louvre.groups(enabled: [.castles, .museums], hiddenBase: []) == [.historicSites, .castles, .museums])
        #expect(louvre.groups(enabled: [.castles, .museums], hiddenBase: [.historicSites]) == [.castles, .museums])
        #expect(louvre.group(enabled: [.museums]) == .museums && louvre.group(enabled: [.castles, .museums]) == .castles)
    }

    // MARK: Default off

    @Test func aMuseumPlaceIsInvisibleUntilTheInterestIsOn() throws {
        let c = try I.catalog([I.place("m1", ["FR"], "landmark", "museum", feat: false, interests: ["museums"]),
                               I.place("m2", ["FR"], "landmark", "museum", feat: true, interests: ["museums"]),
                               I.place("base", ["FR"], "landmark", "tower")])
        let m1 = try #require(c.place(id: "m1")), m2 = try #require(c.place(id: "m2"))
        #expect(!m1.isShown(enabled: [], hiddenBase: []) && m1.groups(enabled: [], hiddenBase: []).isEmpty)
        #expect(m1.isShown(enabled: [.museums], hiddenBase: Set(PlaceGroup.baseGroups)) && m1.groups(enabled: [.museums], hiddenBase: []) == [.museums])
        #expect(m2.groups(enabled: [], hiddenBase: []) == [.landmarks], "a featured museum keeps its base group")
        func list(_ enabled: Set<Interest>, _ scope: Scope = .global, _ home: String = "FR") -> [String] {
            I.ids(c.places(in: scope, homeCountry: home, group: .museums, query: "", featuredOnly: true, interests: enabled))
        }
        #expect(list([]).isEmpty && list([.cities]).isEmpty)
        #expect(Set(list([.museums])) == ["m1", "m2"] && Set(list([.museums], .home, "FR")) == ["m1", "m2"] && list([.museums], .home, "US").isEmpty)
        let off = I.ids(c.places(in: .global, homeCountry: "FR", kind: .landmark, query: "", featuredOnly: true))
        #expect(!off.contains("m1") && off.contains("m2"))
        // Search still reaches both.
        #expect(I.ids(c.places(in: .global, homeCountry: "FR", kind: nil, query: "m1")) == ["m1"])
    }

    // MARK: Awards

    private func museums(_ n: Int, extra: [String] = []) throws -> Catalog {
        try I.catalog((1...n).map { I.place(String(format: "mu%03d", $0), ["FR"], "landmark", "museum", feat: $0 % 2 == 0, interests: ["museums"]) } + extra)
    }
    private func visits(_ n: Int) -> [Visit] { (1...n).map { A.visit(String(format: "mu%03d", $0), day: Double($0)) } }

    @Test func museumsHaveTheSameThresholdsAndACompletionMedal() throws {
        let c = try museums(12)
        let s = try X.interest(Awards.compute(visits: visits(10), catalog: c, homeCountry: "US"), .museums)
        #expect(s.earned.map(\.id) == ["interest.museums.1", "interest.museums.5", "interest.museums.10"])
        #expect(s.next?.id == "interest.museums.all" && s.next?.isCompletion == true && s.next?.progress == Award.Progress(current: 10, target: 12))
        let done = try X.interest(Awards.compute(visits: visits(12), catalog: c, homeCountry: "US"), .museums)
        #expect(done.earned.map(\.id) == ["interest.museums.1", "interest.museums.5", "interest.museums.10", "interest.museums.all"])
        #expect(done.earned.last?.earnedAt == A.date(12) && done.earned.last?.isCompletion == true)
        let big = try X.interest(Awards.compute(visits: visits(210).prefix(210).map { $0 }, catalog: try museums(250), homeCountry: "US"), .museums)
        #expect(big.earned.map(\.id) == ["interest.museums.1", "interest.museums.5", "interest.museums.10", "interest.museums.25",
                                         "interest.museums.50", "interest.museums.100", "interest.museums.200"])
    }

    @Test func museumsAppearInTheSeriesListInInterestOrderAndTheJournal() throws {
        let c = try museums(6)
        let r = Awards.compute(visits: visits(5), catalog: c, homeCountry: "US")
        let order = r.filter { $0.series == .interest }.compactMap(\.interest)
        #expect(order == Interest.awardInterests)
        let events = ActivityJournal.build(visits: visits(5), catalog: c, homeCountry: "US")
        #expect(events.contains { $0.id == "award:interest.museums.5" && $0.date == A.date(5) })
    }

    @Test func aCastleThatIsAMuseumCountsForBothSeries() throws {
        let c = try I.catalog([I.place("louvre", ["FR"], "landmark", "castle", feat: true, interests: ["castles", "museums"])])
        let r = Awards.compute(visits: [A.visit("louvre", day: 3)], catalog: c, homeCountry: "US")
        #expect(try X.interest(r, .castles).earned.map(\.id) == ["interest.castles.all"])
        #expect(try X.interest(r, .museums).earned.map(\.id) == ["interest.museums.all"])
    }

    @Test func aRememberedMuseumsCompletionSurvivesCatalogGrowth() throws {
        let c = try museums(12)
        let list = [RememberedCompletion(id: "interest.museums.all", date: A.date(100))]
        let s = try X.interest(Awards.compute(visits: visits(10), catalog: c, homeCountry: "US", remembered: list), .museums)
        #expect(s.earned.last?.id == "interest.museums.all" && s.earned.last?.earnedAt == A.date(100) && s.next == nil)
        #expect(Awards.newlyCompleted(visits: visits(12), catalog: c, homeCountry: "US", remembered: []).map(\.id).contains("interest.museums.all"))
    }

    @Test func curiosityNeedsTheMuseumsGroupToo() throws {
        var specs = [I.place("g_nat", ["US"], "national", "x"), I.place("g_reg", ["US"], "regional", "x"),
                     I.place("g_pro", ["US"], "protected", "x"),
                     I.place("g_his", ["US"], "landmark", "castle"), I.place("g_lm", ["US"], "landmark", "tower")]
        var ids = ["g_nat", "g_reg", "g_pro", "g_his", "g_lm"]
        for i in Interest.awardInterests {
            specs.append(I.place("i_\(i.rawValue)", ["US"], "landmark", "x", feat: false, interests: [i.rawValue])); ids.append("i_\(i.rawValue)")
        }
        let c = try I.catalog(specs)
        let withoutMuseum = ids.filter { $0 != "i_museums" }.enumerated().map { A.visit($0.element, day: Double($0.offset + 1)) }
        let s = try A.series(Awards.compute(visits: withoutMuseum, catalog: c, homeCountry: "US"), .curiosity)
        #expect(s.earned.isEmpty && s.next?.progress == Award.Progress(current: 22, target: 23))
        let all = try A.series(Awards.compute(visits: withoutMuseum + [A.visit("i_museums", day: 40)], catalog: c, homeCountry: "US"), .curiosity)
        #expect(all.earned.map(\.id) == ["curiosity.all"] && all.earned.first?.earnedAt == A.date(40))
        #expect(all.earned.first?.progress == Award.Progress(current: 23, target: 23))
    }

    @Test func theMuseumsRingFollowsTheGenericInterestRules() throws {
        let c = try museums(3, extra: [I.place("base")])
        let s = Progress.summary(catalog: c, visits: [A.visit("mu001", day: 1)], scope: .global, homeCountry: "US")
        let ring = try #require(s.groups.first { $0.group == .museums })
        #expect(ring.total == 3 && ring.visited == 1, "counted whatever is enabled, like the other award interests")
        #expect(s.total == 4)
    }

    // MARK: Real catalog

    @Test func realCatalogMuseumsAreConsistentWhateverTheData() throws {
        let c = try CatalogDataTests.load()
        let museumSubtype = c.places.filter { !$0.retired && $0.subtype == "museum" }
        #expect(museumSubtype.allSatisfy { $0.kind == .landmark && $0.interests.contains(.museums) }, "every museum-subtype place carries the tag")
        let r = Awards.compute(visits: [], catalog: c, homeCountry: "US")
        #expect(r.filter { $0.series == .interest }.count == 18)
    }

    /// The three Richmond, Virginia museums added by hand (QIDs given by the owner): museums with the museums interest, in the US, no opinion-driven
    /// featuring (not featured).
    @Test func theThreeRichmondMuseumsAreThere() throws {
        let c = try CatalogDataTests.load()
        for (id, name) in [("wd:Q7911006", "The Valentine"), ("wd:Q7934315", "Virginia Museum of History & Culture"), ("wd:Q117072297", "Black History Museum and Cultural Center of Virginia")] {
            let p = try #require(c.place(id: id), "\(name) \(id) missing")
            #expect(p.name == name && !p.retired && p.subtype == "museum" && p.interests == [.museums] && p.countryCodes == ["US"] && !p.isFeatured && p.opinions.claude != nil, "\(id): \(p.name) subtype \(p.subtype) interests \(p.interests) featured \(p.isFeatured)")
        }
    }

    /// Final catalog: 1,021 tagged museums.
    @Test func realCatalogHasMuseums() throws {
        let c = try CatalogDataTests.load()
        let tagged = c.places.filter { !$0.retired && $0.interests.contains(.museums) }
        #expect((950...1_100).contains(tagged.count), "places tagged museums: \(tagged.count)")   // measured 1,021 (1,018 before the three Richmond museums; was 730 before the US and Europe museum batch)
        let bySubtype = c.places.filter { !$0.retired && $0.subtype == "museum" }
        #expect(!bySubtype.isEmpty && bySubtype.allSatisfy { $0.interests.contains(.museums) }, "museum-subtype places: \(bySubtype.count)")
    }
}
