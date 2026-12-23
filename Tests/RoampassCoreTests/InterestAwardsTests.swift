import Testing
import Foundation
@testable import RoampassCore

struct InterestAwardsTests {
    typealias A = AwardFixture
    typealias I = InterestFixture

    /// `n` featured places per interest "<prefix>NN" (only featured places count in an interest total until they are visited).
    private func specs(_ prefix: String, _ interest: String, _ n: Int, subtype: String = "x") -> [String] {
        (1...n).map { I.place(String(format: "\(prefix)%03d", $0), ["US"], "landmark", subtype, feat: true, interest: interest) }
    }

    private func catalog() throws -> Catalog {
        try I.catalog(specs("lh", "lighthouses", 100, subtype: "lighthouse") + specs("ca", "castles", 12, subtype: "castle")
                      + specs("cv", "caves", 3) + [I.place("n1"), I.place("plain", ["US"], "landmark", "tower"),
                                                  I.place("lhx001", ["US"], "landmark", "lighthouse", feat: false, interest: "lighthouses"),
                                                  I.place("gone", ["US"], "landmark", "lighthouse", feat: false,
                                                          interest: "lighthouses", retired: true)])
    }

    private func visits(_ prefix: String, _ n: Int, startDay: Double = 1) -> [Visit] {
        (1...n).map { A.visit(String(format: "\(prefix)%03d", $0), day: startDay + Double($0 - 1)) }
    }

    private func interestSeries(_ r: [AwardSeriesResult]) -> [AwardSeriesResult] { r.filter { $0.series == .interest } }

    private func label(_ e: ActivityEvent) -> String {
        switch e.kind {
        case .visited(let id): return "visited:\(id)"
        case .newCountry(let code): return "country:\(code)"
        case .award(let id): return "award:\(id)"
        case .checkedIn(let id): return "checkin:\(id)"
        case .tip(let id): return "tip:\(id)"
        }
    }

    // MARK: Series presence

