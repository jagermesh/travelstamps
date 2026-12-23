import Testing
import Foundation
@testable import RoampassCore

// Contextual place ratings ("RPS", scale 0-10, two decimals), used to order Explore. Four kinds per place:
//   worldwide, no group        -> `rps.g`
//   one country, no group      -> `rps.c[CC]`
//   worldwide, one group       -> `rps.i[group]`
//   one country, one group     -> `rps.ci[CC][group]`
// Storage is NOT a JSON key (everything moves to one SQLite database later), so these tests are in-memory only:
// the values are built through plain Swift initializers. An unknown key is nil, NEVER 0 and NEVER replaced by another axis.
//
// Planned Core API (names are mine):
//   struct RatingContext: Hashable, Sendable { var country: String?; var group: PlaceGroup?
//       init(country: String? = nil, group: PlaceGroup? = nil) }
//   struct PlaceRatings: Hashable, Sendable {
//       var global: Double?; var country: [String: Double]; var interest: [PlaceGroup: Double]
//       var countryInterest: [String: [PlaceGroup: Double]]
//       init(global: Double? = nil, country: [String: Double] = [:], interest: [PlaceGroup: Double] = [:],
//            countryInterest: [String: [PlaceGroup: Double]] = [:])
//       func score(for context: RatingContext) -> Double? }          // nil when unknown
//   Place.rps: PlaceRatings?                                         // nil when the place has no ratings
//   Place.init(..., rps: PlaceRatings? = nil)                        // new defaulted parameter
//   enum RatingOrder {
//       static func ordered(_ places: [Place], context: RatingContext) -> [Place]
//       static func rank(of place: Place, in ordered: [Place]) -> RatingRank? }   // nil when the place is not in the list
//   struct RatingRank: Hashable, Sendable { let position: Int /* 1-based */; let total: Int; var label: String /* "3/10" */ }
struct PlaceRatingsTests {
    // MARK: Fixtures

    // MARK: score(for:) - four cases, no fallback

    private static let rated = PlaceRatings(global: 8.6, country: ["US": 9.7], interest: [.waterfalls: 9.8],
                                            countryInterest: ["US": [.waterfalls: 9.9]])

    @Test func scoreCoversTheFourContexts() {
        #expect(Self.rated.score(for: RatingContext()) == 8.6)
        #expect(Self.rated.score(for: RatingContext(country: "US")) == 9.7)
        #expect(Self.rated.score(for: RatingContext(group: .waterfalls)) == 9.8)
        #expect(Self.rated.score(for: RatingContext(country: "US", group: .waterfalls)) == 9.9)
    }

    @Test func unknownKeysAreNilNeverZeroNeverAnotherAxis() {
        let r = Self.rated
        #expect(r.score(for: RatingContext(country: "CA")) == nil, "no fallback to global")
        #expect(r.score(for: RatingContext(group: .castles)) == nil, "no fallback to global")
        #expect(r.score(for: RatingContext(country: "US", group: .castles)) == nil, "no fallback to country or group")
        #expect(r.score(for: RatingContext(country: "CA", group: .waterfalls)) == nil, "no fallback to the group axis")
    }

    @Test func aLoneAxisNeverAnswersForAnother() {
        #expect(PlaceRatings(global: 7).score(for: RatingContext(country: "US")) == nil)
        #expect(PlaceRatings(country: ["US": 7]).score(for: RatingContext()) == nil)
        #expect(PlaceRatings(interest: [.caves: 7]).score(for: RatingContext(country: "US", group: .caves)) == nil)
        #expect(PlaceRatings(countryInterest: ["US": [.caves: 7]]).score(for: RatingContext(group: .caves)) == nil)
        #expect(PlaceRatings().score(for: RatingContext()) == nil)
    }

    @Test func aStoredZeroIsAScoreNotUnknown() {
        #expect(PlaceRatings(global: 0).score(for: RatingContext()) == 0)
    }

    // MARK: Ordering

    @Test func ordersByScoreDescendingUnknownLast() {
        let ps = [place("a", "Alpha", g(5)), place("b", "Bravo", nil), place("c", "Charlie", g(9)),
                  place("d", "Delta", PlaceRatings(country: ["US": 10])), place("e", "Echo", g(0))]
        let out = RatingOrder.ordered(ps, context: RatingContext()).map(\.id)
        #expect(out == ["c", "a", "e", "b", "d"], "known 9, 5, 0 then unknown (no rps / no global) by name")
    }

