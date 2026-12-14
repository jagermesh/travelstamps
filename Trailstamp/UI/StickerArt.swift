import SwiftUI

/// Small deterministic generator (splitmix64) seeded from a place ID.
struct SeededRandom {
    private var state: UInt64
    init(_ text: String, salt: UInt64 = 0) {
        var h: UInt64 = 0xcbf29ce484222325
        for b in text.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        state = h ^ salt
    }
    mutating func next() -> Double {
        state = state &+ 0x9e3779b97f4a7c15
        var x = state
        x = (x ^ (x >> 30)) &* 0xbf58476d1ce4e5b9
        x = (x ^ (x >> 27)) &* 0x94d049bb133111eb
        x = x ^ (x >> 31)
        return Double(x >> 11) / Double(1 << 53)
    }
    mutating func range(_ lo: Double, _ hi: Double) -> Double { lo + (hi - lo) * next() }
}

enum StickerShape: CaseIterable {
    case circle, roundedSquare, shield, archTop, pennant

    func path(in r: CGRect) -> Path {
        switch self {
        case .circle:
            return Path(ellipseIn: r)
        case .roundedSquare:
            return Path(roundedRect: r, cornerRadius: r.width * 0.22)
        case .shield:
            var p = Path()
            let c = r.width * 0.12
            p.move(to: CGPoint(x: r.minX + c, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - c, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + c), control: CGPoint(x: r.maxX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.55))
            p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY), control: CGPoint(x: r.maxX, y: r.minY + r.height * 0.88))
            p.addQuadCurve(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.55), control: CGPoint(x: r.minX, y: r.minY + r.height * 0.88))
            p.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
            p.addQuadCurve(to: CGPoint(x: r.minX + c, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
            return p
        case .archTop:
            var p = Path()
            let rad = r.width / 2
            p.move(to: CGPoint(x: r.minX, y: r.maxY - r.width * 0.12))
            p.addLine(to: CGPoint(x: r.minX, y: r.minY + rad))
            p.addArc(center: CGPoint(x: r.midX, y: r.minY + rad), radius: rad, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - r.width * 0.12))
            p.addQuadCurve(to: CGPoint(x: r.maxX - r.width * 0.12, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX + r.width * 0.12, y: r.maxY))
            p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - r.width * 0.12), control: CGPoint(x: r.minX, y: r.maxY))
            return p
        case .pennant:
            var p = Path()
            let c = r.width * 0.1
            p.move(to: CGPoint(x: r.minX + c, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - c, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + c), control: CGPoint(x: r.maxX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY - r.height * 0.16))
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
            p.addQuadCurve(to: CGPoint(x: r.minX + c, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
            return p
        }
    }
}

/// Flat-shape drawing helper in a unit square (u right, v down) mapped to a rect.
struct Painter {
    var ctx: GraphicsContext
    let area: CGRect

    func pt(_ u: Double, _ v: Double) -> CGPoint {
        CGPoint(x: area.minX + u * area.width, y: area.minY + v * area.height)
    }
    func poly(_ pts: [(Double, Double)], _ color: Color) {
        var p = Path()
        for (i, q) in pts.enumerated() { i == 0 ? p.move(to: pt(q.0, q.1)) : p.addLine(to: pt(q.0, q.1)) }
        p.closeSubpath()
        ctx.fill(p, with: .color(color))
    }
    func rect(_ u1: Double, _ v1: Double, _ u2: Double, _ v2: Double, _ color: Color) {
        poly([(u1, v1), (u2, v1), (u2, v2), (u1, v2)], color)
    }
    func circle(_ u: Double, _ v: Double, _ r: Double, _ color: Color) {
        let c = pt(u, v), rr = r * min(area.width, area.height)
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)), with: .color(color))
    }
    func tri(_ u: Double, _ top: Double, _ half: Double, _ base: Double, _ color: Color) {
        poly([(u, top), (u + half, base), (u - half, base)], color)
    }
    /// Rolling band filled down to the bottom edge.
    func ridge(base: Double, amp: Double, freq: Double, phase: Double, _ color: Color) {
        var pts: [(Double, Double)] = [(-0.02, 1.02)]
        for i in 0...24 {
            let u = Double(i) / 24
            pts.append((u, base - amp * (0.5 + 0.5 * sin(freq * u * 2 * .pi + phase))))
        }
        pts.append((1.02, 1.02))
        poly(pts, color)
    }
    /// Sharp-peaked band.
    func jagged(base: Double, amp: Double, steps: Int, rng: inout SeededRandom, _ color: Color) {
        var pts: [(Double, Double)] = [(-0.02, 1.02)]
        for i in 0...steps {
            let u = Double(i) / Double(steps)
            pts.append((u, base - amp * (i % 2 == 0 ? rng.range(0.2, 1) : rng.range(0, 0.3))))
        }
        pts.append((1.02, 1.02))
        poly(pts, color)
    }
}

/// Reusable print primitives. All positions are in the same unit-square design space.
extension Painter {
    func line(_ points: [(Double, Double)], _ color: Color, width: Double = 0.005) {
        var path = Path()
        for (index, point) in points.enumerated() {
            let next = pt(point.0, point.1)
            if index == 0 { path.move(to: next) } else { path.addLine(to: next) }
        }
        ctx.stroke(path, with: .color(color), style: StrokeStyle(
            lineWidth: area.width * width, lineCap: .round, lineJoin: .round))
    }

    func ellipse(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: Color) {
        let rect = CGRect(x: area.minX + (x - w / 2) * area.width,
                          y: area.minY + (y - h / 2) * area.height,
                          width: w * area.width, height: h * area.height)
        ctx.fill(Path(ellipseIn: rect), with: .color(color))
    }

    func pine(_ u: Double, _ base: Double, _ height: Double, _ color: Color) {
        let top = base - height
        rect(u - height * 0.025, top + height * 0.65, u + height * 0.025, base, color)
        for tier in 0..<4 {
            let t = Double(tier)
            let y = top + t * height * 0.16
            tri(u, y, height * (0.12 + t * 0.055), min(base - height * 0.08, y + height * 0.4), color)
        }
    }

    func grove(_ from: Double, _ to: Double, base: Double, count: Int, height: Double,
               _ color: Color, rng: inout SeededRandom) {
        guard count > 0 else { return }
        for i in 0..<count {
            let t = count == 1 ? 0.5 : Double(i) / Double(count - 1)
            pine(from + (to - from) * t + rng.range(-0.018, 0.018),
                 base + rng.range(-0.018, 0.018), height * rng.range(0.65, 1.35), color)
        }
    }

    func bird(_ x: Double, _ y: Double, size: Double, _ color: Color) {
        line([(x - size, y - size * 0.2), (x - size * 0.5, y - size * 0.26),
              (x, y), (x + size * 0.5, y - size * 0.26), (x + size, y - size * 0.2)], color, width: 0.003)
    }

    func ripples(from: Double, to: Double, count: Int, _ color: Color, rng: inout SeededRandom) {
        for _ in 0..<count {
            let y = rng.range(from, to), x = rng.range(0.02, 0.84)
            let w = rng.range(0.035, 0.15)
            line([(x, y), (min(0.98, x + w), y)], color, width: 0.004)
        }
    }

    func mountain(_ x: Double, _ top: Double, width: Double, base: Double,
                  body: Color, shade: Color, snow: Color? = nil) {
        poly([(x - width, base), (x - width * 0.7, base - (base - top) * 0.32),
              (x - width * 0.34, top + (base - top) * 0.19), (x, top),
              (x + width * 0.35, top + (base - top) * 0.39), (x + width, base)], body)
        poly([(x, top), (x + width * 0.35, top + (base - top) * 0.39),
              (x + width, base), (x + width * 0.15, base), (x + width * 0.05, top + (base - top) * 0.28)], shade)
        if let snow {
            poly([(x - width * 0.34, top + (base - top) * 0.19), (x, top),
                  (x + width * 0.35, top + (base - top) * 0.39),
                  (x + width * 0.06, top + (base - top) * 0.29),
                  (x - width * 0.04, top + (base - top) * 0.42),
                  (x - width * 0.14, top + (base - top) * 0.27)], snow)
        }
    }

    func roof(_ x: Double, _ y: Double, half: Double, height: Double, _ color: Color) {
        poly([(x - half, y + height), (x - half * 0.78, y + height * 0.6),
              (x - half * 0.52, y), (x + half * 0.52, y),
              (x + half * 0.78, y + height * 0.6), (x + half, y + height)], color)
    }
}

/// The fixed palette makes the artwork independent of device appearance. Palette selection varies
/// within natural families, never across arbitrary group colors.
struct StickerPalette {
    let bg: Color, far: Color, primary: Color, secondary: Color, accent: Color

    init(biome: Biome, rng: inout SeededRandom) {
        let day = rng.next() > 0.3
        switch biome {
        case .desert, .canyon:
            bg = day ? Theme.artSand : Theme.artRose
            far = Theme.artRose; primary = Theme.artClay; secondary = Theme.artPlum; accent = Theme.artCream
        case .mountain, .glacier, .volcano:
            bg = day ? Theme.artSky : Theme.artBlue
            far = Theme.artFog; primary = Theme.artBlue; secondary = Theme.artNight; accent = Theme.artSun
        case .historic, .city, .monument:
            bg = day ? Theme.artSky : Theme.artSand
            far = Theme.artFog; primary = Theme.artNight; secondary = Theme.artClay; accent = Theme.artCream
        default:
            bg = day ? Theme.artSky : Theme.artFog
            far = Theme.artMoss; primary = Theme.artPine; secondary = Theme.artWater; accent = Theme.artSun
        }
    }
}

