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

    @Test func theFirstPlaceAvoidsTheLastPictureOfThePreviousPage() throws {
        let ps = try places(8)
        let first = GenericArtChoice.pickSequence(for: ps, available: three)
        let last = try #require(first.last ?? nil)
        let next = GenericArtChoice.pickSequence(for: try places(8, start: 5000), after: last, available: three)
        #expect(next.first != last)
        #expect(clashes(next).isEmpty)
    }

    @Test func differentGroupsMixedInOneListNeverClash() throws {
        var ps: [Place] = []
        for i in 0..<60 { ps.append(try place("wd:Q\(9000 + i)", biome: i % 3 == 0 ? "forest" : "historic", lat: i % 5 == 0 ? 40 : 55)) }
        let avail = ["historic_boreal": [1, 2, 3], "historic_temperate": [1, 2], "forest_temperate": [1, 2, 3], "forest_boreal": [1, 2]]
        let r = GenericArtChoice.pickSequence(for: ps, available: avail)
        #expect(clashes(r).isEmpty, "clashes at \(clashes(r))")
    }
}