    @Test func tiesGoByFoldedNameThenId() {
        let ps = [place("3", "zebra", g(5)), place("2", "Árbol", g(5)), place("1", "arbol", g(5)), place("4", "Banana", g(5))]
        let out = RatingOrder.ordered(ps, context: RatingContext()).map(\.id)
        #expect(out == ["1", "2", "4", "3"], "arbol = Árbol folded, so id breaks that tie; then Banana; then zebra")
    }

    @Test func unknownScoresAreAlsoOrderedByFoldedNameThenId() {
        let ps = [place("2", "Éclair", nil), place("1", "eclair", nil), place("3", "Apple", nil)]
        #expect(RatingOrder.ordered(ps, context: RatingContext()).map(\.id) == ["3", "1", "2"])
    }

    @Test func orderingIsDeterministicForAnyInputOrder() {
        let ps = [place("a", "Alpha", g(5)), place("b", "Bravo", g(5)), place("c", "Charlie", g(7)), place("d", "Delta", nil), place("e", "Echo", nil)]
        let expected = RatingOrder.ordered(ps, context: RatingContext()).map(\.id)
        #expect(expected == ["c", "a", "b", "d", "e"])
        var rng = SeededGenerator(seed: 20261222)
        for _ in 0..<20 {
            #expect(RatingOrder.ordered(ps.shuffled(using: &rng), context: RatingContext()).map(\.id) == expected)
        }
    }

    @Test func eachPlaceAppearsOnceEvenIfListedTwice() {
        let a = place("a", "Alpha", g(5))
        let out = RatingOrder.ordered([a, place("b", "Bravo", g(6)), a], context: RatingContext())
        #expect(out.map(\.id) == ["b", "a"])
    }

    @Test func emptyListGivesEmptyList() {
        #expect(RatingOrder.ordered([], context: RatingContext()).isEmpty)
    }

    @Test func aCountryContextUsesThatCountrysRatingForAMultiCountryPlace() {
        let multi = place("m", "Multi", countries: ["US", "CA"], rps: PlaceRatings(global: 1, country: ["US": 3, "CA": 9]))
        let other = place("o", "Other", rps: PlaceRatings(global: 10, country: ["US": 5]))
        #expect(RatingOrder.ordered([multi, other], context: RatingContext(country: "US")).map(\.id) == ["o", "m"])
        #expect(RatingOrder.ordered([multi, other], context: RatingContext(country: "CA")).map(\.id) == ["m", "o"],
                "CA rating 9 counts for the multi-country place; the other has no CA score and goes last")
        #expect(RatingOrder.ordered([multi, other], context: RatingContext()).map(\.id) == ["o", "m"], "worldwide uses g")
    }

    @Test func aGroupContextUsesTheGroupAxisNotTheGlobalOne() {
        let a = place("a", "Alpha", rps: PlaceRatings(global: 9, interest: [.waterfalls: 1]))
        let b = place("b", "Bravo", rps: PlaceRatings(global: 2, interest: [.waterfalls: 8]))
        let c = place("c", "Charlie", rps: PlaceRatings(global: 10))
        #expect(RatingOrder.ordered([a, b, c], context: RatingContext(group: .waterfalls)).map(\.id) == ["b", "a", "c"])
    }

    @Test func aCountryAndGroupContextUsesTheCrossAxis() {
        let a = place("a", "Alpha", rps: PlaceRatings(global: 9, country: ["US": 9], interest: [.waterfalls: 9], countryInterest: ["US": [.waterfalls: 1]]))
        let b = place("b", "Bravo", rps: PlaceRatings(countryInterest: ["US": [.waterfalls: 4], "CA": [.waterfalls: 9]]))
        let c = place("c", "Charlie", rps: PlaceRatings(global: 10, country: ["US": 10], interest: [.waterfalls: 10]))
        let ctx = RatingContext(country: "US", group: .waterfalls)
        #expect(RatingOrder.ordered([a, b, c], context: ctx).map(\.id) == ["b", "a", "c"])
    }

    @Test func orderingDoesNotFilterOrDropPlaces() {
        let ps = [place("a", "A", nil), place("b", "B", g(1)), place("c", "C", PlaceRatings(country: ["FR": 3]))]
        #expect(Set(RatingOrder.ordered(ps, context: RatingContext(country: "US", group: .caves)).map(\.id)) == ["a", "b", "c"])
    }

    // MARK: Rank "rank/N"

    @Test func rankIsThePositionInTheOrderedListOutOfItsSize() throws {
        let ps = [place("a", "Alpha", g(5)), place("b", "Bravo", g(9)), place("c", "Charlie", nil)]
        let ordered = RatingOrder.ordered(ps, context: RatingContext())
        let rb = try #require(RatingOrder.rank(of: ps[1], in: ordered))
        #expect(rb.position == 1 && rb.total == 3 && rb.label == "1/3")
        let rc = try #require(RatingOrder.rank(of: ps[2], in: ordered))
        #expect(rc.position == 3 && rc.total == 3 && rc.label == "3/3", "an unrated place is ranked after the rated ones")
    }

    @Test func tiedPlacesGetDistinctStablePositions() throws {
        let ps = [place("2", "Same", g(5)), place("1", "Same", g(5)), place("3", "Other", g(5))]
        let ordered = RatingOrder.ordered(ps, context: RatingContext())
        let positions = try ordered.map { try #require(RatingOrder.rank(of: $0, in: ordered)).position }
        #expect(positions == [1, 2, 3], "no shared ranks")
        #expect(ordered.map(\.id) == ["3", "1", "2"])
    }

    @Test func rankOfAPlaceNotInTheListIsNil() {
        let ordered = RatingOrder.ordered([place("a", "A", g(1))], context: RatingContext())
        #expect(RatingOrder.rank(of: place("zzz", "Z", g(1)), in: ordered) == nil)
    }
}

