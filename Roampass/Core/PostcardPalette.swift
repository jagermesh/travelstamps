import Foundation

/// An sRGB colour, channels 0...1.
struct PostcardRGB: Equatable, Sendable {
    let red, green, blue: Double

    init(red: Double, green: Double, blue: Double) {
        self.red = red; self.green = green; self.blue = blue
    }

    init(hex: UInt32) {
        red = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
    }

    /// WCAG relative luminance: sRGB linearised, 0.2126 R + 0.7152 G + 0.0722 B.
    var luminance: Double {
        func lin(_ c: Double) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(red) + 0.7152 * lin(green) + 0.0722 * lin(blue)
    }
}

/// Statistics of the picture region under the Panorama plate (WCAG luminances of a 16 x 16 downsample, hue and saturation of the
/// mean colour).
struct PostcardRegionStats: Equatable, Sendable {
    var mean, p10, p90, hue, saturation: Double

    /// Mean, and the sorted values at index floor(0.10 n) / floor(0.90 n) (25 / 230 for 256). Luminances are clamped into 0...1
    /// (NaN is 0), the hue is wrapped into 0..<360 (NaN and infinity are 0), the saturation clamped to 0...1; empty input gives zeros.
    static func from(luminances: [Double], hue: Double, saturation: Double) -> PostcardRegionStats {
        let h = wrapHue(hue), s = unit(saturation)
        let values = luminances.map(unit).sorted()
        guard !values.isEmpty else { return PostcardRegionStats(mean: 0, p10: 0, p90: 0, hue: h, saturation: s) }
        let n = values.count
        let i10 = min(n - 1, Int((0.10 * Double(n)).rounded(.down))), i90 = min(n - 1, Int((0.90 * Double(n)).rounded(.down)))
        return PostcardRegionStats(mean: values.reduce(0, +) / Double(n), p10: values[i10], p90: values[i90], hue: h, saturation: s)
    }

    static func unit(_ v: Double) -> Double { v.isNaN ? 0 : min(1, max(0, v)) }

    static func wrapHue(_ v: Double) -> Double {
        guard v.isFinite else { return 0 }
        let w = v.truncatingRemainder(dividingBy: 360)
        let r = w < 0 ? w + 360 : w
        return r >= 360 ? 0 : r
    }
}

enum PostcardPaletteEntry: CaseIterable, Sendable {
    case paperWarm, paperCool

    fileprivate var colours: (fill: UInt32, ink: UInt32, accent: UInt32) {
        switch self {
        case .paperWarm: (0xFAF3E0, 0x0E1B33, 0x7D5A1A)
        case .paperCool: (0xEEF2F1, 0x14262E, 0x1F5E63)
        }
    }
}

/// The Panorama plate (frosted glass, always a pale paper tint): tint fill, name ink, location accent and tint opacity (0.28 to 0.46) chosen from the picture region (docs/art-style.md
/// "Postcard palette").
struct PostcardPalette: Equatable, Sendable {
    let entry: PostcardPaletteEntry
    let fill, ink, accent: PostcardRGB
    let opacity: Double

    /// Pale ink on a dark plate: the wordmark switches to its cream version.
    var lightInk: Bool { ink.luminance > 0.5 }

    static func == (a: PostcardPalette, b: PostcardPalette) -> Bool { a.entry == b.entry && a.opacity == b.opacity }

    /// (lighter + 0.05) / (darker + 0.05) of two relative luminances.
    static func contrast(_ a: Double, _ b: Double) -> Double { (max(a, b) + 0.05) / (min(a, b) + 0.05) }

    private init(_ entry: PostcardPaletteEntry, _ opacity: Double) {
        let c = entry.colours
        self.entry = entry
        fill = PostcardRGB(hex: c.fill); ink = PostcardRGB(hex: c.ink); accent = PostcardRGB(hex: c.accent)
        self.opacity = opacity
    }

    static func choose(_ raw: PostcardRegionStats) -> PostcardPalette {
        let mean = PostcardRegionStats.unit(raw.mean), p10 = PostcardRegionStats.unit(raw.p10), p90 = PostcardRegionStats.unit(raw.p90)
        let hue = PostcardRegionStats.wrapHue(raw.hue), sat = PostcardRegionStats.unit(raw.saturation)

        let neutral = sat < 0.12
        let warm = !neutral && (hue < 70 || hue >= 330)
        let candidates: [PostcardPaletteEntry] = (!neutral && !warm) ? [.paperCool, .paperWarm] : [.paperWarm, .paperCool]

        // The plate is frosted glass over a blurred copy of the picture, which narrows the local range: test the mean and the
        // half-way points to p10 and p90.
        let lo = mean - 0.5 * (mean - p10), hi = mean + 0.5 * (p90 - mean)
        let tested = [mean, lo, hi]
        for entry in candidates {
            let c = entry.colours
            let fillL = PostcardRGB(hex: c.fill).luminance, inkL = PostcardRGB(hex: c.ink).luminance, accL = PostcardRGB(hex: c.accent).luminance
            for opacity in [0.28, 0.34, 0.40, 0.46] {
                let ok = tested.allSatisfy { l in
                    let eff = opacity * fillL + (1 - opacity) * l
                    return contrast(inkL, eff) >= 4.5 && contrast(accL, eff) >= 3.0
                }
                if ok { return PostcardPalette(entry, opacity) }
            }
        }
        return PostcardPalette(.paperWarm, 0.46)
    }
}
