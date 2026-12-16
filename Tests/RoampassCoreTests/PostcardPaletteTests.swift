import Testing
import Foundation
@testable import RoampassCore

/// Panorama plate (frosted glass) colours chosen from the picture region under the plate. The spec is docs/art-style.md, section
/// "Postcard palette"; every constant there wins. Two entries only (the four dark ink plates were removed on 2026-12-15).
/// `opacity` is the tint opacity: 0.28, 0.34, 0.40, 0.46 ascending; the fallback is paperWarm at 0.46.
///
/// Core API (pure Swift in Roampass/Core/PostcardPalette.swift):
///  - `struct PostcardRGB { let red, green, blue: Double /* 0...1 */; init(hex: UInt32); var luminance: Double /* WCAG relative */ }`
///  - `struct PostcardRegionStats: Equatable { mean, p10, p90, hue, saturation: Double; init(mean:p10:p90:hue:saturation:);
///       static func from(luminances: [Double], hue: Double, saturation: Double) -> PostcardRegionStats }`
///    (p10 / p90 at sorted index floor(0.10 n) / floor(0.90 n), i.e. 25 / 230 of 256; luminances clamped to 0...1, NaN -> 0; hue
///    wrapped into 0..<360, NaN and infinity -> 0; saturation clamped; an empty list gives zeros.)
///  - `enum PostcardPaletteEntry: CaseIterable { case paperWarm, paperCool }` (exactly these two, in this order).
///  - `struct PostcardPalette { entry, fill, ink, accent, opacity; var lightInk: Bool /* ink.luminance > 0.5: always false now */;
///       static func choose(_:) -> PostcardPalette; static func contrast(_ a: Double, _ b: Double) -> Double }`
///
/// The rule tests use `lo = mean - 0.5 (mean - p10)` and `hi = mean + 0.5 (p90 - mean)` besides `mean` (blurred glass narrows the range).
/// There is no split at mean 0.45 any more: the candidate order depends only on the hue class.
///
/// Reachability (independent reference, plus the argument in the doc): both inks are dark, so the accent is the binding constraint, and
/// paperCool at 0.46 passes for every luminance from 0 to 1 (Leff >= 0.405, accent contrast >= 3.2). So some pair always passes and the
/// fallback is unreachable. Its result (paperWarm at 0.46) is also a normal outcome of the ladder, so the output cannot tell the two
/// apart; the tests pin the argument instead (the chosen pair always passes, and paperCool at 0.46 passes over any picture).
struct PostcardPaletteTests {
    typealias S = PostcardRegionStats
    typealias P = PostcardPalette
    typealias E = PostcardPaletteEntry

    private static let table: [(E, UInt32, UInt32, UInt32)] = [
        (.paperWarm, 0xFAF3E0, 0x0E1B33, 0x7D5A1A), (.paperCool, 0xEEF2F1, 0x14262E, 0x1F5E63),
    ]
    private static let steps = [0.28, 0.34, 0.40, 0.46]

    private static func hex(_ c: PostcardRGB) -> UInt32 {
        func b(_ v: Double) -> UInt32 { UInt32((v * 255).rounded()) }
        return b(c.red) << 16 | b(c.green) << 8 | b(c.blue)
    }

    private static func stats(_ mean: Double, _ p10: Double, _ p90: Double, _ hue: Double = 30, _ sat: Double = 0.5) -> S {
        S(mean: mean, p10: p10, p90: p90, hue: hue, saturation: sat)
    }

    /// A calm region: all three luminances equal.
    private static func calm(_ mean: Double, _ hue: Double = 30, _ sat: Double = 0.5) -> S { stats(mean, mean, mean, hue, sat) }

    private func expect(_ s: S, _ e: E, _ opacity: Double, _ note: String = "", sourceLocation: SourceLocation = #_sourceLocation) {
        let p = P.choose(s)
        #expect(p.entry == e && abs(p.opacity - opacity) < 1e-9, "\(note): got \(p.entry) at \(p.opacity), want \(e) at \(opacity)", sourceLocation: sourceLocation)
    }

    // MARK: Helpers