/// Complete deterministic landscape compositions for all catalog additions, not placeholder icons.
enum BiomeKit {
    static func draw(_ biome: Biome, _ p: Painter, _ c: StickerPalette, _ rng: inout SeededRandom) {
        p.rect(0, 0, 1, 1, c.bg)
        let sx = rng.range(0.18, 0.82), j = rng.range(-0.09, 0.09), ph = rng.range(0, 6.28)
        p.circle(sx, 0.22, 0.08, c.accent)
        p.bird(0.12, 0.2, size: 0.033, c.secondary)
        p.bird(0.2, 0.16, size: 0.024, c.secondary)
        switch biome {
        case .mountain, .glacier:
            p.mountain(0.15 + j, 0.42, width: 0.4, base: 0.8, body: c.far, shade: c.primary)
            p.mountain(0.67 + j, 0.14, width: 0.54, base: 0.8,
                       body: c.primary, shade: c.secondary, snow: Theme.artStone)
            p.ridge(base: 0.88, amp: 0.14, freq: 1.8, phase: ph, c.far)
            if biome == .glacier {
                p.poly([(0.62, 0.55), (0.74, 0.57), (0.69, 0.72), (0.85, 0.92), (0.46, 1), (0.51, 0.8)], Theme.artStone)
                p.line([(0.62, 0.65), (0.6, 0.75), (0.66, 0.9)], Theme.artBlue)
            } else {
                p.grove(0.03, 0.97, base: 0.94, count: 13, height: 0.2, Theme.artPine, rng: &rng)
            }
            p.ridge(base: 1, amp: 0.08, freq: 1.6, phase: ph + 2, c.secondary)
        case .forest:
            p.ridge(base: 0.58, amp: 0.2, freq: 1.2, phase: ph, c.far)
            p.grove(0, 1, base: 0.68, count: 18, height: 0.23, c.far, rng: &rng)
            p.ridge(base: 0.83, amp: 0.12, freq: 1.3, phase: ph, c.primary)
            p.grove(0, 1, base: 0.82, count: 12, height: 0.41, c.primary, rng: &rng)
            p.ridge(base: 1, amp: 0.1, freq: 1.8, phase: ph + 2, Theme.artEvergreen)
            p.grove(0.02, 0.28, base: 1, count: 5, height: 0.42, Theme.artEvergreen, rng: &rng)
            p.grove(0.76, 1, base: 1, count: 5, height: 0.42, Theme.artEvergreen, rng: &rng)
        case .desert, .canyon:
            p.jagged(base: 0.53, amp: 0.13, steps: 8, rng: &rng, c.far)
            p.jagged(base: 0.71, amp: 0.18, steps: 10, rng: &rng, c.primary)
            p.jagged(base: 0.88, amp: 0.13, steps: 9, rng: &rng, c.secondary)
            if biome == .canyon {
                p.poly([(0.47 + j, 0.68), (0.54 + j, 0.7), (0.49, 0.78), (0.69, 0.83), (0.46, 1),
                        (0.28, 1), (0.54, 0.84), (0.43, 0.78)], Theme.artWater)
            } else {
                p.poly([(0.06, 0.77), (0.18, 0.52), (0.32, 0.48), (0.42, 0.54),
                        (0.46, 0.78)], Theme.artRose)
                p.poly([(0.61, 0.78), (0.67, 0.49), (0.84, 0.42), (0.93, 0.48), (0.98, 0.78)], c.primary)
            }
            p.ridge(base: 1, amp: 0.08, freq: 2, phase: ph, Theme.artDusk)
        case .coast, .lake:
            p.mountain(0.18 + j, 0.34, width: 0.55, base: 0.58, body: c.far, shade: c.primary)
            p.mountain(0.81, 0.38, width: 0.5, base: 0.58, body: c.secondary, shade: c.primary)
            p.rect(0, 0.58, 1, 1, c.secondary)
            p.ripples(from: 0.63, to: 0.96, count: 18, Theme.artFog, rng: &rng)
            p.poly([(0, 0.43), (0.2, 0.47), (0.37 + j, 0.61), (0.25, 0.69),
                    (0.4, 0.79), (0.16, 1), (0, 1)], c.primary)
            p.grove(0, 0.19, base: 0.67, count: 5, height: 0.25, Theme.artEvergreen, rng: &rng)
        case .volcano:
            p.poly([(0, 0.76), (0.22, 0.6), (0.42 + j, 0.2), (0.56 + j, 0.2),
                    (0.74, 0.56), (1, 0.74), (1, 1), (0, 1)], c.primary)
            p.poly([(0.42 + j, 0.2), (0.56 + j, 0.2), (0.74, 0.56),
                    (0.57, 0.46), (0.51, 0.52), (0.34, 0.44)], Theme.artStone)
            p.ridge(base: 0.82, amp: 0.12, freq: 1.4, phase: ph, c.far)
            p.ridge(base: 0.99, amp: 0.09, freq: 1.8, phase: ph, c.secondary)
            p.grove(0.06, 0.46, base: 1, count: 7, height: 0.23, Theme.artEvergreen, rng: &rng)
        case .wetland, .plains:
            p.ridge(base: 0.65, amp: 0.08, freq: 1.6, phase: ph, c.far)
            p.ridge(base: 0.85, amp: 0.16, freq: 1.2, phase: ph + 2, c.primary)
            if biome == .wetland {
                p.poly([(0.06, 0.83), (0.22, 0.71), (0.64, 0.69), (1, 0.84), (0.9, 1), (0.18, 1)], c.secondary)
                p.ripples(from: 0.8, to: 0.96, count: 12, Theme.artFog, rng: &rng)
            }
            for i in 0..<24 {
                let x = Double(i) / 23
                let y = rng.range(0.91, 1)
                p.line([(x, y), (x + rng.range(-0.02, 0.02), y - rng.range(0.04, 0.15))],
                       Theme.artEvergreen, width: 0.007)
            }
        case .cave:
            p.rect(0, 0, 1, 1, Theme.artDusk)
            p.poly([(0.14, 1), (0.2, 0.43), (0.36, 0.21), (0.62, 0.17), (0.83, 0.42), (0.91, 1)], Theme.artClay)
            p.poly([(0.25, 1), (0.32, 0.46), (0.48, 0.32), (0.63, 0.34), (0.73, 0.62), (0.8, 1)], Theme.artNight)
            p.ellipse(0.52, 0.57, 0.17, 0.25, Theme.artSun)
            p.poly([(0.35, 1), (0.46, 0.71), (0.59, 0.7), (0.7, 1)], Theme.artBlue)
            for i in 0..<7 {
                let x = Double(i) / 6
                p.tri(x, 0.02, 0.07, rng.range(0.16, 0.4), Theme.artDusk)
                p.poly([(x - 0.08, 1), (x, rng.range(0.7, 0.96)), (x + 0.08, 1)], Theme.artDusk)
            }
        case .historic, .city, .monument:
            p.ridge(base: 0.72, amp: 0.14, freq: 1.5, phase: ph, c.far)
            if biome == .historic {
                p.rect(0.24, 0.43, 0.76, 0.82, c.accent)
                p.roof(0.5, 0.29, half: 0.35, height: 0.15, c.primary)
                for i in 0..<4 {
                    let x = 0.28 + Double(i) * 0.13
                    p.rect(x, 0.51, x + 0.05, 0.81, c.primary)
                }
            } else if biome == .monument {
                p.rect(0.36, 0.77, 0.64, 0.85, c.primary)
                p.poly([(0.4, 0.76), (0.45, 0.28), (0.5, 0.17), (0.55, 0.28), (0.6, 0.76)], c.accent)
                p.poly([(0.5, 0.17), (0.55, 0.28), (0.6, 0.76), (0.51, 0.76)], c.secondary)
            } else {
                for i in 0..<9 {
                    let x = Double(i) * 0.12
                    let h = rng.range(0.24, 0.57)
                    p.rect(x, 0.83 - h, x + 0.11, 0.83, i % 2 == 0 ? c.secondary : c.primary)
                    for n in 0..<3 {
                        let y = 0.79 - Double(n) * h / 3
                        p.rect(x + 0.023, y - 0.024, x + 0.048, y, c.accent)
                    }
                }
            }
            p.ridge(base: 0.96, amp: 0.09, freq: 1.6, phase: ph, Theme.artPine)
            p.ridge(base: 1, amp: 0.07, freq: 2, phase: ph + 2, Theme.artEvergreen)
        }
    }

    /// Single-color glyph used on stamps and category emblems.
    static func glyph(_ biome: Biome, _ p: Painter, _ color: Color) {
        switch biome {
        case .mountain, .glacier: p.tri(0.38, 0.25, 0.3, 0.75, color); p.tri(0.7, 0.45, 0.2, 0.75, color)
        case .forest: p.tri(0.5, 0.18, 0.2, 0.55, color); p.tri(0.5, 0.35, 0.26, 0.75, color); p.rect(0.47, 0.75, 0.53, 0.85, color)
        case .desert: p.rect(0.44, 0.25, 0.56, 0.8, color); p.rect(0.3, 0.4, 0.44, 0.48, color); p.rect(0.56, 0.5, 0.7, 0.58, color)
        case .canyon: p.poly([(0.15, 0.8), (0.25, 0.3), (0.4, 0.3), (0.5, 0.55), (0.62, 0.3), (0.85, 0.8)], color)
        case .coast, .lake, .wetland:
            p.ridge(base: 0.5, amp: 0.1, freq: 3, phase: 0, color)
        case .volcano: p.poly([(0.15, 0.8), (0.4, 0.35), (0.6, 0.35), (0.85, 0.8)], color); p.circle(0.5, 0.22, 0.08, color)
        case .plains: p.circle(0.5, 0.4, 0.15, color); p.rect(0.1, 0.7, 0.9, 0.76, color)
        case .cave: p.poly([(0.2, 0.85), (0.2, 0.5), (0.35, 0.3), (0.65, 0.3), (0.8, 0.5), (0.8, 0.85)], color)
        case .historic: p.poly([(0.15, 0.4), (0.5, 0.2), (0.85, 0.4)], color); p.rect(0.2, 0.46, 0.3, 0.8, color); p.rect(0.45, 0.46, 0.55, 0.8, color); p.rect(0.7, 0.46, 0.8, 0.8, color)
        case .city: p.rect(0.2, 0.4, 0.4, 0.8, color); p.rect(0.45, 0.2, 0.62, 0.8, color); p.rect(0.67, 0.5, 0.82, 0.8, color)
        case .monument: p.poly([(0.46, 0.15), (0.54, 0.15), (0.58, 0.8), (0.42, 0.8)], color); p.rect(0.3, 0.8, 0.7, 0.86, color)
        }
    }
}

