import Testing
import Foundation
@testable import RoampassCore

// Owner report: in a list, neighbouring places show the SAME generic picture (e.g. serial UNESCO components, biome "historic", boreal latitude,
// 3 variants). Reordering (`ArtSpread`) cannot help when every place of a run has the same group. The variant must then depend on the list.
//
// Core API assumed (new, in Roampass/Core/Climate.swift, next to `pick(for:available:)`):
//
//   extension GenericArtChoice {
//       /// One entry per place, same order. nil where the place has no generic art (`hasOwnArt(place)` or no category/files).
//       /// `after` is the choice shown just before the first place (last item of the previous page).
//       static func pickSequence(for places: [Place], after: GenericArtChoice? = nil,
//                                hasOwnArt: (Place) -> Bool = { _ in false },
//                                available: [String: [Int]]) -> [GenericArtChoice?]
//   }
//
//  - Category and climate of each entry are exactly those of `pick(for:available:)`; only the variant may differ from it.
//  - Two neighbouring entries never name the same file (category, climate, variant) when that category/climate has >= 2 variants.
//    A nil entry separates (nil never conflicts). Deterministic. A place whose pick does not clash with its neighbours keeps its
//    `pick(for:available:)` variant.
struct GenericArtNeighbourTests {
    private func place(_ id: String, subtype: String = "world_heritage", biome: String = "historic", lat: Double = 55) throws -> Place {
        let json = "{\"id\":\"\(id)\",\"name\":\"N \(id)\",\"countryCodes\":[\"FI\"],\"kind\":\"landmark\","
            + "\"subtype\":\"\(subtype)\",\"biome\":\"\(biome)\",\"latitude\":\(lat),\"longitude\":0}"
        return try #require(try TestFixtures.catalog(places: [json]).places.first)
    }
    private func places(_ n: Int, prefix: String = "wd:Q", start: Int = 1000, biome: String = "historic", lat: Double = 55) throws -> [Place] {
        try (0..<n).map { try place("\(prefix)\(start + $0)", biome: biome, lat: lat) }
    }
    private let three: [String: [Int]] = ["historic_boreal": [1, 2, 3]]

    private func clashes(_ r: [GenericArtChoice?]) -> [Int] {
        (1..<max(r.count, 1)).filter { r[$0] != nil && r[$0] == r[$0 - 1] }
    }

    @Test func aRunOfSameGroupPlacesWithThreeVariantsHasNoAdjacentDuplicate() throws {
        for n in [4, 5, 8, 12, 40] {
            let r = GenericArtChoice.pickSequence(for: try places(n), available: three)
            #expect(r.count == n)
            #expect(r.allSatisfy { $0 != nil })
            #expect(clashes(r).isEmpty, "n=\(n) clashes at \(clashes(r))")
        }
    }

    @Test func aRunOfPlacesWhoseSinglePickIsTheSameVariantHasNoAdjacentDuplicate() throws {
        // Ids proven to collide under the plain rule (every plain pick is variant 3), in several run lengths.
        var same: [Place] = []
        var i = 60_000
        while same.count < 12 {
            let p = try place("wd:Q\(i)")
            if GenericArtChoice.pick(for: p, available: three)?.variant == 3 { same.append(p) }
            i += 1
        }
        for n in [2, 3, 5, 12] {
            let r = GenericArtChoice.pickSequence(for: Array(same.prefix(n)), available: three)
            #expect(clashes(r).isEmpty, "n=\(n) clashes at \(clashes(r))")
            #expect(r.allSatisfy { $0 != nil })
        }
    }

    @Test func twoVariantsAlternate() throws {
        let r = GenericArtChoice.pickSequence(for: try places(9), available: ["historic_boreal": [1, 2]])
        #expect(clashes(r).isEmpty)
    }