    @Test func hexInitAndLuminanceFollowWCAG() {
        let c = PostcardRGB(hex: 0xF5ECD5)
        #expect(abs(c.red - 245.0 / 255) < 1e-12 && abs(c.green - 236.0 / 255) < 1e-12 && abs(c.blue - 213.0 / 255) < 1e-12)
        #expect(abs(PostcardRGB(hex: 0xFFFFFF).luminance - 1) < 1e-9 && abs(PostcardRGB(hex: 0x000000).luminance) < 1e-9)
        #expect(abs(PostcardRGB(hex: 0xFF0000).luminance - 0.2126) < 1e-4)
        #expect(abs(PostcardRGB(hex: 0x00FF00).luminance - 0.7152) < 1e-4)
        #expect(abs(PostcardRGB(hex: 0x0000FF).luminance - 0.0722) < 1e-4)
    }

    @Test func contrastIsTheWCAGRatio() {
        #expect(abs(P.contrast(1, 0) - 21) < 1e-9 && abs(P.contrast(0, 1) - 21) < 1e-9)
        #expect(abs(P.contrast(0.5, 0.5) - 1) < 1e-12)
        #expect(abs(P.contrast(0.25, 0.05) - 3) < 1e-9, "(0.25 + 0.05) / (0.05 + 0.05)")
        #expect(abs(P.contrast(0.9, 0.1) - 0.95 / 0.15) < 1e-9)
    }

    @Test func fromLuminancesUsesIndex25AndIndex230() {
        let ramp = (0..<256).map { Double($0) / 255 }
        let s = S.from(luminances: ramp.reversed(), hue: 200, saturation: 0.5)
        #expect(abs(s.p10 - 25.0 / 255) < 1e-12 && abs(s.p90 - 230.0 / 255) < 1e-12, "the order of the input does not matter")
        #expect(abs(s.mean - 0.5) < 1e-12 && s.hue == 200 && s.saturation == 0.5)
        let shuffled = ramp.enumerated().sorted { ($0.offset * 37) % 256 < ($1.offset * 37) % 256 }.map(\.element)
        #expect(S.from(luminances: shuffled, hue: 0, saturation: 0) == S.from(luminances: ramp, hue: 0, saturation: 0))
    }