    @Test func everyInterestSeriesIsAlwaysPresentWhateverIsEnabled() throws {
        let c = try catalog()
        let v = visits("lh", 10) + visits("ca", 5)
        let all = Awards.compute(visits: v, catalog: c, homeCountry: "US", interests: Set(Interest.allCases))
        #expect(all.map(\.series) == [.places, .checkIns, .countries, .continents, .firsts, .curiosity]
                + Array(repeating: .interest, count: Interest.awardInterests.count))
        #expect(all.map(\.interest) == Array(repeating: nil, count: 6) + Interest.awardInterests.map { Optional($0) })
        #expect(AwardSeries.allCases.contains(.interest))
        for enabled in [Set<Interest>(), [.caves], [.castles, .lighthouses]] {
            #expect(A.snapshot(Awards.compute(visits: v, catalog: c, homeCountry: "US", interests: enabled)) == A.snapshot(all))
        }
        #expect(A.snapshot(Awards.compute(visits: v, catalog: c, homeCountry: "US")) == A.snapshot(all))
        let events = ActivityJournal.build(visits: v, catalog: c, homeCountry: "US")
        #expect(events.contains { label($0) == "award:interest.lighthouses.5" })
        #expect(events.contains { label($0) == "award:interest.castles.5" })
    }

    @Test func seriesFollowInterestOrderWhateverTheEnabledSet() throws {
        let c = try catalog()
        let r = Awards.compute(visits: [], catalog: c, homeCountry: "US", interests: [.caves, .lighthouses, .castles])
        #expect(r.map(\.interest) == Array(repeating: nil, count: 6) + Interest.awardInterests.map { Optional($0) })
    }

    @Test func enablingOrDisablingInterestsChangesNoSeries() throws {
        let c = try catalog()
        let v = visits("lh", 6) + visits("ca", 3, startDay: 10) + [A.visit("n1", day: 20)]
        let off = Awards.compute(visits: v, catalog: c, homeCountry: "US")
        let on = Awards.compute(visits: v, catalog: c, homeCountry: "US", interests: Set(Interest.allCases))
        #expect(A.snapshot(on) == A.snapshot(off))
        #expect(A.snapshot(Array(on.prefix(4))) == A.snapshot(Array(off.prefix(4))))
        #expect(A.snapshot(Awards.compute(visits: v, catalog: c, homeCountry: "US", interests: [.caves],
                                          hiddenBase: Set(PlaceGroup.baseGroups))) == A.snapshot(on))
    }

    @Test func firstsIgnoreInterestGroups() throws {
        let c = try catalog()
        let r = Awards.compute(visits: [A.visit("lh001", day: 1)], catalog: c, homeCountry: "US", interests: [.lighthouses])
        let firsts = try #require(r.first { $0.series == .firsts })
        #expect(firsts.earned.map(\.id) == ["firsts.landmarks"])
        #expect(!firsts.earned.contains { $0.id.contains("lighthouses") })
    }

    // MARK: Thresholds

    @Test func emptyVisitsPointAtTheFirstMedalOfEveryInterest() throws {
        let r = interestSeries(Awards.compute(visits: [], catalog: try catalog(), homeCountry: "US", interests: [.castles, .caves]))
        // Interests with places of their own point at the first medal; interests without any place have no medal.
        let withPlaces: Set<Interest> = [.lighthouses, .castles, .caves]
        #expect(r.map(\.interest) == Interest.awardInterests.map { Optional($0) })
        for s in r {
            let i = try #require(s.interest)
            #expect(s.earned.isEmpty)
            if withPlaces.contains(i) {
                #expect(s.next?.id == "interest.\(i.rawValue).1" && s.next?.progress.current == 0 && s.next?.progress.target == 1
                        && s.next?.earnedAt == nil, "\(i)")
            } else {
                #expect(s.next == nil, "\(i)")
            }
        }
    }

    @Test func thresholdsAndDatesUseDistinctVisitedPlacesOfTheInterest() throws {
        let r = Awards.compute(visits: visits("lh", 30), catalog: try catalog(), homeCountry: "US", interests: [.lighthouses])
        let s = try #require(interestSeries(r).first)
        #expect(s.interest == .lighthouses)
        #expect(s.earned.map(\.id) == ["interest.lighthouses.1", "interest.lighthouses.5", "interest.lighthouses.10",
                                       "interest.lighthouses.25"])
        #expect(s.earned.map(\.earnedAt) == [1, 5, 10, 25].map { A.date(Double($0)) })
        #expect(s.next?.id == "interest.lighthouses.50")
        #expect(s.next?.progress.current == 30 && s.next?.progress.target == 50)
        #expect(s.next?.earnedAt == nil)
    }

    @Test func allSixThresholdsEarnedLeaveNoNext() throws {
        let r = Awards.compute(visits: visits("lh", 100), catalog: try catalog(), homeCountry: "US", interests: [.lighthouses])
        let s = try #require(interestSeries(r).first)
        // The catalog has 100 lighthouses: 100 itself is the completion medal.
        #expect(s.earned.map(\.id) == [1, 5, 10, 25, 50].map { "interest.lighthouses.\($0)" } + ["interest.lighthouses.all"])
        #expect(s.earned.last?.earnedAt == A.date(100) && s.earned.last?.isCompletion == true)
        #expect(s.next == nil)
    }

    @Test func visitedPlacesCountRegardlessOfTheFeaturedFlag() throws {
        // lh001 is featured, lhx001 is not: both count once visited, and the non-featured one joins the total (101).
        let r = Awards.compute(visits: [A.visit("lh001", day: 1), A.visit("lhx001", day: 2)], catalog: try catalog(),
                               homeCountry: "US", interests: [.lighthouses])
        let s = try #require(interestSeries(r).first)
        #expect(s.earned.map(\.id) == ["interest.lighthouses.1"])
        #expect(s.next?.progress.current == 2)
        let all = Awards.compute(visits: visits("lh", 100) + [A.visit("lhx001", day: 200)], catalog: try catalog(), homeCountry: "US")
        let full = try #require(interestSeries(all).first)
        #expect(full.earned.last?.id == "interest.lighthouses.all" && full.earned.last?.progress == Award.Progress(current: 101, target: 101))
    }

    @Test func onlyPlacesOfThatInterestCountAndSeriesAreIndependent() throws {
        let v = visits("lh", 5) + visits("ca", 2) + [A.visit("n1", day: 40), A.visit("plain", day: 41)]
        let r = interestSeries(Awards.compute(visits: v, catalog: try catalog(), homeCountry: "US", interests: [.lighthouses, .castles]))
        #expect(r[0].earned.map(\.id) == ["interest.lighthouses.1", "interest.lighthouses.5"])
        #expect(r[1].earned.map(\.id) == ["interest.castles.1"])
        #expect(r[1].next?.progress.current == 2)
    }

    @Test func duplicatesRetiredAndUnknownPlacesAreHandledLikeOtherSeries() throws {
        let v = [A.visit("lh001", day: 9), A.visit("lh001", day: 2), A.visit("gone", day: 1), A.visit("wd:nope", day: 1)]
        let s = try #require(interestSeries(Awards.compute(visits: v, catalog: try catalog(), homeCountry: "US",
                                                           interests: [.lighthouses])).first)
        #expect(s.earned.map(\.earnedAt) == [A.date(2)])
        #expect(s.next?.progress.current == 1)
    }

    @Test func editingADateMovesTheInterestAwardAndDeletingRemovesIt() throws {
        let c = try catalog()
        var v = visits("lh", 5)
        func series(_ vs: [Visit]) throws -> AwardSeriesResult {
            try #require(interestSeries(Awards.compute(visits: vs, catalog: c, homeCountry: "US", interests: [.lighthouses])).first)
        }
        #expect(try series(v).earned.last?.earnedAt == A.date(5))
        v[4].visitedAt = A.date(60)
        #expect(try series(v).earned.last?.earnedAt == A.date(60))
        #expect(try series(Array(v.dropLast())).earned.map(\.id) == ["interest.lighthouses.1"])
        #expect(try series([]).earned.isEmpty)
    }

    @Test func undatedVisitsUseCreatedAt() throws {
        let v = [A.visit("ca001", day: nil, created: 12)]
        let s = try #require(Awards.compute(visits: v, catalog: try catalog(), homeCountry: "US", interests: [.castles])
            .interest(.castles))
        #expect(s.earned.map(\.earnedAt) == [A.date(12)])
    }

    // MARK: Enabled groups do not matter

    @Test func visitsOfDisabledInterestsStillEarnTheirBadges() throws {
        let c = try catalog()
        let v = visits("lh", 5) + visits("ca", 1, startDay: 20)
        for enabled in [Set<Interest>(), [.lighthouses], [.castles], [.caves], Set(Interest.allCases)] {
            for hidden in [Set<PlaceGroup>(), Set(PlaceGroup.baseGroups), [.landmarks, .historicSites]] {
                let r = Awards.compute(visits: v, catalog: c, homeCountry: "US", interests: enabled, hiddenBase: hidden)
                #expect(r.interest(.lighthouses)?.earned.map(\.id) == ["interest.lighthouses.1", "interest.lighthouses.5"], "\(enabled) \(hidden)")
                #expect(r.interest(.castles)?.earned.map(\.id) == ["interest.castles.1"], "\(enabled) \(hidden)")
                #expect(r.interest(.caves)?.earned.isEmpty == true)
            }
        }
    }

    // MARK: Journal

    @Test func journalAlwaysHasInterestAwardEventsWhateverIsEnabled() throws {
        let c = try catalog()
        let v = visits("lh", 5) + visits("ca", 1, startDay: 20)
        let reference = ActivityJournal.build(visits: v, catalog: c, homeCountry: "US", interests: Set(Interest.allCases)).map(label)
        let labels = Set(reference)
        #expect(labels.isSuperset(of: ["award:interest.lighthouses.1", "award:interest.lighthouses.5", "award:interest.castles.1"]))
        #expect(ActivityJournal.build(visits: v, catalog: c, homeCountry: "US", interests: Set(Interest.allCases))
            .first { label($0) == "award:interest.lighthouses.5" }?.date == A.date(5))
        for enabled in [Set<Interest>(), [.lighthouses], [.caves]] {
            for hidden in [Set<PlaceGroup>(), Set(PlaceGroup.baseGroups)] {
                #expect(ActivityJournal.build(visits: v, catalog: c, homeCountry: "US", interests: enabled, hiddenBase: hidden).map(label)
                        == reference, "\(enabled) \(hidden)")
            }
        }
    }

    @Test func journalStaysNewestFirstWithInterestAwards() throws {
        let on = ActivityJournal.build(visits: visits("lh", 12) + visits("ca", 3, startDay: 30), catalog: try catalog(),
                                       homeCountry: "US", interests: Set(Interest.allCases))
        #expect(on.map(\.date) == on.map(\.date).sorted(by: >))
        #expect(Set(on.map(\.id)).count == on.count)
    }

    // MARK: Determinism

    @Test func resultsAreDeterministicAndIndependentOfVisitOrder() throws {
        let c = try catalog()
        let v = visits("lh", 12) + visits("ca", 6, startDay: 3) + visits("cv", 2, startDay: 4)
        let first = Awards.compute(visits: v, catalog: c, homeCountry: "US", interests: Set(Interest.allCases))
        #expect(A.snapshot(first) == A.snapshot(Awards.compute(visits: v, catalog: c, homeCountry: "US", interests: Set(Interest.allCases))))
        let journal = ActivityJournal.build(visits: v, catalog: c, homeCountry: "US", interests: Set(Interest.allCases)).map(label)
        for _ in 0..<5 {
            let shuffled = v.shuffled()
            #expect(A.snapshot(first) == A.snapshot(Awards.compute(visits: shuffled, catalog: c, homeCountry: "US",
                                                                    interests: Set(Interest.allCases))))
            #expect(journal == ActivityJournal.build(visits: shuffled, catalog: c, homeCountry: "US",
                                                     interests: Set(Interest.allCases)).map(label))
        }
    }
}