    @Test func manyIdsWhoseSinglePickCollidesAreSeparated() throws {
        // Find ids that hash to the same variant today, so the old rule gives adjacent duplicates.
        var same: [Place] = []
        var i = 0
        while same.count < 6 {
            let p = try place("wd:Q\(i)")
            if GenericArtChoice.pick(for: p, available: three)?.variant == 1 { same.append(p) }
            i += 1
        }
        let r = GenericArtChoice.pickSequence(for: same, available: three)
        #expect(clashes(r).isEmpty, "clashes at \(clashes(r))")
    }

    @Test func oneVariantRepeatsBecauseItMust() throws {
        let r = GenericArtChoice.pickSequence(for: try places(4), available: ["historic_boreal": [7]])
        #expect(r.count == 4)
        #expect(r.allSatisfy { $0?.variant == 7 && $0?.biome == "historic" && $0?.climate == .boreal })
    }

    @Test func categoryAndClimateMatchThePlainPick() throws {
        let ps = try places(10)
        let avail = ["historic_boreal": [1, 2, 3], "historic_temperate": [1, 2]]
        let r = GenericArtChoice.pickSequence(for: ps, available: avail)
        for (p, c) in zip(ps, r) {
            let plain = try #require(GenericArtChoice.pick(for: p, available: avail))
            #expect(c?.biome == plain.biome && c?.climate == plain.climate)
            #expect(c.map { avail["\($0.biome)_\($0.climate.rawValue)"]!.contains($0.variant) } == true)
        }
    }