    @Test func fromLuminancesOfConstantEmptySingleAndInvalidInput() {
        let c = S.from(luminances: Array(repeating: 0.3, count: 256), hue: 0, saturation: 0)
        #expect(abs(c.mean - 0.3) < 1e-12 && c.p10 == 0.3 && c.p90 == 0.3)
        let empty = S.from(luminances: [], hue: 10, saturation: 0.2)
        #expect(empty.mean == 0 && empty.p10 == 0 && empty.p90 == 0)
        let one = S.from(luminances: [0.7], hue: 0, saturation: 0)
        #expect(one.mean == 0.7 && one.p10 == 0.7 && one.p90 == 0.7)
        let wild = S.from(luminances: [.nan, -3, 7, .infinity, 0.5], hue: .nan, saturation: .infinity)
        for v in [wild.mean, wild.p10, wild.p90] { #expect(v.isFinite && (0...1).contains(v)) }
        #expect(wild.hue == 0 && wild.saturation.isFinite && (0...1).contains(wild.saturation))
        #expect(S.from(luminances: [0.5], hue: 365, saturation: 2).hue == 5 && S.from(luminances: [0.5], hue: -10, saturation: -1).hue == 350)
        #expect(S.from(luminances: [0.5], hue: 0, saturation: 2).saturation == 1 && S.from(luminances: [0.5], hue: 0, saturation: -1).saturation == 0)
    }

    // MARK: The entries

    @Test func thereAreTwoEntriesPaperWarmThenPaperCool() {
        #expect(E.allCases == [.paperWarm, .paperCool])
    }

    @Test func theEntriesHaveExactlyTheDocsColours() {
        for (e, region) in [(E.paperWarm, Self.calm(0.3, 30)), (.paperCool, Self.calm(0.3, 200))] {
            let row = Self.table.first { $0.0 == e }!
            let p = P.choose(region)
            #expect(p.entry == e, "\(e): reached \(p.entry)")
            #expect(Self.hex(p.fill) == row.1 && Self.hex(p.ink) == row.2 && Self.hex(p.accent) == row.3, "\(e)")
            #expect(!p.lightInk && p.lightInk == (p.ink.luminance > 0.5), "both entries carry dark ink")
        }
    }

    // MARK: The doc's sample pictures

    @Test(arguments: [
        ("Uluru", 0.403, 0.340, 0.478, 221.0, 0.40, PostcardPaletteEntry.paperCool, 0.28),
        ("Lake (Tahoe winter)", 0.294, 0.189, 0.407, 213.0, 0.36, .paperCool, 0.28),
        ("Great Smoky (three-line sample)", 0.405, 0.247, 0.552, 358.0, 0.16, .paperWarm, 0.28),
        ("dark cave (lo 0.184 fails 0.28 and 0.34)", 0.260, 0.108, 0.433, 28.0, 0.61, .paperWarm, 0.40),
        ("glacier", 0.513, 0.299, 0.711, 208.0, 0.41, .paperCool, 0.28),
        ("desert", 0.263, 0.155, 0.344, 217.0, 0.43, .paperCool, 0.28),
        ("Yosemite", 0.397, 0.161, 0.599, 225.0, 0.13, .paperCool, 0.28),
    ])
    func theSamplePicturesGiveTheDocsPlates(_ row: (String, Double, Double, Double, Double, Double, PostcardPaletteEntry, Double)) {
        expect(Self.stats(row.1, row.2, row.3, row.4, row.5), row.6, row.7, row.0)
    }

    // MARK: Class boundaries (observable through the order of the two plates)

    @Test(arguments: [
        (0.1199, PostcardPaletteEntry.paperWarm), (0.12, .paperCool), (0.0, .paperWarm), (1.0, .paperCool),
    ])
    func saturationBelow012IsNeutralAndFrom012UpTheHueDecides(_ row: (Double, PostcardPaletteEntry)) {
        // hue 200 is cool when coloured; below 0.12 every hue is neutral and neutral prefers paperWarm.
        for mean in [0.3, 0.6] { expect(Self.calm(mean, 200, row.0), row.1, 0.28, "sat \(row.0), mean \(mean)") }
    }

    @Test(arguments: [
        (0.0, PostcardPaletteEntry.paperWarm), (30.0, .paperWarm), (69.99, .paperWarm), (70.0, .paperCool), (160.0, .paperCool),
        (260.0, .paperCool), (260.01, .paperCool), (300.0, .paperCool), (329.99, .paperCool), (330.0, .paperWarm), (359.99, .paperWarm),
    ])
    func warmHuesAreBelow70AndFrom330AndEveryOtherHueGivesPaperCoolFirst(_ row: (Double, PostcardPaletteEntry)) {
        for mean in [0.3, 0.6] { expect(Self.calm(mean, row.0), row.1, 0.28, "hue \(row.0), mean \(mean)") }
    }

    @Test func theBoundaryBetweenCoolAndVioletCannotBeSeenInTheOutput() {
        // cool (70...260) and violet (260 < hue < 330) now have the same order, paperCool then paperWarm.
        for hue in [259.99, 260.0, 260.01, 261] { expect(Self.calm(0.3, hue), .paperCool, 0.28, "hue \(hue)") }
    }

    @Test func hueWrapsBeforeTheClassIsTaken() {
        expect(Self.calm(0.3, 200 + 360), .paperCool, 0.28)
        expect(Self.calm(0.3, 200 - 360), .paperCool, 0.28)
        expect(Self.calm(0.3, 30 + 720), .paperWarm, 0.28)
        expect(Self.calm(0.3, -30), .paperWarm, 0.28, "-30 = 330 is warm")
    }

    @Test func thereIsNoSplitAtMean045() {
        for mean in [0.4499, 0.45, 0.4501] {
            expect(Self.calm(mean, 30), .paperWarm, 0.28, "mean \(mean)"); expect(Self.calm(mean, 200), .paperCool, 0.28, "mean \(mean)")
        }
        for hue in [30.0, 200, 300] {
            for mean in stride(from: 0.3, through: 1.0, by: 0.05) {
                let p = P.choose(Self.calm(mean, hue))
                #expect(abs(p.opacity - 0.28) < 1e-9 && p.entry == (hue == 30 ? .paperWarm : .paperCool), "mean \(mean), hue \(hue): a light picture keeps its light plate")
            }
        }
    }

    // MARK: Opacity steps (the doc's per-entry minimum lo at 0.28 / 0.34 / 0.40 / 0.46)

    @Test(arguments: [
        // paperWarm needs lo >= 0.279 / 0.223 / 0.155 / 0.073; below 0.0728 the warm region falls to paperCool (0.46 below 0.0397, else 0.40).
        (1.0, 30.0, PostcardPaletteEntry.paperWarm, 0.28), (0.2794, 30.0, .paperWarm, 0.28), (0.2788, 30.0, .paperWarm, 0.34),
        (0.2230, 30.0, .paperWarm, 0.34), (0.2225, 30.0, .paperWarm, 0.40), (0.1556, 30.0, .paperWarm, 0.40), (0.1550, 30.0, .paperWarm, 0.46),
        (0.0730, 30.0, .paperWarm, 0.46), (0.0725, 30.0, .paperCool, 0.40), (0.0399, 30.0, .paperCool, 0.40), (0.0395, 30.0, .paperCool, 0.46),
        (0.0, 30.0, .paperCool, 0.46),
        // paperCool needs lo >= 0.180 / 0.116 / 0.040 / none.
        (1.0, 200.0, .paperCool, 0.28), (0.1801, 200.0, .paperCool, 0.28), (0.1795, 200.0, .paperCool, 0.34), (0.1166, 200.0, .paperCool, 0.34),
        (0.1155, 200.0, .paperCool, 0.40), (0.0399, 200.0, .paperCool, 0.40), (0.0395, 200.0, .paperCool, 0.46), (0.0, 200.0, .paperCool, 0.46),
    ])
    func theTintOpacityStepsUpWhereTheAccentContrastRunsOut(_ row: (Double, Double, PostcardPaletteEntry, Double)) {
        expect(Self.calm(row.0, row.1), row.2, row.3, "mean \(row.0), hue \(row.1)")
    }

    // MARK: lo and hi

    @Test(arguments: [(0.0, 0.46), (0.2, 0.34), (0.255, 0.34), (0.262, 0.28), (0.27, 0.28), (0.3, 0.28)])
    func theTestedLowIsHalfWayBetweenTheMeanAndP10(_ row: (Double, Double)) {
        // mean 0.3, warm: lo = 0.15 + 0.5 p10 must reach 0.2791 for the first step, so p10 >= 0.2582. Using p10 itself would need
        // p10 >= 0.2791 and give 0.34 at p10 = 0.27.
        expect(Self.stats(0.3, row.0, 0.3), .paperWarm, row.1, "p10 \(row.0)")
    }

    @Test func aLowerP10NeverNeedsAWeakerTintAndP90OnlyMattersThroughHi() {
        var previous = 0.0
        for p10 in stride(from: 0.3, through: 0.0, by: -0.01) {
            let o = P.choose(Self.stats(0.3, p10, 0.3)).opacity
            #expect(o >= previous - 1e-9, "p10 \(p10)")
            previous = o
        }
        for p90 in stride(from: 0.3, through: 1.0, by: 0.05) {
            #expect(P.choose(Self.stats(0.3, 0.3, p90)).opacity == 0.28, "a brighter top never needs a stronger tint here: p90 \(p90)")
        }
    }

    // MARK: Reference rule and properties

    private static let grid: [S] = {
        var out: [S] = []
        let hues = [0.0, 30, 69.99, 70, 160, 260, 260.01, 300, 329.99, 330, 359]
        for mean in stride(from: 0.0, through: 1.0, by: 0.025) {
            for (a, b) in [(0.0, 0.0), (0.02, 0.02), (0.1, 0.1), (0.25, 0.25), (0.5, 0.5), (1.0, 1.0)] {
                for sat in [0.0, 0.1199, 0.12, 0.5, 1.0] {
                    for h in hues {
                        let lo = max(0, mean - a), hi = min(1, mean + b)
                        out.append(S(mean: mean, p10: lo, p90: hi, hue: h, saturation: sat))
                    }
                }
            }
        }
        return out
    }()

    /// Independent restatement of the doc's rule, used only to compare the grid.
    private static func reference(_ s: S) -> (E, Double) {
        func lum(_ v: UInt32) -> Double { PostcardRGB(hex: v).luminance }
        let neutral = s.saturation < 0.12
        let warm = s.hue < 70 || s.hue >= 330
        let order: [E] = !neutral && !warm ? [.paperCool, .paperWarm] : [.paperWarm, .paperCool]
        let lo = s.mean - 0.5 * (s.mean - s.p10), hi = s.mean + 0.5 * (s.p90 - s.mean)
        for e in order {
            let row = table.first { $0.0 == e }!
            for op in steps {
                let ok = [s.mean, lo, hi].allSatisfy { l in
                    let eff = op * lum(row.1) + (1 - op) * l
                    return PostcardPalette.contrast(lum(row.2), eff) >= 4.5 && PostcardPalette.contrast(lum(row.3), eff) >= 3.0
                }
                if ok { return (e, op) }
            }
        }
        return (.paperWarm, 0.46)
    }

    @Test func theChoiceMatchesTheDocsRuleOverAGridOfRegions() {
        for s in Self.grid {
            let p = P.choose(s)
            let (e, op) = Self.reference(s)
            #expect(p.entry == e && abs(p.opacity - op) < 1e-9, "\(s): got \(p.entry) \(p.opacity), want \(e) \(op)")
        }
    }

    @Test func everyEntryAndEveryTintStepIsReachable() {
        var seen = Set<String>()
        for s in Self.grid { let p = P.choose(s); seen.insert("\(p.entry) \(p.opacity)") }
        let want = Set(["paperWarm", "paperCool"].flatMap { e in Self.steps.map { "\(e) \($0)" } })
        // paperWarm at 0.46 is a normal outcome (a warm region with lo from 0.073), so all eight pairs occur.
        #expect(seen == want, "pairs on the grid: \(seen.sorted())")
    }

    @Test func paperCoolAtTheStrongestTintPassesOverAnyPictureSoTheFallbackIsUnreachable() {
        let p = P.choose(Self.calm(0, 200))
        #expect(p.entry == .paperCool && p.opacity == 0.46, "a black picture needs the strongest tint of paperCool")
        for l in stride(from: 0.0, through: 1.0, by: 0.01) {
            let eff = 0.46 * p.fill.luminance + (1 - 0.46) * l
            #expect(P.contrast(p.ink.luminance, eff) >= 4.5 && P.contrast(p.accent.luminance, eff) >= 3.0, "L \(l)")
        }
    }

    @Test func noRegionNeedsTheFallback() {
        // Every (mean, p10, p90) on a fine grid, inconsistent ones included (p10 > p90, a mean outside them): the chosen pair passes.
        for m in stride(from: 0.0, through: 1.0, by: 0.02) {
            for a in stride(from: 0.0, through: 1.0, by: 0.1) {
                for b in stride(from: 0.0, through: 1.0, by: 0.1) {
                    for (h, sat) in [(30.0, 0.5), (200.0, 0.5), (300.0, 0.5), (0.0, 0.0)] {
                        let s = Self.stats(m, a, b, h, sat)
                        let p = P.choose(s)
                        let lo = m - 0.5 * (m - a), hi = m + 0.5 * (b - m)
                        let pass = [m, lo, hi].allSatisfy { l in
                            let eff = p.opacity * p.fill.luminance + (1 - p.opacity) * l
                            return P.contrast(p.ink.luminance, eff) >= 4.5 - 1e-9 && P.contrast(p.accent.luminance, eff) >= 3.0 - 1e-9
                        }
                        #expect(pass, "\(s): \(p.entry) at \(p.opacity)")
                    }
                }
            }
        }
    }

    @Test func choosingIsDeterministic() {
        for s in Self.grid.prefix(500) {
            let a = P.choose(s), b = P.choose(s)
            #expect(a.entry == b.entry && a.opacity == b.opacity && Self.hex(a.ink) == Self.hex(b.ink) && Self.hex(a.fill) == Self.hex(b.fill))
        }
    }

    @Test func theOutputColoursAreAlwaysTheEntrysOwn() {
        for s in Self.grid.prefix(800) {
            let p = P.choose(s)
            let row = Self.table.first { $0.0 == p.entry }!
            #expect(Self.hex(p.fill) == row.1 && Self.hex(p.ink) == row.2 && Self.hex(p.accent) == row.3 && !p.lightInk)
        }
    }

    // MARK: Invalid input

    @Test func nanAndOutOfRangeStatsAreClampedSafely() {
        let nan = Double.nan
        let weird: [S] = [
            S(mean: nan, p10: nan, p90: nan, hue: nan, saturation: nan), S(mean: -5, p10: -5, p90: -5, hue: -720, saturation: -2),
            S(mean: 9, p10: 9, p90: 9, hue: 1_000, saturation: 9), S(mean: .infinity, p10: -.infinity, p90: .infinity, hue: .infinity, saturation: .infinity),
            S(mean: 0.5, p10: 0.9, p90: 0.1, hue: 200, saturation: 0.5),
        ]
        for s in weird {
            let p = P.choose(s)
            #expect(Self.steps.contains { abs($0 - p.opacity) < 1e-9 }, "\(s)")
        }
        #expect(P.choose(weird[1]).entry == P.choose(Self.calm(0, 0, 0)).entry && P.choose(weird[1]).opacity == P.choose(Self.calm(0, 0, 0)).opacity)
        #expect(P.choose(weird[0]).opacity == P.choose(Self.calm(0, 0, 0)).opacity, "NaN reads as 0")
        #expect(P.choose(weird[2]).entry == P.choose(Self.calm(1, 1_000 - 720, 1)).entry, "above 1 reads as 1, hue 1000 = 280")
    }
}