/// Motifs assembled into individually composed national-park postcards. Each park keeps its
/// own foreground and focal landmark while sharing our original drawing grammar.
private extension Painter {
    func arch(_ x: Double, _ y: Double, width: Double, height: Double, _ color: Color, thickness: Double = 0.045) {
        var path = Path()
        path.move(to: pt(x - width / 2, y))
        path.addQuadCurve(to: pt(x + width / 2, y), control: pt(x, y - height * 2))
        ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: area.width * thickness, lineCap: .round))
    }

    func cliffs(_ points: [(Double, Double)], _ color: Color) {
        poly(points + [(1, 1), (0, 1)], color)
    }

    func log(_ x: Double, _ y: Double, length: Double, _ color: Color, end: Color) {
        poly([(x, y - 0.055), (x + length, y - 0.1), (x + length, y - 0.015), (x, y + 0.055)], color)
        ellipse(x, y, 0.105, 0.115, end)
        ellipse(x, y, 0.065, 0.078, color)
        ellipse(x, y, 0.033, 0.039, end)
    }

    func giantTree(_ x: Double, bottom: Double, height: Double, trunk: Color, foliage: Color) {
        let y = bottom - height
        poly([(x - height*0.12,bottom), (x-height*0.036,y+height*0.11), (x+height*0.025,y+height*0.07),
              (x+height*0.085,bottom)], trunk)
        line([(x-height*0.025,bottom-height*0.04),(x-height*0.009,y+height*0.25)], foliage, width: 0.012)
        for i in 0..<5 {
            let t = Double(i)
            let by = y + height*(0.07+t*0.1)
            ellipse(x, by, height*(0.21+t*0.055), height*0.2, foliage)
        }
    }

    func saguaro(_ x: Double, _ base: Double, height: Double, _ color: Color) {
        let top = base - height, w = height * 0.095
        rect(x-w, top, x+w, base, color)
        ellipse(x, top, w*2, w*2, color)
        line([(x,base-height*0.44),(x-height*0.28,base-height*0.44),
              (x-height*0.28,base-height*0.7)], color, width: w*1.6)
        line([(x,base-height*0.3),(x+height*0.27,base-height*0.3),
              (x+height*0.27,base-height*0.58)], color, width: w*1.6)
    }

    func joshua(_ x: Double, _ base: Double, height: Double, bark: Color, leaf: Color) {
        line([(x,base),(x-0.02,base-height*0.62),(x+0.025,base-height*0.83)], bark, width: 0.045)
        for (dx,dy) in [(-0.13,0.63),(0.13,0.72),(0.025,0.84)] {
            line([(x-0.02,base-height*0.52),(x+dx,base-height*dy)], bark, width: 0.022)
            let y=base-height*dy
            for i in 0..<9 {
                let angle=Double(i)*Double.pi/4.5
                line([(x+dx,y),(x+dx+cos(angle)*0.065,y+sin(angle)*0.065)],leaf,width:0.013)
            }
        }
    }

    func waterfall(_ x: Double, top: Double, bottom: Double, width: Double, _ color: Color) {
        poly([(x-width/2,top),(x+width/2,top),(x+width*0.33,bottom-width/2),
              (x+width,bottom),(x-width,bottom),(x-width*0.43,bottom-width/2)], color)
        ellipse(x,bottom,width*2.5,width*0.55,color)
    }

    func dune(_ peak: Double, top: Double, base: Double, color: Color, shade: Color) {
        var path=Path()
        path.move(to: pt(-0.02,base))
        path.addQuadCurve(to: pt(peak,top),control:pt(peak*0.6,top-0.05))
        path.addQuadCurve(to:pt(1.02,base-0.07),control:pt(peak+0.19,base-0.12))
        path.addLine(to:pt(1.02,1.02))
        path.addLine(to:pt(-0.02,1.02))
        path.closeSubpath()
        ctx.fill(path,with:.color(color))
        poly([(peak,top),(peak+0.24,base-0.11),(1,base-0.07),(1,1),(peak+0.07,1)],shade)
    }

    func hoodoo(_ x:Double, base:Double, height:Double, color:Color, cap:Color) {
        let y=base-height
        poly([(x-0.04,base),(x-0.035,y+height*0.32),(x-0.06,y+height*0.21),
              (x-0.05,y+height*0.09),(x+0.055,y+height*0.09),(x+0.06,y+height*0.23),
              (x+0.035,y+height*0.32),(x+0.045,base)],color)
        ellipse(x,y+height*0.07,0.135,height*0.12,cap)
        line([(x-0.034,y+height*0.52),(x+0.034,y+height*0.48)],cap,width:0.01)
    }

    func caveCeiling(_ color:Color, rng:inout SeededRandom) {
        var points:[(Double,Double)]=[(0,0)]
        for i in 0...12 {
            let x=Double(i)/12
            points.append((x,rng.range(0.08,0.20)))
            points.append((x+0.03,rng.range(0.23,0.42)))
        }
        points.append((1,0))
        poly(points,color)
    }

    func bear(_ x:Double,_ y:Double, scale:Double, _ color:Color) {
        ellipse(x,y,scale,scale*0.54,color)
        ellipse(x+scale*0.43,y-scale*0.14,scale*0.35,scale*0.32,color)
        ellipse(x+scale*0.37,y-scale*0.28,scale*0.12,scale*0.12,color)
        ellipse(x+scale*0.53,y-scale*0.27,scale*0.09,scale*0.09,color)
        for dx in [-0.3,-0.1,0.13,0.3] { rect(x+dx*scale,y,x+(dx+0.13)*scale,y+scale*0.36,color) }
    }

    func bison(_ x:Double,_ y:Double, scale:Double,_ color:Color) {
        ellipse(x,y,scale,scale*0.52,color)
        ellipse(x-scale*0.27,y-scale*0.13,scale*0.57,scale*0.62,color)
        ellipse(x-scale*0.47,y+scale*0.03,scale*0.36,scale*0.4,color)
        line([(x-scale*0.49,y-scale*0.08),(x-scale*0.62,y-scale*0.17)],color,width:0.008)
        for dx in [-0.3,-0.17,0.25,0.38] { rect(x+dx*scale,y,x+(dx+0.1)*scale,y+scale*0.37,color) }
    }

    func moose(_ x:Double,_ y:Double, scale:Double,_ color:Color) {
        ellipse(x,y,scale,scale*0.5,color)
        line([(x+scale*0.32,y),(x+scale*0.48,y-scale*0.35)],color,width:0.05)
        ellipse(x+scale*0.55,y-scale*0.36,scale*0.32,scale*0.23,color)
        for (dx,dy) in [(0.42,-0.6),(0.6,-0.63),(0.74,-0.55)] {
            line([(x+scale*0.53,y-scale*0.39),(x+scale*dx,y+scale*dy)],color,width:0.011)
        }
        for dx in [-0.36,-0.19,0.2,0.36] {rect(x+dx*scale,y+scale*0.08,x+(dx+0.065)*scale,y+scale*0.55,color)}
    }

    func palm(_ x:Double,_ base:Double,height:Double,bark:Color,leaf:Color) {
        let y=base-height
        line([(x,base),(x-0.025,base-height*0.52),(x+0.01,y)],bark,width:0.025)
        for i in 0..<7 {
            let angle=Double(i)*Double.pi/6
            let dx=cos(angle)*height*0.36, dy=sin(angle)*height*0.23
            poly([(x+0.01,y),(x+dx*0.6,y-dy-height*0.06),
                  (x+dx,y-dy+height*0.08),(x+dx*0.47,y-dy+height*0.04)],leaf)
        }
    }

    func canoe(_ x:Double,_ y:Double, width:Double,_ color:Color) {
        poly([(x-width/2,y),(x+width/2,y),(x+width*0.31,y+width*0.08),(x-width*0.31,y+width*0.08)],color)
        ellipse(x,y-width*0.18,width*0.09,width*0.09,color)
        line([(x,y-width*0.12),(x+width*0.19,y+width*0.12)],color,width:0.009)
    }
}