    @Test func placesWhosePickDoesNotClashKeepIt() throws {
        let ps = try places(30)
        let plain = try ps.map { try #require(GenericArtChoice.pick(for: $0, available: three)) }
        let r = GenericArtChoice.pickSequence(for: ps, available: three)
        for i in 0..<ps.count where i == 0 || plain[i] != plain[i - 1] {
            if i > 0, r[i - 1] != plain[i - 1] { continue }   // the neighbour moved: this one may follow
            #expect(r[i] == plain[i], "place \(i) had no clash and keeps its variant")
        }
        #expect(r[0] == plain[0], "the first place never moves")
    }

    @Test func aSinglePlaceKeepsItsPlainPick() throws {
        let p = try place("wd:Q42")
        #expect(GenericArtChoice.pickSequence(for: [p], available: three) == [GenericArtChoice.pick(for: p, available: three)])
        #expect(GenericArtChoice.pickSequence(for: [], available: three).isEmpty)
    }

    @Test func deterministic() throws {
        let ps = try places(25)
        #expect(GenericArtChoice.pickSequence(for: ps, available: three) == GenericArtChoice.pickSequence(for: ps, available: three))
    }

    @Test func ownArtAndNoArtPlacesGetNilAndDoNotDisturbOthers() throws {
        let ps = try places(6)
        let own = Set([ps[2].id])
        let r = GenericArtChoice.pickSequence(for: ps, hasOwnArt: { own.contains($0.id) }, available: three)
        #expect(r[2] == nil)
        #expect(r.enumerated().allSatisfy { $0.offset == 2 || $0.element != nil })
        #expect(clashes(r).isEmpty)
        let none = GenericArtChoice.pickSequence(for: ps, available: [:])
        #expect(none.allSatisfy { $0 == nil })
    }

    /// First id (searching upwards) whose plain pick in `available` has the given variant.
    private func placeWithPlainPick(_ variant: Int, available: [String: [Int]], startingAt: Int = 20_000) throws -> Place {
        var i = startingAt
        while true {
            let p = try place("wd:Q\(i)")
            if GenericArtChoice.pick(for: p, available: available)?.variant == variant { return p }
            i += 1
        }
    }

    @Test func theFirstPlaceAvoidsTheLastPictureOfThePreviousPage() throws {
        // The first place's plain pick IS `after`, so only the sequence rule can move it.
        let after = GenericArtChoice(biome: "historic", climate: .boreal, variant: 2)
        let colliding = try placeWithPlainPick(2, available: three)
        #expect(GenericArtChoice.pick(for: colliding, available: three) == after)
        let rest = try places(7, start: 5000)
        let next = GenericArtChoice.pickSequence(for: [colliding] + rest, after: after, available: three)
        #expect(next.first != after)
        #expect(next.first??.biome == "historic" && next.first??.climate == .boreal)
        #expect(clashes(next).isEmpty)
        // Without `after` the same place keeps its plain pick.
        #expect(GenericArtChoice.pickSequence(for: [colliding], after: nil, available: three).first == after)
    }

    @Test func aOneVariantListCannotAvoidThePreviousPage() throws {
        let one = ["historic_boreal": [7]]
        let after = GenericArtChoice(biome: "historic", climate: .boreal, variant: 7)
        let r = GenericArtChoice.pickSequence(for: try places(3), after: after, available: one)
        #expect(r.allSatisfy { $0 == after })
    }

    @Test func aNilPreviousPageChoiceChangesNothing() throws {
        let ps = try places(10)
        #expect(GenericArtChoice.pickSequence(for: ps, after: nil, available: three) == GenericArtChoice.pickSequence(for: ps, available: three))
    }

    @Test func aPreviousChoiceOfAnotherGroupChangesNothing() throws {
        let ps = try places(10)
        let other = GenericArtChoice(biome: "forest", climate: .boreal, variant: 1)
        #expect(GenericArtChoice.pickSequence(for: ps, after: other, available: three) == GenericArtChoice.pickSequence(for: ps, available: three))
    }

    @Test func aNilEntryResetsThePreviousPick() throws {
        // [A, own, A'] where A and A' have the same plain pick: the own-art place in between separates them, both keep it.
        let a = try placeWithPlainPick(1, available: three)
        let a2 = try placeWithPlainPick(1, available: three, startingAt: 40_000)
        let mid = try place("wd:Q777")
        let r = GenericArtChoice.pickSequence(for: [a, mid, a2], hasOwnArt: { $0.id == mid.id }, available: three)
        let plain = GenericArtChoice.pick(for: a, available: three)
        #expect(r[0] == plain)
        #expect(r[1] == nil)
        #expect(r[2] == plain, "the nil entry reset the previous pick, so the third place keeps its plain pick")
    }

    @Test func aPlaceWithAnEmptyVariantListGetsNilAndResetsThePreviousPick() throws {
        let a = try placeWithPlainPick(1, available: three)
        let a2 = try placeWithPlainPick(1, available: three, startingAt: 40_000)
        let noArt = try place("wd:Q888", biome: "forest")   // category forest_boreal has no files at all
        let avail = ["historic_boreal": [1, 2, 3], "forest_boreal": []]
        let r = GenericArtChoice.pickSequence(for: [a, noArt, a2], available: avail)
        #expect(r[1] == nil)
        #expect(r[0] == GenericArtChoice.pick(for: a, available: avail))
        #expect(r[2] == GenericArtChoice.pick(for: a2, available: avail))
    }

    @Test func aDuplicateVariantListCannotSeparateNeighbours() throws {
        // [1, 1] has two entries but one picture: the intended behaviour is that the same file repeats (no other file exists).
        let dup = ["historic_boreal": [1, 1]]
        let r = GenericArtChoice.pickSequence(for: try places(5), available: dup)
        #expect(r.count == 5)
        #expect(r.allSatisfy { $0?.variant == 1 })
    }

    @Test func differentGroupsMixedInOneListNeverClash() throws {
        var ps: [Place] = []
        for i in 0..<60 { ps.append(try place("wd:Q\(9000 + i)", biome: i % 3 == 0 ? "forest" : "historic", lat: i % 5 == 0 ? 40 : 55)) }
        let avail = ["historic_boreal": [1, 2, 3], "historic_temperate": [1, 2], "forest_temperate": [1, 2, 3], "forest_boreal": [1, 2]]
        let r = GenericArtChoice.pickSequence(for: ps, available: avail)
        #expect(clashes(r).isEmpty, "clashes at \(clashes(r))")
    }
}
