import Testing
import Foundation
@testable import TrailstampCore

struct StampTests {
    @Test func sameInputsGiveSameSpec() {
        let a = StampSpec.make(placeID: "wd:1", seed: 42)
        let b = StampSpec.make(placeID: "wd:1", seed: 42)
        #expect(a.template == b.template)
        #expect(a.ink == b.ink)
        #expect(a.rotation == b.rotation)
    }

    @Test func rotationStaysWithinSixDegrees() {
        for seed in 0..<600 {
            let r = StampSpec.make(placeID: "wd:\(seed % 7)", seed: seed).rotation
            #expect((-6.0...6.0).contains(r))
        }
    }

    @Test func allTemplatesAndInksOccurAcross600Seeds() {
        var templates = Set<StampTemplate>()
        var inks = Set<StampInk>()
        for seed in 0..<600 {
            let s = StampSpec.make(placeID: "wd:1", seed: seed)
            templates.insert(s.template)
            inks.insert(s.ink)
        }
        #expect(templates == Set([StampTemplate.doubleRing, .notchedRect, .oval, .octagon, .scalloped, .ticket]))
        #expect(inks == Set([StampInk.rust, .pine, .plum, .sky, .ink]))
    }

    @Test func rotationCoversBothSignsAndNearlyFullRange() {
        let rs = (0..<600).map { StampSpec.make(placeID: "wd:1", seed: $0).rotation }
        #expect(rs.contains { $0 < 0 } && rs.contains { $0 > 0 })
        #expect(Set(rs).count > 1)
        #expect(rs.min()! < -5)
        #expect(rs.max()! > 5)
    }

    // Golden values: stamps must look identical on every device and every launch.
    @Test(arguments: [
        ("wd:Q1234", 1, StampTemplate.scalloped, StampInk.sky, -1.66),
        ("wd:Q1234", 77, StampTemplate.scalloped, StampInk.ink, 0.79),
        ("tsp:abc", 12345, StampTemplate.ticket, StampInk.rust, -0.49),
    ])
    func goldenSpecs(placeID: String, seed: Int, template: StampTemplate, ink: StampInk, rotation: Double) {
        let s = StampSpec.make(placeID: placeID, seed: seed)
        #expect(s.template == template)
        #expect(s.ink == ink)
        #expect(abs(s.rotation - rotation) < 0.001)
    }

    @Test func differentPlaceIDsGiveDifferentSpecsForSameSeed() {
        var specs = Set<String>()
        for i in 0..<60 {
            let s = StampSpec.make(placeID: "wd:Q\(i)", seed: 5)
            specs.insert("\(s.template)-\(s.ink)-\(s.rotation)")
        }
        #expect(specs.count > 1)
    }

    @Test func inscriptionCollapsesBeforeCapping() {
        let input = String(repeating: "x", count: 20) + String(repeating: " ", count: 10) + "yyyyyyyy"
        #expect(Inscription.normalize(input) == String(repeating: "x", count: 20) + " yyy")
    }

    @Test func inscriptionCutAfterSpaceHasNoTrailingSpace() {
        let input = String(repeating: "x", count: 23) + " yyyy"
        #expect(Inscription.normalize(input) == String(repeating: "x", count: 23))
    }

    @Test func negativeSeedStillWorksAndIsDeterministic() {
        let a = StampSpec.make(placeID: "x", seed: -5)
        let b = StampSpec.make(placeID: "x", seed: -5)
        #expect(a.template == b.template && a.ink == b.ink)
        #expect((-6.0...6.0).contains(a.rotation))
    }

    @Test func inscriptionLongerThan24IsTruncated() {
        let s = String(repeating: "a", count: 40)
        #expect(Inscription.normalize(s) == String(repeating: "a", count: 24))
    }

    @Test func inscriptionOfExactly24IsUnchanged() {
        let s = String(repeating: "b", count: 24)
        #expect(Inscription.normalize(s) == s)
    }

    @Test func inscriptionTrimsWhitespaceAndNewlines() {
        #expect(Inscription.normalize("  \n hello \t\n") == "hello")
    }

    @Test func inscriptionCollapsesInnerWhitespaceRuns() {
        #expect(Inscription.normalize("a   b \n\t c") == "a b c")
    }

    @Test func inscriptionNormalizesBeforeTruncating() {
        // 3 leading spaces + 30 x: trimmed first, then cut to 24.
        #expect(Inscription.normalize("   " + String(repeating: "x", count: 30)) == String(repeating: "x", count: 24))
    }

    @Test func blankInscriptionBecomesEmpty() {
        #expect(Inscription.normalize("  \n ") == "")
        #expect(Inscription.normalize("") == "")
    }
}

struct EntitlementsTests {
    @Test func proFeaturesListsAllFour() {
        #expect(Set(ProFeature.allCases) == Set([ProFeature.friendFeed, .printedBook, .stickerPrints, .extraStampThemes]))
        #expect(ProFeature.allCases.count == 4)
    }

    @Test func noFeatureIsAvailableInThisVersion() {
        for f in ProFeature.allCases { #expect(Entitlements.isAvailable(f) == false) }
    }
}