/// Hand-composed, original scenes registered to stable catalog identifiers. All catalog entries
/// route through this renderer; future additions get a complete deterministic landscape immediately.
enum PlaceIllustration {
    static func draw(_ place: Place, _ p: Painter) {
        var rng = SeededRandom(place.id)
        let sky = Theme.artSky, fog = Theme.artFog, pine = Theme.artPine
        let deep = Theme.artEvergreen, water = Theme.artWater, blue = Theme.artBlue
        let sun = Theme.artSun, stone = Theme.artStone, cream = Theme.artCream
        let clay = Theme.artClay, rose = Theme.artRose, plum = Theme.artPlum
        let night = Theme.artNight, moss = Theme.artMoss, sand = Theme.artSand
        p.rect(0, 0, 1, 1, sky)
        // Stable IDs also cover official parks when a catalog correction changes country metadata.
        switch place.id {
        case "wd:Q180402": // Yosemite: Half Dome, El Capitan and the Merced.
            p.circle(0.79, 0.22, 0.09, sun)
            p.mountain(0.48, 0.32, width: 0.43, base: 0.68, body: fog, shade: blue)
            p.poly([(0, 0.13), (0.18, 0.25), (0.33, 0.3), (0.38, 0.54), (0.27, 0.75), (0, 0.81)], stone)
            p.poly([(0, 0.13), (0.18, 0.25), (0.17, 0.51), (0.26, 0.66), (0, 0.77)], fog)
            p.poly([(0.55, 0.73), (0.57, 0.33), (0.62, 0.22), (0.72, 0.18), (0.81, 0.24),
                    (0.88, 0.32), (0.95, 0.69)], stone)
            p.poly([(0.62, 0.22), (0.63, 0.62), (0.55, 0.73), (0.74, 0.73), (0.71, 0.3), (0.72, 0.18)], fog)
            p.ridge(base: 0.81, amp: 0.12, freq: 1.4, phase: 1, pine)
            p.grove(0, 1, base: 0.83, count: 18, height: 0.17, pine, rng: &rng)
            p.poly([(0.48, 0.72), (0.55, 0.72), (0.47, 0.83), (0.65, 0.9), (0.6, 1),
                    (0.26, 1), (0.52, 0.91), (0.38, 0.84)], water)
            p.grove(0.05, 0.25, base: 1, count: 5, height: 0.42, deep, rng: &rng)
            p.grove(0.78, 1, base: 1, count: 6, height: 0.36, deep, rng: &rng)
        case "wd:Q223969": // Arches: sandstone arch framing a layered desert.
            p.rect(0, 0, 1, 1, sand)
            p.circle(0.78, 0.22, 0.1, cream)
            p.jagged(base: 0.64, amp: 0.12, steps: 8, rng: &rng, rose)
            p.jagged(base: 0.78, amp: 0.13, steps: 12, rng: &rng, clay)
            // A single closed silhouette with a genuine cutout, from our own path geometry.
            var arch = Path()
            arch.move(to: p.pt(0.16, 0.87))
            arch.addQuadCurve(to: p.pt(0.32, 0.35), control: p.pt(0.22, 0.52))
            arch.addQuadCurve(to: p.pt(0.77, 0.41), control: p.pt(0.54, 0.04))
            arch.addQuadCurve(to: p.pt(0.83, 0.85), control: p.pt(0.84, 0.6))
            arch.addLine(to: p.pt(0.64, 0.85))
            arch.addQuadCurve(to: p.pt(0.63, 0.48), control: p.pt(0.72, 0.61))
            arch.addQuadCurve(to: p.pt(0.42, 0.49), control: p.pt(0.54, 0.31))
            arch.addQuadCurve(to: p.pt(0.35, 0.87), control: p.pt(0.37, 0.62))
            arch.closeSubpath()
            p.ctx.fill(arch, with: .color(clay))
            p.line([(0.2, 0.77), (0.27, 0.67), (0.31, 0.42), (0.42, 0.3), (0.55, 0.24), (0.69, 0.32)], rose, width: 0.018)
            p.ridge(base: 1, amp: 0.13, freq: 1.4, phase: 1, plum)
        case "wd:Q220289": // Grand Canyon: stepped strata and the Colorado River.
            p.rect(0, 0, 1, 1, sand)
            p.circle(0.76, 0.24, 0.1, cream)
            p.poly([(0, 0.43), (0.21, 0.4), (0.32, 0.48), (0.48, 0.38),
                    (0.61, 0.47), (0.79, 0.37), (1, 0.43), (1, 1), (0, 1)], rose)
            p.poly([(0, 0.55), (0.22, 0.54), (0.25, 0.64), (0.41, 0.62),
                    (0.45, 0.77), (0.59, 0.79), (0.67, 0.63), (0.86, 0.57), (1, 0.59), (1, 1), (0, 1)], clay)
            p.poly([(0, 0.69), (0.17, 0.67), (0.23, 0.81), (0.39, 0.82), (0.42, 0.94),
                    (0.62, 0.94), (0.69, 0.82), (0.85, 0.74), (1, 0.73), (1, 1), (0, 1)], plum)
            p.poly([(0.52, 0.79), (0.59, 0.78), (0.53, 0.86), (0.72, 0.91),
                    (0.49, 1), (0.27, 1), (0.58, 0.91), (0.43, 0.85)], water)
            p.line([(0.04, 0.58), (0.19, 0.58), (0.23, 0.65), (0.31, 0.65)], sand, width: 0.01)
            p.line([(0.72, 0.67), (0.83, 0.62), (0.97, 0.64)], sand, width: 0.01)
        case "wd:Q351": // Yellowstone: a geyser plume over colorful mineral terraces.
            p.circle(0.79, 0.17, 0.08, sun)
            p.mountain(0.18, 0.4, width: 0.48, base: 0.65, body: fog, shade: blue)
            p.mountain(0.77, 0.34, width: 0.5, base: 0.65, body: blue, shade: pine)
            p.grove(0, 1, base: 0.65, count: 16, height: 0.2, pine, rng: &rng)
            p.rect(0, 0.68, 1, 1, rose)
            p.ellipse(0.51, 0.81, 0.76, 0.37, sand)
            p.ellipse(0.51, 0.81, 0.58, 0.27, water)
            p.ellipse(0.51, 0.81, 0.42, 0.18, blue)
            p.ellipse(0.51, 0.74, 0.18, 0.055, stone)
            p.poly([(0.45, 0.74), (0.48, 0.47), (0.45, 0.35), (0.51, 0.18),
                    (0.56, 0.33), (0.55, 0.47), (0.6, 0.74)], cream)
            p.ellipse(0.51, 0.22, 0.15, 0.12, cream)
            p.ellipse(0.55, 0.28, 0.17, 0.13, cream)
            p.line([(0.51, 0.71), (0.51, 0.4)], fog, width: 0.016)
        case "wd:Q337396": // Acadia: granite shore, spruce forest and a coastal sunrise.
            p.circle(0.77, 0.22, 0.1, sun)
            p.mountain(0.76, 0.38, width: 0.52, base: 0.57, body: fog, shade: blue)
            p.mountain(0.4, 0.43, width: 0.5, base: 0.57, body: blue, shade: pine)
            p.rect(0, 0.57, 1, 1, water)
            p.ripples(from: 0.63, to: 0.97, count: 20, fog, rng: &rng)
            p.poly([(0, 0.51), (0.26, 0.52), (0.42, 0.68), (0.29, 0.76),
                    (0.46, 0.88), (0.27, 1), (0, 1)], stone)
            p.poly([(0, 0.65), (0.2, 0.65), (0.34, 0.74), (0.12, 0.81), (0.26, 0.94), (0, 1)], blue)
            p.grove(0, 0.29, base: 0.65, count: 10, height: 0.34, pine, rng: &rng)
            p.grove(0, 0.09, base: 0.84, count: 3, height: 0.52, deep, rng: &rng)
            p.bird(0.6, 0.27, size: 0.045, blue)
        case "wd:Q1137401": // Shenandoah: successive blue ridges and a winding trail.
            p.circle(0.67, 0.24, 0.085, sun)
            p.ridge(base: 0.57, amp: 0.16, freq: 1.1, phase: 1, fog)
            p.ridge(base: 0.65, amp: 0.17, freq: 1.2, phase: 3, blue)
            p.ridge(base: 0.76, amp: 0.21, freq: 1.3, phase: 5, water)
            p.ridge(base: 0.89, amp: 0.23, freq: 1.2, phase: 2, moss)
            p.ridge(base: 1, amp: 0.21, freq: 1.7, phase: 5, pine)
            p.poly([(0.52, 0.78), (0.56, 0.79), (0.49, 0.86), (0.65, 0.91),
                    (0.51, 1), (0.33, 1), (0.56, 0.91), (0.44, 0.86)], stone)
            p.grove(0, 0.21, base: 1, count: 6, height: 0.38, deep, rng: &rng)
            p.grove(0.83, 1, base: 1, count: 5, height: 0.38, deep, rng: &rng)
        case "wd:Q205325": // Zion: towering sandstone cliffs and a green river valley.
            p.rect(0, 0, 1, 1, sand)
            p.circle(0.59, 0.2, 0.08, cream)
            p.poly([(0, 0.12), (0.3, 0.22), (0.33, 0.38), (0.42, 0.44),
                    (0.31, 0.88), (0, 1)], clay)
            p.poly([(0, 0.12), (0.19, 0.18), (0.17, 0.41), (0.24, 0.49),
                    (0.13, 0.86), (0, 0.91)], rose)
            p.poly([(1, 0.15), (0.75, 0.25), (0.71, 0.44), (0.62, 0.51),
                    (0.72, 0.88), (1, 1)], plum)
            p.poly([(1, 0.15), (0.85, 0.2), (0.81, 0.48), (0.86, 0.68), (1, 0.81)], clay)
            p.ridge(base: 0.91, amp: 0.12, freq: 1.3, phase: 1, moss)
            p.poly([(0.48, 0.72), (0.55, 0.74), (0.5, 0.84), (0.68, 0.92),
                    (0.51, 1), (0.3, 1), (0.55, 0.92), (0.42, 0.84)], water)
            p.grove(0.03, 0.24, base: 1, count: 7, height: 0.24, pine, rng: &rng)
            p.grove(0.77, 1, base: 1, count: 7, height: 0.25, pine, rng: &rng)
        case "wd:Q217136", "wd:Q49482738": // Denali: high snowy summit beyond Alaska tundra.
            p.circle(0.24, 0.19, 0.075, sun)
            p.mountain(0.24, 0.38, width: 0.44, base: 0.75, body: fog, shade: blue, snow: stone)
            p.mountain(0.59, 0.09, width: 0.57, base: 0.76, body: stone, shade: blue, snow: cream)
            p.mountain(0.89, 0.34, width: 0.35, base: 0.79, body: fog, shade: blue, snow: stone)
            p.ridge(base: 0.84, amp: 0.1, freq: 1.3, phase: 2, moss)
            p.ridge(base: 0.97, amp: 0.16, freq: 1.5, phase: 3, pine)
            p.poly([(0.43, 0.74), (0.6, 0.77), (0.53, 0.86), (0.72, 1),
                    (0.36, 1), (0.47, 0.86)], water)
            p.ridge(base: 1.04, amp: 0.08, freq: 1.5, phase: 5, deep)
        case "wd:Q45234": // Gateway Arch: riverfront, steel arch, skyline.
            p.circle(0.8, 0.19, 0.075, sun)
            for i in 0..<11 {
                let x = Double(i) * 0.1
                p.rect(x, rng.range(0.52, 0.71), x + 0.082, 0.8, blue)
            }
            p.rect(0, 0.79, 1, 1, water)
            p.ripples(from: 0.82, to: 0.98, count: 15, fog, rng: &rng)
            p.arch(0.51, 0.79, width: 0.61, height: 0.64, stone, thickness: 0.035)
            p.line([(0.23, 0.79), (0.79, 0.79)], pine, width: 0.04)
        case "wd:Q129902": // Capitol Reef: tilted strata and white sandstone domes.
            p.rect(0, 0, 1, 1, sand)
            p.circle(0.74, 0.18, 0.085, cream)
            p.cliffs([(0, 0.48), (0.17, 0.33), (0.31, 0.36), (0.42, 0.48), (0.63, 0.54), (1, 0.36)], rose)
            p.ellipse(0.74, 0.55, 0.37, 0.5, cream)
            p.ellipse(0.56, 0.62, 0.25, 0.35, stone)
            p.cliffs([(0, 0.61), (0.2, 0.53), (0.42, 0.68), (0.77, 0.62), (1, 0.74)], clay)
            p.line([(0,0.65),(0.24,0.58),(0.5,0.73),(0.85,0.68)], sand, width:0.012)
            p.cliffs([(0,0.86),(0.27,0.8),(0.53,0.91),(1,0.85)], plum)
        case "wd:Q152660": // Sequoia: enormous cinnamon trunks, fern-covered forest floor.
            p.rect(0,0,1,1,fog)
            p.circle(0.63,0.22,0.075,sun)
            p.grove(0,1,base:0.82,count:15,height:0.65,moss,rng:&rng)
            p.ridge(base:1,amp:0.12,freq:1.4,phase:3,pine)
            p.giantTree(0.27,bottom:1,height:1.12,trunk:clay,foliage:deep)
            p.giantTree(0.83,bottom:0.96,height:0.94,trunk:rose,foliage:pine)
            p.giantTree(0.55,bottom:0.91,height:0.58,trunk:plum,foliage:pine)
            p.poly([(0.44,1),(0.54,0.82),(0.62,0.83),(0.66,1)],stone)
        case "wd:Q152820": // Cuyahoga Valley: Brandywine Falls through a wooded ravine.
            p.rect(0,0,1,1,fog)
            p.ridge(base:0.65,amp:0.25,freq:1.1,phase:3,moss)
            p.cliffs([(0,0.27),(0.3,0.33),(0.41,0.43),(0.61,0.43),(0.76,0.34),(1,0.3)],blue)
            p.waterfall(0.51,top:0.43,bottom:0.86,width:0.15,cream)
            p.ellipse(0.5,0.89,0.75,0.2,water)
            p.grove(0,0.34,base:0.81,count:8,height:0.4,pine,rng:&rng)
            p.grove(0.7,1,base:0.88,count:8,height:0.47,deep,rng:&rng)
            p.ripples(from:0.87,to:0.98,count:10,fog,rng:&rng)
        case "wd:Q163515": // Isle Royale: moose on Lake Superior's forested island.
            p.circle(0.72,0.2,0.09,sun)
            p.ridge(base:0.58,amp:0.11,freq:1.5,phase:2,blue)
            p.rect(0,0.58,1,1,water)
            p.ripples(from:0.64,to:0.97,count:16,fog,rng:&rng)
            p.poly([(0,0.6),(0.33,0.64),(0.45,0.82),(0.26,1),(0,1)],pine)
            p.grove(0.02,0.25,base:0.72,count:7,height:0.35,deep,rng:&rng)
            p.moose(0.32,0.79,scale:0.17,deep)
            p.poly([(0.77,0.75),(1,0.7),(1,1),(0.9,1)],blue)
        case "wd:Q175688": // Congaree: still floodplain water and cypress knees.
            p.rect(0,0,1,1,fog)
            p.ridge(base:0.62,amp:0.1,freq:2,phase:3,moss)
            p.rect(0,0.58,1,1,water)
            for i in 0..<8 {
                let x=Double(i)/7, h=rng.range(0.48,0.8)
                p.giantTree(x,bottom:0.76,height:h,trunk:pine,foliage:moss)
                p.line([(x,0.77),(x-0.01,0.91)],blue,width:0.015)
            }
            p.ripples(from:0.78,to:0.99,count:18,fog,rng:&rng)
            p.giantTree(0.15,bottom:1,height:1.04,trunk:deep,foliage:pine)
            p.giantTree(0.84,bottom:1,height:0.91,trunk:deep,foliage:pine)
            for x in [0.25,0.36,0.69,0.73] {p.tri(x,0.83,0.022,0.96,deep)}
        case "wd:Q191824": // Redwood: coastal mist through towering, straight redwoods.
            p.rect(0,0,1,1,fog)
            p.grove(0,1,base:0.86,count:17,height:0.8,moss,rng:&rng)
            p.ellipse(0.52,0.7,0.55,0.35,stone)
            p.ridge(base:1,amp:0.16,freq:1.3,phase:1,pine)
            for (x,h) in [(0.06,1.19),(0.3,1.06),(0.72,1.14),(0.94,1.22)] {
                p.giantTree(x,bottom:1,height:h,trunk:clay,foliage:deep)
            }
            p.poly([(0.38,1),(0.53,0.77),(0.62,0.78),(0.68,1)],fog)
        case "wd:Q205952": // Hawaiʻi Volcanoes: glowing lava descending a dark volcanic slope.
            p.rect(0,0,1,1,night)
            p.circle(0.82,0.18,0.075,cream)
            p.poly([(0,0.73),(0.3,0.44),(0.46,0.31),(0.58,0.31),(0.77,0.52),(1,0.68),(1,1),(0,1)],plum)
            p.poly([(0.47,0.31),(0.58,0.31),(0.59,0.46),(0.46,0.57),(0.64,0.68),(0.54,1),
                    (0.37,1),(0.53,0.7),(0.38,0.59),(0.5,0.44)],rose)
            p.line([(0.52,0.33),(0.53,0.46),(0.42,0.58),(0.59,0.69),(0.46,1)],sun,width:0.019)
            p.ellipse(0.53,0.25,0.21,0.13,clay)
            p.ellipse(0.62,0.18,0.28,0.12,plum)
            p.cliffs([(0,0.91),(0.19,0.83),(0.39,0.96),(0.75,0.87),(1,0.81)],night)
        case "wd:Q219562": // Bryce Canyon: orange hoodoo amphitheater.
            p.rect(0,0,1,1,sand)
            p.circle(0.76,0.2,0.08,cream)
            p.jagged(base:0.58,amp:0.13,steps:11,rng:&rng,rose)
            for i in 0..<9 {
                p.hoodoo(Double(i)/8,base:0.78,height:rng.range(0.21,0.42),color:clay,cap:sand)
            }
            p.cliffs([(0,0.76),(0.3,0.81),(0.62,0.75),(1,0.78)],plum)
            for (x,h) in [(0.13,0.61),(0.38,0.44),(0.63,0.59),(0.9,0.46)] {
                p.hoodoo(x,base:1,height:h,color:rose,cap:cream)
            }
        case "wd:Q222695": // Grand Teton: abrupt sawtooth skyline reflected in Snake River.
            p.circle(0.81,0.18,0.075,sun)
            p.mountain(0.15,0.41,width:0.32,base:0.64,body:fog,shade:blue,snow:stone)
            p.mountain(0.46,0.12,width:0.35,base:0.65,body:blue,shade:night,snow:cream)
            p.mountain(0.69,0.26,width:0.28,base:0.64,body:blue,shade:night,snow:stone)
            p.rect(0,0.65,1,1,water)
            p.grove(0,1,base:0.72,count:18,height:0.14,pine,rng:&rng)
            p.ripples(from:0.74,to:0.98,count:18,fog,rng:&rng)
            p.poly([(0,0.85),(0.24,0.8),(0.39,0.9),(0.25,1),(0,1)],pine)
            p.grove(0.02,0.17,base:1,count:4,height:0.3,deep,rng:&rng)
        case "wd:Q237128": // Mesa Verde: cliff dwellings tucked into a sandstone alcove.
            p.rect(0,0,1,1,sand)
            p.cliffs([(0,0.18),(0.38,0.16),(0.67,0.21),(1,0.13)],clay)
            p.ellipse(0.5,0.52,0.91,0.75,plum)
            p.cliffs([(0,0.8),(0.27,0.72),(0.66,0.73),(1,0.82)],rose)
            for i in 0..<8 {
                let x=0.13+Double(i)*0.1, h=rng.range(0.13,0.27)
                p.rect(x,0.76-h,x+0.093,0.76,sand)
                p.rect(x+0.03,0.69,x+0.052,0.75,plum)
            }
            p.rect(0.58,0.46,0.72,0.76,cream)
            p.rect(0.625,0.52,0.66,0.58,plum)
            p.line([(0.16,0.84),(0.36,0.8),(0.72,0.81)],sand,width:0.01)
        case "wd:Q239304": // Crater Lake: deep caldera water and Wizard Island.
            p.circle(0.18,0.19,0.07,sun)
            p.mountain(0.18,0.24,width:0.52,base:0.67,body:fog,shade:blue,snow:stone)
            p.mountain(0.8,0.34,width:0.42,base:0.67,body:blue,shade:night,snow:stone)
            p.ellipse(0.5,0.72,1.06,0.52,night)
            p.ellipse(0.5,0.73,0.92,0.42,water)
            p.tri(0.61,0.49,0.14,0.77,pine)
            p.ellipse(0.61,0.77,0.29,0.05,pine)
            p.ripples(from:0.78,to:0.91,count:13,fog,rng:&rng)
            p.cliffs([(0,0.82),(0.3,0.94),(0.66,0.96),(1,0.81)],blue)
        case "wd:Q242111": // Death Valley: scorching sun and vast salt flats.
            p.rect(0,0,1,1,sand)
            p.circle(0.74,0.24,0.16,cream)
            p.mountain(0.19,0.38,width:0.55,base:0.68,body:rose,shade:clay)
            p.mountain(0.79,0.43,width:0.42,base:0.68,body:clay,shade:plum)
            p.rect(0,0.68,1,1,cream)
            for i in 0..<4 {
                let y=0.77+Double(i)*0.08
                p.line([(0,y),(0.28,y+0.02),(0.55,y-0.008),(0.78,y+0.024),(1,y)],sand,width:0.008)
            }
            for x in [0.05,0.25,0.47,0.75,0.93] {
                p.line([(0.52+(x-0.52)*0.17,0.69),(x,1)],sand,width:0.007)
            }
        case "wd:Q242681": // Mammoth Cave: broad limestone passages and underground river.
            p.rect(0,0,1,1,night)
            p.ellipse(0.55,0.59,0.82,0.76,plum)
            p.ellipse(0.57,0.6,0.56,0.59,clay)
            p.ellipse(0.59,0.61,0.34,0.43,night)
            p.poly([(0.52,0.71),(0.67,0.71),(0.83,1),(0.18,1)],water)
            p.caveCeiling(night,rng:&rng)
            p.line([(0.03,0.43),(0.17,0.49),(0.13,0.7),(0.26,0.82)],rose,width:0.013)
            p.line([(0.92,0.37),(0.83,0.48),(0.89,0.71),(0.77,0.82)],rose,width:0.013)
        case "wd:Q261577": // Glacier Bay: tidewater glacier with icy floating fragments.
            p.rect(0,0,1,1,fog)
            p.mountain(0.18,0.24,width:0.51,base:0.65,body:blue,shade:night,snow:stone)
            p.mountain(0.8,0.21,width:0.5,base:0.65,body:blue,shade:night,snow:cream)
            p.poly([(0.32,0.39),(0.66,0.39),(0.74,0.75),(0.23,0.75)],stone)
            for i in 0..<10 {
                let x=0.26+Double(i)*0.05
                p.line([(x,0.72),(x+0.022,0.6),(x+0.015,rng.range(0.43,0.54))],blue,width:0.007)
            }
            p.rect(0,0.75,1,1,water)
            p.ripples(from:0.79,to:0.99,count:12,fog,rng:&rng)
            for (x,y,w) in [(0.14,0.87,0.13),(0.56,0.92,0.2),(0.83,0.84,0.1)] {
                p.poly([(x-w/2,y),(x-w*0.3,y-0.038),(x+w*0.15,y-0.06),(x+w/2,y)],cream)
            }
        case "wd:Q273195": // Carlsbad Caverns: enormous decorated chambers and stalagmites.
            p.rect(0,0,1,1,night)
            p.ellipse(0.5,0.64,0.86,0.83,plum)
            p.ellipse(0.54,0.65,0.53,0.57,clay)
            p.caveCeiling(night,rng:&rng)
            for (x,h,w) in [(0.16,0.41,0.1),(0.31,0.63,0.09),(0.55,0.29,0.08),(0.74,0.52,0.12),(0.92,0.35,0.09)] {
                p.poly([(x-w,1),(x-w*0.46,1-h*0.69),(x,1-h),(x+w*0.4,1-h*0.65),(x+w,1)],sand)
                p.line([(x,1-h),(x+w*0.3,1-h*0.4),(x+w*0.4,1)],rose,width:0.009)
            }
            p.ellipse(0.5,0.92,0.3,0.055,cream)
        case "wd:Q274131": // Everglades: sawgrass, shallow water and a resting alligator.
            p.circle(0.76,0.22,0.085,sun)
            p.ridge(base:0.57,amp:0.04,freq:1.6,phase:1,moss)
            p.rect(0,0.57,1,1,water)
            p.ripples(from:0.61,to:0.94,count:17,fog,rng:&rng)
            p.ellipse(0.56,0.77,0.27,0.1,deep)
            p.poly([(0.42,0.75),(0.15,0.67),(0.23,0.78),(0.44,0.8)],deep)
            p.ellipse(0.73,0.75,0.2,0.067,deep)
            p.ellipse(0.68,0.716,0.035,0.03,sun)
            for i in 0..<28 {
                let x=Double(i)/27
                p.line([(x,1),(x+rng.range(-0.018,0.018),rng.range(0.84,0.98))],pine,width:0.007)
            }
            p.bird(0.3,0.31,size:0.06,cream)
        case "wd:Q305880": // Black Canyon: nearly vertical dark walls and narrow river.
            p.circle(0.58,0.19,0.075,sun)
            p.cliffs([(0,0.16),(0.37,0.29),(0.43,0.7),(0.54,0.78),(0.65,0.28),(1,0.15)],night)
            p.poly([(0,0.16),(0.22,0.27),(0.27,0.59),(0.42,0.8),(0.17,1),(0,1)],blue)
            p.poly([(1,0.15),(0.79,0.33),(0.76,0.62),(0.56,0.83),(0.84,1),(1,1)],blue)
            p.poly([(0.46,0.73),(0.51,0.75),(0.48,0.83),(0.58,0.9),(0.42,1),(0.29,1),(0.48,0.9),(0.43,0.83)],water)
            p.line([(0.13,0.28),(0.19,0.55),(0.28,0.66)],fog,width:0.01)
            p.line([(0.83,0.29),(0.81,0.53),(0.7,0.66)],fog,width:0.01)
        case "wd:Q305949": // Petrified Forest: fossil logs across painted badlands.
            p.rect(0,0,1,1,sand)
            p.circle(0.75,0.2,0.09,cream)
            p.jagged(base:0.55,amp:0.12,steps:11,rng:&rng,rose)
            p.ridge(base:0.68,amp:0.11,freq:2,phase:2,plum)
            p.ridge(base:0.83,amp:0.15,freq:1.8,phase:3,clay)
            p.ridge(base:1,amp:0.11,freq:1.2,phase:1,sand)
            p.log(0.28,0.87,length:0.32,clay,end:cream)
            p.log(0.7,0.73,length:0.2,plum,end:rose)
        case "wd:Q306193": // Channel Islands: offshore sea arches and kelp-rich Pacific.
            p.circle(0.75,0.22,0.1,sun)
            p.mountain(0.27,0.46,width:0.55,base:0.6,body:blue,shade:fog)
            p.rect(0,0.6,1,1,water)
            p.ripples(from:0.66,to:0.98,count:18,fog,rng:&rng)
            p.poly([(0.63,0.72),(0.59,0.46),(0.76,0.38),(0.89,0.43),(1,0.7),(1,0.88),(0.87,0.82)],stone)
            p.arch(0.76,0.75,width:0.3,height:0.24,blue,thickness:0.08)
            p.poly([(0,0.86),(0.23,0.82),(0.31,0.91),(0.12,1),(0,1)],pine)
            p.bird(0.29,0.23,size:0.052,night)
        case "wd:Q306216": // Badlands: pale pinnacles rising above mixed-grass prairie.
            p.rect(0,0,1,1,fog)
            p.circle(0.76,0.19,0.085,sun)
            p.jagged(base:0.64,amp:0.26,steps:13,rng:&rng,stone)
            p.jagged(base:0.76,amp:0.18,steps:14,rng:&rng,rose)
            p.jagged(base:0.84,amp:0.11,steps:12,rng:&rng,cream)
            p.ridge(base:1,amp:0.12,freq:1.4,phase:4,moss)
            p.bison(0.67,0.88,scale:0.2,pine)
        case "wd:Q370501": // Guadalupe Mountains: El Capitan escarpment and desert agave.
            p.rect(0,0,1,1,sand)
            p.circle(0.2,0.23,0.075,cream)
            p.poly([(0.12,0.72),(0.25,0.54),(0.33,0.31),(0.66,0.26),(0.78,0.34),(0.91,0.73)],clay)
            p.poly([(0.33,0.31),(0.66,0.26),(0.61,0.46),(0.48,0.5),(0.43,0.73),(0.23,0.73)],rose)
            p.ridge(base:0.9,amp:0.14,freq:1.2,phase:3,plum)
            p.ridge(base:1,amp:0.07,freq:1.6,phase:2,sand)
            for i in 0..<9 {p.line([(0.22,0.99),(0.22+cos(Double(i)*0.4)*0.13,0.72+sin(Double(i)*0.4)*0.05)],pine,width:0.013)}
        case "wd:Q372093": // Olympic: glacier peaks and draped temperate rainforest.
            p.rect(0,0,1,1,fog)
            p.mountain(0.59,0.18,width:0.62,base:0.69,body:blue,shade:night,snow:cream)
            p.ridge(base:0.82,amp:0.15,freq:1.5,phase:3,moss)
            p.grove(0,1,base:0.86,count:16,height:0.3,pine,rng:&rng)
            p.giantTree(0.1,bottom:1,height:0.97,trunk:deep,foliage:pine)
            p.giantTree(0.91,bottom:1,height:1.07,trunk:deep,foliage:pine)
            p.poly([(0.37,1),(0.55,0.8),(0.65,0.83),(0.58,1)],water)
            for x in [0.07,0.12,0.18,0.82,0.87,0.92] {p.line([(x,0.4),(x+0.01,0.6)],moss,width:0.01)}
        case "wd:Q373567": // Glacier: sharp peaks above Lake McDonald.
            p.circle(0.2,0.19,0.065,sun)
            p.mountain(0.37,0.11,width:0.47,base:0.63,body:blue,shade:night,snow:cream)
            p.mountain(0.8,0.25,width:0.37,base:0.63,body:fog,shade:blue,snow:stone)
            p.rect(0,0.64,1,1,water)
            p.poly([(0.08,0.64),(0.34,0.95),(0.61,0.64)],blue)
            p.ripples(from:0.69,to:0.98,count:18,fog,rng:&rng)
            for i in 0..<11 {p.ellipse(Double(i)/10,0.97,rng.range(0.065,0.14),rng.range(0.08,0.16),[stone,rose,blue,moss][i%4])}
        case "wd:Q464004": // Great Smoky Mountains: mist in rolling folds and a black bear.
            p.rect(0,0,1,1,fog)
            p.circle(0.79,0.22,0.075,cream)
            p.ridge(base:0.55,amp:0.19,freq:1.1,phase:1,blue)
            p.ridge(base:0.65,amp:0.15,freq:1.3,phase:3,fog)
            p.ridge(base:0.75,amp:0.21,freq:1.1,phase:4,water)
            p.ridge(base:0.91,amp:0.19,freq:1.2,phase:1,pine)
            p.ridge(base:1,amp:0.12,freq:1.6,phase:2,moss)
            p.bear(0.66,0.84,scale:0.19,deep)
            p.grove(0,0.21,base:1,count:5,height:0.43,deep,rng:&rng)
        case "wd:Q541856": // Canyonlands: deeply cut mesas and the confluence canyon.
            p.rect(0,0,1,1,sand)
            p.circle(0.83,0.2,0.085,cream)
            p.cliffs([(0,0.44),(0.28,0.38),(0.37,0.49),(0.66,0.43),(0.75,0.52),(1,0.46)],rose)
            p.cliffs([(0,0.58),(0.24,0.53),(0.31,0.64),(0.56,0.6),(0.65,0.69),(1,0.59)],clay)
            p.cliffs([(0,0.75),(0.26,0.68),(0.42,0.83),(0.68,0.74),(1,0.73)],plum)
            p.poly([(0.17,0.56),(0.23,0.57),(0.39,0.76),(0.63,0.65),(0.71,0.67),
                    (0.49,0.83),(0.63,1),(0.44,1),(0.38,0.86)],water)
        case "wd:Q605657": // Gates of the Arctic: remote Brooks Range and winding tundra river.
            p.rect(0,0,1,1,fog)
            p.circle(0.76,0.18,0.08,sun)
            p.mountain(0.19,0.17,width:0.48,base:0.72,body:blue,shade:night,snow:stone)
            p.mountain(0.82,0.19,width:0.48,base:0.72,body:blue,shade:night,snow:stone)
            p.ridge(base:0.91,amp:0.15,freq:1.5,phase:2,moss)
            p.poly([(0.44,0.56),(0.51,0.57),(0.55,0.69),(0.41,0.79),(0.65,0.88),(0.57,1),
                    (0.33,1),(0.54,0.89),(0.3,0.79),(0.47,0.68)],water)
            p.ridge(base:1.06,amp:0.1,freq:1.6,phase:2,pine)
        case "wd:Q609097", "wd:Q49495619": // Great Sand Dunes: dunes against the snowy Sangre de Cristo range.
            p.circle(0.76,0.22,0.075,sun)
            p.mountain(0.29,0.18,width:0.4,base:0.67,body:blue,shade:night,snow:stone)
            p.mountain(0.72,0.27,width:0.47,base:0.67,body:fog,shade:blue,snow:cream)
            p.dune(0.65,top:0.48,base:0.75,color:sand,shade:rose)
            p.dune(0.29,top:0.59,base:0.91,color:sun,shade:rose)
            p.dune(0.7,top:0.77,base:1.05,color:sand,shade:clay)
        case "wd:Q609902": // Katmai: brown bear at Brooks Falls.
            p.circle(0.72,0.21,0.075,sun)
            p.mountain(0.29,0.28,width:0.48,base:0.64,body:fog,shade:blue,snow:stone)
            p.grove(0,1,base:0.67,count:14,height:0.27,pine,rng:&rng)
            p.rect(0,0.68,1,1,water)
            p.poly([(0,0.78),(0.41,0.76),(0.55,0.85),(1,0.87),(1,0.93),(0.48,0.94),(0.29,0.87),(0,0.89)],cream)
            p.bear(0.52,0.7,scale:0.3,clay)
            p.ripples(from:0.88,to:0.99,count:11,fog,rng:&rng)
        case "wd:Q676206": // Saguaro: towering silhouettes at Sonoran sunset.
            p.rect(0,0,1,1,rose)
            p.circle(0.74,0.32,0.14,sun)
            p.mountain(0.23,0.42,width:0.49,base:0.76,body:clay,shade:plum)
            p.ridge(base:0.93,amp:0.1,freq:1.5,phase:2,sand)
            p.saguaro(0.24,0.98,height:0.66,deep)
            p.saguaro(0.77,0.94,height:0.4,pine)
            p.saguaro(0.55,0.99,height:0.26,pine)
        case "wd:Q735202": // Joshua Tree: branching yuccas over rounded granite boulders.
            p.rect(0,0,1,1,sand)
            p.circle(0.73,0.2,0.09,cream)
            p.ellipse(0.15,0.7,0.45,0.47,rose)
            p.ellipse(0.4,0.7,0.44,0.35,clay)
            p.ellipse(0.83,0.68,0.49,0.43,rose)
            p.ridge(base:1,amp:0.14,freq:1.6,phase:2,plum)
            p.joshua(0.24,1,height:0.65,bark:night,leaf:pine)
            p.joshua(0.76,0.94,height:0.41,bark:clay,leaf:pine)
        case "wd:Q748597": // Wrangell–St. Elias: colossal mountain range and braided glacier.
            p.rect(0,0,1,1,blue)
            p.circle(0.81,0.19,0.075,cream)
            p.mountain(0.29,0.13,width:0.49,base:0.72,body:stone,shade:night,snow:cream)
            p.mountain(0.73,0.19,width:0.46,base:0.73,body:stone,shade:blue,snow:cream)
            p.poly([(0.38,0.46),(0.65,0.48),(0.58,0.65),(0.76,0.79),(0.61,1),(0.23,1),
                    (0.47,0.79),(0.31,0.66)],fog)
            for i in 0..<4 {
                let x=0.37+Double(i)*0.045
                p.line([(x,0.54),(x-0.02,0.66),(x+0.16,0.79),(x-0.07,0.98)],blue,width:0.009)
            }
            p.cliffs([(0,0.82),(0.22,0.78),(0.38,1),(0.68,1),(0.86,0.83),(1,0.75)],night)
        case "wd:Q777183": // Rocky Mountain: alpine cirque and high-country lake.
            p.circle(0.8,0.18,0.07,sun)
            p.mountain(0.2,0.31,width:0.44,base:0.67,body:fog,shade:blue,snow:stone)
            p.mountain(0.53,0.16,width:0.42,base:0.67,body:blue,shade:night,snow:cream)
            p.mountain(0.87,0.29,width:0.36,base:0.67,body:fog,shade:blue,snow:stone)
            p.ellipse(0.59,0.79,0.86,0.35,water)
            p.ripples(from:0.72,to:0.9,count:12,fog,rng:&rng)
            p.poly([(0,0.65),(0.22,0.68),(0.39,0.88),(0.18,1),(0,1)],moss)
            p.grove(0.02,0.2,base:1,count:5,height:0.34,pine,rng:&rng)
        case "wd:Q836264": // Kobuk Valley: Arctic sand dunes beside spruce forest.
            p.rect(0,0,1,1,fog)
            p.circle(0.65,0.2,0.09,cream)
            p.mountain(0.45,0.35,width:0.6,base:0.63,body:blue,shade:moss)
            p.grove(0,1,base:0.69,count:18,height:0.19,pine,rng:&rng)
            p.dune(0.75,top:0.55,base:0.88,color:sand,shade:rose)
            p.dune(0.28,top:0.69,base:1,color:sun,shade:sand)
            p.moose(0.61,0.79,scale:0.12,pine)
        case "wd:Q841503": // Kenai Fjords: glacier meeting ocean and a whale tail.
            p.rect(0,0,1,1,fog)
            p.mountain(0.18,0.22,width:0.46,base:0.69,body:blue,shade:night,snow:stone)
            p.mountain(0.83,0.17,width:0.45,base:0.7,body:blue,shade:night,snow:cream)
            p.poly([(0.4,0.36),(0.63,0.36),(0.7,0.7),(0.33,0.7)],stone)
            p.rect(0,0.7,1,1,water)
            p.ripples(from:0.74,to:0.98,count:17,fog,rng:&rng)
            p.poly([(0.49,0.9),(0.49,0.83),(0.35,0.8),(0.29,0.72),(0.44,0.76),(0.51,0.8),
                    (0.59,0.76),(0.74,0.72),(0.68,0.8),(0.54,0.84),(0.54,0.91)],night)
        case "wd:Q843075": // American Samoa: steep lush volcanic island and coral-blue ocean.
            p.circle(0.76,0.2,0.085,sun)
            p.mountain(0.39,0.24,width:0.58,base:0.67,body:moss,shade:pine)
            p.mountain(0.83,0.39,width:0.37,base:0.67,body:blue,shade:pine)
            p.rect(0,0.67,1,1,water)
            p.ripples(from:0.71,to:0.99,count:18,fog,rng:&rng)
            p.poly([(0,0.69),(0.25,0.75),(0.4,0.9),(0.23,1),(0,1)],sand)
            p.palm(0.13,0.95,height:0.48,bark:pine,leaf:deep)
            p.palm(0.27,0.98,height:0.32,bark:pine,leaf:deep)
        case "wd:Q866080": // Biscayne: turquoise shallows, coral and fish beneath the water.
            p.circle(0.74,0.17,0.075,sun)
            p.ridge(base:0.42,amp:0.055,freq:1.4,phase:3,pine)
            p.rect(0,0.42,1,1,water)
            p.ripples(from:0.45,to:0.55,count:12,fog,rng:&rng)
            p.rect(0,0.58,1,1,blue)
            for (x,y,w) in [(0.28,0.69,0.16),(0.61,0.61,0.19),(0.76,0.8,0.13)] {
                p.ellipse(x,y,w,w*0.43,sun)
                p.tri(x-w*0.62,y-w*0.2,w*0.19,y+w*0.18,sun)
            }
            for i in 0..<8 {
                let x=Double(i)/7
                p.line([(x,1),(x,0.88),(x-0.035,0.83)],rose,width:0.019)
                p.line([(x,0.92),(x+0.05,0.86)],rose,width:0.015)
            }
        case "wd:Q936623": // Kings Canyon: steep granite gorge and rapids of the Kings River.
            p.circle(0.57,0.19,0.075,sun)
            p.cliffs([(0,0.15),(0.28,0.29),(0.44,0.67),(0.61,0.66),(0.73,0.26),(1,0.1)],stone)
            p.poly([(0,0.15),(0.18,0.23),(0.13,0.59),(0.31,0.78),(0,1)],blue)
            p.poly([(1,0.1),(0.85,0.27),(0.78,0.61),(0.62,0.79),(1,1)],fog)
            p.poly([(0.44,0.63),(0.59,0.66),(0.46,0.79),(0.64,0.88),(0.53,1),(0.24,1),(0.5,0.89),(0.35,0.79)],water)
            p.line([(0.47,0.72),(0.41,0.79),(0.53,0.88)],cream,width:0.012)
            p.grove(0,0.23,base:1,count:6,height:0.33,pine,rng:&rng)
            p.grove(0.78,1,base:1,count:5,height:0.36,pine,rng:&rng)
        case "wd:Q944329": // Mount Rainier: massive snow-capped dome above wildflower meadows.
            p.circle(0.79,0.18,0.085,sun)
            p.poly([(0.02,0.72),(0.22,0.53),(0.35,0.27),(0.47,0.16),(0.6,0.17),(0.71,0.27),
                    (0.82,0.56),(1,0.72)],blue)
            p.poly([(0.35,0.27),(0.47,0.16),(0.6,0.17),(0.71,0.27),(0.77,0.43),
                    (0.61,0.35),(0.55,0.53),(0.47,0.38),(0.29,0.46)],cream)
            p.ridge(base:0.86,amp:0.19,freq:1.3,phase:3,moss)
            p.ridge(base:1,amp:0.1,freq:1.4,phase:2,pine)
            for i in 0..<18 {
                let x=Double(i)/17, y=rng.range(0.89,0.99)
                p.circle(x,y,0.014,[rose,sun,cream][i%3])
            }
        case "wd:Q1074719": // Chiricahua: Wonderland of Rocks, balanced rhyolite spires.
            p.rect(0,0,1,1,fog)
            p.circle(0.72,0.19,0.08,sun)
            p.mountain(0.3,0.35,width:0.53,base:0.76,body:blue,shade:pine)
            p.ridge(base:1,amp:0.12,freq:1.6,phase:2,moss)
            for (x,h,w) in [(0.1,0.42,0.09),(0.31,0.65,0.1),(0.49,0.43,0.07),(0.72,0.57,0.11),(0.9,0.35,0.09)] {
                p.poly([(x-w,0.98),(x-w*0.45,0.98-h*0.63),(x-w*0.34,0.98-h),
                        (x+w*0.38,0.98-h),(x+w*0.45,0.98-h*0.55),(x+w,0.98)],stone)
                p.ellipse(x,0.98-h,w*1.5,0.09,blue)
                p.line([(x-w*0.12,0.98-h*0.82),(x-w*0.3,0.95)],fog,width:0.011)
            }
            p.grove(0.55,0.66,base:1,count:3,height:0.24,pine,rng:&rng)
        case "wd:Q1137640": // Haleakalā: high crater ridges above a sea of clouds at dawn.
            p.rect(0,0,1,1,rose)
            p.circle(0.72,0.24,0.12,sun)
            p.ridge(base:0.52,amp:0.08,freq:1.6,phase:2,cream)
            p.cliffs([(0,0.43),(0.24,0.58),(0.38,0.49),(0.54,0.69),(0.82,0.45),(1,0.54)],plum)
            p.cliffs([(0,0.65),(0.28,0.64),(0.47,0.8),(0.72,0.67),(1,0.76)],clay)
            p.tri(0.59,0.58,0.15,0.87,rose)
            p.tri(0.25,0.68,0.13,0.92,plum)
            p.ridge(base:1,amp:0.1,freq:1.7,phase:1,night)
        case "wd:Q1137657": // Great Basin: ancient bristlecone and Wheeler Peak.
            p.rect(0,0,1,1,fog)
            p.circle(0.75,0.18,0.075,sun)
            p.mountain(0.63,0.16,width:0.53,base:0.73,body:blue,shade:night,snow:cream)
            p.ridge(base:0.87,amp:0.16,freq:1.2,phase:1,moss)
            p.ridge(base:1,amp:0.11,freq:1.4,phase:2,pine)
            p.poly([(0.16,1),(0.22,0.68),(0.16,0.48),(0.26,0.26),(0.31,0.29),
                    (0.28,0.56),(0.4,0.76),(0.36,1)],clay)
            p.line([(0.23,0.54),(0.07,0.42),(0.06,0.32)],clay,width:0.042)
            p.line([(0.29,0.68),(0.44,0.48),(0.47,0.35)],clay,width:0.032)
            p.ellipse(0.09,0.31,0.2,0.12,deep)
            p.ellipse(0.44,0.35,0.22,0.14,deep)
            p.ellipse(0.3,0.28,0.18,0.12,deep)
        case "wd:Q1137669": // Theodore Roosevelt: bison in rolling Little Missouri badlands.
            p.rect(0,0,1,1,sand)
            p.circle(0.77,0.23,0.09,cream)
            p.jagged(base:0.65,amp:0.14,steps:9,rng:&rng,rose)
            p.ridge(base:0.77,amp:0.12,freq:1.6,phase:2,clay)
            p.ridge(base:0.87,amp:0.14,freq:1.4,phase:3,moss)
            p.ridge(base:1,amp:0.11,freq:1.2,phase:1,pine)
            p.bison(0.31,0.84,scale:0.28,night)
            p.bison(0.71,0.79,scale:0.15,night)
        case "wd:Q1143416": // Hot Springs: bathhouse architecture and thermal steam.
            p.rect(0,0,1,1,fog)
            p.ridge(base:0.74,amp:0.22,freq:1.4,phase:3,moss)
            p.grove(0,1,base:0.76,count:11,height:0.3,pine,rng:&rng)
            p.rect(0.2,0.43,0.81,0.81,cream)
            p.roof(0.505,0.3,half:0.35,height:0.14,clay)
            for i in 0..<6 {
                let x=0.25+Double(i)*0.095
                p.rect(x,0.53,x+0.05,0.77,blue)
                p.ellipse(x+0.025,0.53,0.05,0.065,blue)
            }
            p.ellipse(0.51,0.91,0.63,0.12,blue)
            for x in [0.39,0.52,0.66] {p.line([(x,0.9),(x-0.025,0.82),(x+0.01,0.74),(x-0.01,0.66)],stone,width:0.015)}
        case "wd:Q1143655": // Dry Tortugas: Fort Jefferson surrounded by clear tropical water.
            p.circle(0.77,0.18,0.083,sun)
            p.rect(0,0.43,1,1,water)
            p.ripples(from:0.49,to:0.97,count:17,fog,rng:&rng)
            p.ellipse(0.49,0.76,0.77,0.38,sand)
            p.poly([(0.2,0.54),(0.44,0.43),(0.74,0.5),(0.83,0.7),(0.59,0.82),(0.28,0.74)],clay)
            p.poly([(0.29,0.57),(0.45,0.5),(0.68,0.55),(0.74,0.68),(0.57,0.74),(0.35,0.69)],moss)
            for i in 0..<5 {
                let x=0.33+Double(i)*0.065
                p.rect(x,0.71+Double(i)*0.013,x+0.025,0.77+Double(i)*0.01,plum)
            }
            p.line([(0.2,0.54),(0.44,0.43),(0.74,0.5),(0.83,0.7)],rose,width:0.016)
        case "wd:Q1163542": // Lassen Volcanic: Lassen Peak and steaming sulfur basin.
            p.circle(0.76,0.2,0.08,sun)
            p.mountain(0.49,0.17,width:0.55,base:0.69,body:blue,shade:night,snow:stone)
            p.ridge(base:0.86,amp:0.17,freq:1.3,phase:2,moss)
            p.ellipse(0.58,0.83,0.78,0.27,sand)
            p.ellipse(0.61,0.83,0.53,0.18,water)
            p.ellipse(0.61,0.83,0.33,0.09,blue)
            for x in [0.43,0.58,0.72] {
                p.ellipse(x,0.69,0.13,0.13,cream)
                p.ellipse(x+0.04,0.6,0.18,0.12,fog)
            }
            p.ridge(base:1.03,amp:0.08,freq:1.5,phase:4,pine)
        case "wd:Q1163799", "wd:Q7054706": // North Cascades: rugged jagged summits and turquoise Diablo Lake.
            p.circle(0.82,0.16,0.06,sun)
            p.mountain(0.12,0.23,width:0.35,base:0.64,body:blue,shade:night,snow:stone)
            p.mountain(0.38,0.13,width:0.38,base:0.65,body:blue,shade:night,snow:cream)
            p.mountain(0.69,0.18,width:0.39,base:0.65,body:fog,shade:blue,snow:stone)
            p.mountain(0.93,0.3,width:0.3,base:0.65,body:blue,shade:night,snow:stone)
            p.poly([(0.35,0.61),(0.55,0.62),(0.46,0.74),(0.66,0.79),(0.76,1),(0.19,1),(0.5,0.82),(0.29,0.74)],water)
            p.grove(0,0.38,base:0.94,count:13,height:0.27,pine,rng:&rng)
            p.grove(0.74,1,base:1,count:11,height:0.34,deep,rng:&rng)
        case "wd:Q1200164": // White Sands: brilliant gypsum dunes and distant desert mountains.
            p.rect(0,0,1,1,sky)
            p.circle(0.79,0.2,0.1,cream)
            p.mountain(0.49,0.44,width:0.7,base:0.68,body:blue,shade:fog)
            p.dune(0.65,top:0.5,base:0.75,color:cream,shade:stone)
            p.dune(0.24,top:0.62,base:0.94,color:Theme.snow,shade:stone)
            p.dune(0.72,top:0.78,base:1.03,color:cream,shade:fog)
            for i in 0..<7 {p.line([(0.12,0.98),(0.12+cos(Double(i)*0.5)*0.09,0.81)],pine,width:0.01)}
        case "wd:Q1334313": // Wind Cave: rare boxwork ceilings in limestone passages.
            p.rect(0,0,1,1,night)
            p.ellipse(0.5,0.55,0.88,0.74,plum)
            p.ellipse(0.5,0.57,0.53,0.49,clay)
            p.poly([(0.34,0.98),(0.42,0.58),(0.55,0.5),(0.66,0.62),(0.73,0.98)],night)
            for i in 0..<6 {
                let y=0.06+Double(i)*0.07
                for n in 0..<8 {
                    let x=Double(n)*0.15 - (i%2==0 ? 0.05 : 0)
                    p.line([(x,y),(x+0.035,y+0.05),(x+0.11,y+0.05),(x+0.15,y)],sand,width:0.007)
                }
            }
            p.ellipse(0.55,0.91,0.33,0.075,rose)
        case "wd:Q1368788": // Voyageurs: chain of northern lakes with canoe and islands.
            p.circle(0.77,0.21,0.085,sun)
            p.ridge(base:0.55,amp:0.08,freq:1.2,phase:1,fog)
            p.rect(0,0.55,1,1,water)
            p.ellipse(0.27,0.64,0.48,0.13,pine)
            p.grove(0.1,0.47,base:0.63,count:11,height:0.16,pine,rng:&rng)
            p.ellipse(0.8,0.74,0.44,0.13,blue)
            p.grove(0.66,1,base:0.73,count:10,height:0.19,pine,rng:&rng)
            p.ripples(from:0.76,to:0.99,count:19,fog,rng:&rng)
            p.canoe(0.45,0.88,width:0.26,deep)
        case "wd:Q1427197": // Big Bend: Rio Grande at Santa Elena Canyon.
            p.rect(0,0,1,1,sand)
            p.circle(0.58,0.2,0.09,cream)
            p.poly([(0,0.23),(0.36,0.26),(0.39,0.47),(0.47,0.76),(0.29,1),(0,1)],clay)
            p.poly([(1,0.13),(0.64,0.21),(0.61,0.49),(0.55,0.77),(0.76,1),(1,1)],plum)
            p.poly([(0,0.23),(0.15,0.25),(0.18,0.63),(0.35,0.82),(0,1)],rose)
            p.poly([(0.47,0.7),(0.56,0.7),(0.5,0.8),(0.71,0.91),(0.57,1),(0.29,1),
                    (0.55,0.91),(0.38,0.8)],water)
            p.grove(0,0.13,base:1,count:4,height:0.16,pine,rng:&rng)
        case "wd:Q1783768": // Pinnacles: volcanic rock spires and a soaring condor.
            p.circle(0.73,0.2,0.085,sun)
            p.ridge(base:0.67,amp:0.17,freq:1.2,phase:4,fog)
            for (x,h,w) in [(0.1,0.49,0.15),(0.35,0.65,0.16),(0.6,0.43,0.12),(0.83,0.55,0.13)] {
                p.poly([(x-w,0.89),(x-w*0.74,0.89-h*0.59),(x-w*0.18,0.89-h),
                        (x+w*0.32,0.89-h*0.91),(x+w*0.6,0.89-h*0.48),(x+w,0.89)],rose)
                p.line([(x-w*0.18,0.89-h),(x+w*0.12,0.89-h*0.47),(x+w*0.16,0.89)],clay,width:0.013)
            }
            p.poly([(0.32,0.23),(0.41,0.21),(0.49,0.25),(0.57,0.21),(0.68,0.22),
                    (0.59,0.28),(0.51,0.27),(0.49,0.3),(0.47,0.27),(0.41,0.28)],night)
            p.ridge(base:1,amp:0.12,freq:1.4,phase:2,pine)
        case "wd:Q6023179": // Indiana Dunes: Lake Michigan beach, grasses and wooded dunes.
            p.circle(0.77,0.19,0.085,sun)
            p.rect(0,0.52,1,1,water)
            p.ripples(from:0.56,to:0.95,count:18,fog,rng:&rng)
            p.dune(0.2,top:0.58,base:0.97,color:sand,shade:cream)
            p.grove(0,0.2,base:0.76,count:6,height:0.22,pine,rng:&rng)
            for i in 0..<12 {
                let x=Double(i)*0.044
                p.line([(x,0.97),(x+rng.range(-0.03,0.02),rng.range(0.78,0.91))],moss,width:0.01)
            }
        case "wd:Q14221931", "wd:Q712296": // Lake Clark: glacier-cut lake beneath volcanoes.
            p.circle(0.74,0.19,0.08,sun)
            p.mountain(0.27,0.24,width:0.48,base:0.65,body:blue,shade:night,snow:cream)
            p.mountain(0.81,0.16,width:0.47,base:0.65,body:fog,shade:blue,snow:stone)
            p.rect(0,0.65,1,1,water)
            p.ripples(from:0.71,to:0.99,count:19,fog,rng:&rng)
            p.poly([(0,0.61),(0.28,0.7),(0.44,0.83),(0.3,1),(0,1)],pine)
            p.grove(0.02,0.25,base:0.87,count:9,height:0.28,deep,rng:&rng)
            p.bear(0.34,0.9,scale:0.16,deep)
        case "wd:Q31818549", "wd:Q7011245": // New River Gorge: steel arch bridge spanning forested river valley.
            p.circle(0.73,0.2,0.075,sun)
            p.ridge(base:0.59,amp:0.19,freq:1.2,phase:2,fog)
            p.poly([(0,0.36),(0.25,0.49),(0.47,0.81),(0.29,1),(0,1)],pine)
            p.poly([(1,0.34),(0.75,0.5),(0.56,0.8),(0.68,1),(1,1)],moss)
            p.poly([(0.48,0.7),(0.55,0.7),(0.5,0.81),(0.65,0.91),(0.53,1),(0.32,1),
                    (0.55,0.91),(0.4,0.81)],water)
            p.grove(0.05,0.34,base:0.86,count:11,height:0.3,deep,rng:&rng)
            p.grove(0.68,1,base:0.9,count:11,height:0.29,pine,rng:&rng)
            p.line([(0.07,0.49),(0.93,0.49)],stone,width:0.022)
            p.arch(0.5,0.82,width:0.66,height:0.32,stone,thickness:0.02)
            for (x,y) in [(0.24,0.7),(0.36,0.57),(0.5,0.5),(0.64,0.57),(0.76,0.7)] {
                p.line([(x,0.49),(x,y)],stone,width:0.009)
            }
        case "wd:Q491005": // Virgin Islands: Trunk Bay, white sand and tropical islands.
            p.circle(0.78,0.19,0.085,sun)
            p.mountain(0.16,0.36,width:0.43,base:0.54,body:moss,shade:pine)
            p.mountain(0.76,0.38,width:0.36,base:0.54,body:blue,shade:pine)
            p.rect(0,0.54,1,1,water)
            p.ellipse(0.7,0.67,0.43,0.11,blue)
            p.ellipse(0.75,0.64,0.19,0.13,pine)
            p.poly([(0,0.63),(0.21,0.68),(0.44,0.82),(0.64,0.9),(0.91,0.94),(1,1),(0,1)],cream)
            p.palm(0.13,0.99,height:0.5,bark:pine,leaf:deep)
            p.palm(0.34,1,height:0.31,bark:pine,leaf:deep)
            p.ripples(from:0.69,to:0.81,count:8,fog,rng:&rng)
        default:
            var paletteRng = SeededRandom(place.id, salt: 77)
            let palette = StickerPalette(biome: place.biome, rng: &paletteRng)
            BiomeKit.draw(place.biome, p, palette, &rng)
        }
    }
}