// MARK: - Bundled catalog invariant

/// Vacuous while no bundled place has `rps`; once data exists every key must be one the place can really have.
struct PlaceRatingsCatalogInvariantTests {
    @Test func everyBundledRpsKeyBelongsToThePlace() throws {
        let rated = try CatalogDataTests.load().places.filter { $0.rps != nil }
        for p in rated {
            let r = try #require(p.rps)
            var groups = Set(p.interests.compactMap { PlaceGroup(rawValue: $0.rawValue) })
            if p.hasBaseGroup { groups.insert(p.group) }
            let countries = Set(p.countryCodes)
            #expect(Set(r.country.keys).isSubset(of: countries), "\(p.id) c keys \(r.country.keys.sorted()) vs \(p.countryCodes)")
            #expect(Set(r.interest.keys).isSubset(of: groups), "\(p.id) i keys \(r.interest.keys.map(\.rawValue).sorted()) vs \(groups.map(\.rawValue).sorted())")
            #expect(Set(r.countryInterest.keys).isSubset(of: countries), "\(p.id) ci countries \(r.countryInterest.keys.sorted())")
            for (cc, byGroup) in r.countryInterest {
                #expect(Set(byGroup.keys).isSubset(of: groups), "\(p.id) ci[\(cc)] groups \(byGroup.keys.map(\.rawValue).sorted())")
            }
            var values: [Double] = Array(r.country.values) + Array(r.interest.values) + r.countryInterest.values.flatMap { Array($0.values) }
            if let g = r.global { values.append(g) }
            for v in values {
                #expect(v.isFinite && (0...10).contains(v), "\(p.id) value \(v) outside 0...10")
                #expect(abs(v * 100 - (v * 100).rounded()) < 1e-6, "\(p.id) value \(v) has more than two decimals")
            }
        }
    }
}

// MARK: - Helpers

private func place(_ id: String, _ name: String, countries: [String] = ["US"], rps: PlaceRatings?) -> Place {
    Place(id: id, name: name, countryCodes: countries, kind: .landmark, subtype: "tower", biome: .forest,
          latitude: 1, longitude: 2, rps: rps)
}
private func place(_ id: String, _ name: String, _ r: PlaceRatings?) -> Place { place(id, name, rps: r) }
private func g(_ v: Double?) -> PlaceRatings? { v.map { PlaceRatings(global: $0) } }

/// SplitMix64: a reproducible generator, so a shuffle failure can be replayed.
private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