/// Original illustration in a die-cut silhouette, independent of visit state.
struct StickerArt: View {
    let place: Place
    @Environment(\.displayScale) private var displayScale
    var collected: Bool = true
    /// Set when a parent already describes the place (list rows).
    var decorative = false

    var body: some View {
        let shape = Self.shape(for: place.id)
        Canvas { ctx, size in
            let side = min(size.width, size.height)
            let full = CGRect(x: (size.width - side) / 2, y: (size.height - side) / 2, width: side, height: side)
            let border = max(1.5, side * 0.045)
            let inner = full.insetBy(dx: border, dy: border)
            ctx.fill(shape.path(in: full), with: .color(Theme.dieCut))
            var clipped = ctx
            clipped.clip(to: shape.path(in: inner))
            if !BundledPlaceArt.draw(place, context: clipped, area: inner, displayScale: displayScale) {
                PlaceIllustration.draw(place, Painter(ctx: clipped, area: inner))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .shadow(color: Theme.ink.opacity(collected ? 0.15 : 0), radius: 2, y: 1)
        .accessibilityElement()
        .accessibilityHidden(decorative)
        .accessibilityLabel("\(place.name) sticker, \(collected ? "collected" : "not collected")")
    }

    static func shape(for id: String) -> StickerShape {
        var rng = SeededRandom(id, salt: 5)
        return StickerShape.allCases[Int(rng.next() * Double(StickerShape.allCases.count)) % StickerShape.allCases.count]
    }
}

/// Biome glyph in one color (used inside stamps).
struct BiomeGlyph: View {
    let biome: Biome
    let color: Color
    var body: some View {
        Canvas { ctx, size in
            BiomeKit.glyph(biome, Painter(ctx: ctx, area: CGRect(origin: .zero, size: size)), color)
        }
        .accessibilityHidden(true)
    }
}


/// A full-bleed postcard and the die-cut sticker share the same original scene renderer.
struct StickerScene: View {
    let place: Place
    @Environment(\.displayScale) private var displayScale
    var body: some View {
        Canvas { ctx, size in
            let area = CGRect(origin: .zero, size: size)
            var clipped = ctx
            clipped.clip(to: Path(area))
            if !BundledPlaceArt.draw(place, context: clipped, area: area, displayScale: displayScale) {
                PlaceIllustration.draw(place, Painter(ctx: clipped, area: area))
            }
        }
        .accessibilityHidden(true)
    }
}
