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
        let c = pt(u, v), rr = r * area.width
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

struct StickerPalette {
    let bg: Color, far: Color, primary: Color, secondary: Color, accent: Color
    init(kind: PlaceKind, rng: inout SeededRandom) {
        let main = Theme.color(for: kind)
        let roll = rng.next()
        var background = roll < 0.5 ? Theme.ocean : (roll < 0.8 ? Theme.mint : Theme.sun)
        if background == main { background = Theme.sun }
        primary = main
        bg = background
        accent = background == Theme.sun ? Theme.snow : Theme.sun
        far = Theme.fog
        let options = [Theme.forest, Theme.coral, Theme.violet, Theme.ocean, Theme.navy].filter { $0 != main && $0 != background }
        secondary = options[Int(rng.next() * Double(options.count)) % options.count]
    }
}

enum BiomeKit {
    static func draw(_ biome: Biome, _ p: Painter, _ c: StickerPalette, _ rng: inout SeededRandom) {
        p.rect(0, 0, 1, 1, c.bg)
        let sx = rng.range(0.2, 0.8), j = rng.range(-0.1, 0.1), ph = rng.range(0, 6.28)
        switch biome {
        case .mountain:
            p.circle(sx > 0.5 ? 0.22 : 0.78, 0.24, 0.09, c.accent)
            p.ridge(base: 0.62, amp: 0.14, freq: 1.5, phase: ph, c.far)
            let a = 0.4 + j
            p.tri(a, 0.26, 0.34, 0.8, c.primary)
            p.tri(a, 0.26, 0.095, 0.4, Theme.snow)
            p.tri(0.74 - j, 0.44, 0.24, 0.8, c.secondary)
            p.ridge(base: 0.86, amp: 0.06, freq: 2, phase: ph, c.primary)
        case .forest:
            p.circle(sx, 0.22, 0.08, c.accent)
            p.ridge(base: 0.58, amp: 0.12, freq: 1.2, phase: ph, c.far)
            for (i, u) in [0.18, 0.4, 0.62, 0.84].enumerated() {
                let h = 0.3 + 0.12 * Double((i + Int(sx * 10)) % 3)
                p.tri(u + j * 0.3, 0.8 - h, 0.12, 0.82, i % 2 == 0 ? c.primary : c.secondary)
            }
            p.ridge(base: 0.88, amp: 0.05, freq: 2.5, phase: ph, c.primary)
        case .desert:
            p.circle(sx, 0.3, 0.13, c.accent)
            p.rect(0.12 + j, 0.5, 0.32 + j, 0.75, c.primary)
            p.rect(0.5, 0.58, 0.82, 0.75, c.primary)
            p.rect(0.55, 0.52, 0.76, 0.58, c.secondary)
            p.ridge(base: 0.78, amp: 0.1, freq: 1, phase: ph, c.secondary)
            p.ridge(base: 0.9, amp: 0.06, freq: 1.5, phase: ph + 1, c.far)
        case .canyon:
            p.circle(sx > 0.5 ? 0.25 : 0.75, 0.2, 0.08, c.accent)
            p.jagged(base: 0.5, amp: 0.2, steps: 8, rng: &rng, c.far)
            p.jagged(base: 0.66, amp: 0.16, steps: 7, rng: &rng, c.primary)
            p.jagged(base: 0.8, amp: 0.12, steps: 6, rng: &rng, c.secondary)
            p.rect(0.4 + j, 0.72, 0.6 + j, 1, c.bg)
        case .coast:
            p.circle(0.72, 0.26, 0.1, c.accent)
            p.rect(0, 0.55, 1, 1, c.secondary)
            p.ridge(base: 0.7, amp: 0.05, freq: 3, phase: ph, c.bg)
            p.ridge(base: 0.82, amp: 0.05, freq: 3, phase: ph + 2, c.primary)
            p.poly([(0, 0.4), (0.3, 0.38), (0.4, 0.6), (0.34, 0.9), (0, 0.9)], c.far)
        case .lake:
            p.circle(sx, 0.2, 0.07, c.accent)
            p.tri(0.3 + j, 0.28, 0.3, 0.55, c.far)
            p.tri(0.7, 0.34, 0.28, 0.55, c.primary)
            p.rect(0, 0.55, 1, 1, c.secondary)
            p.tri(0.3 + j, 0.82, 0.3, 0.55, c.far)
            p.ridge(base: 0.93, amp: 0.03, freq: 4, phase: ph, c.primary)
        case .glacier:
            p.circle(0.8, 0.2, 0.07, c.accent)
            p.tri(0.35 + j, 0.2, 0.32, 0.78, Theme.snow)
            p.tri(0.7, 0.4, 0.24, 0.78, c.secondary)
            p.tri(0.7, 0.4, 0.07, 0.5, Theme.snow)
            p.poly([(0, 0.78), (1, 0.78), (1, 1), (0, 1)], c.primary)
            p.tri(0.25, 0.82, 0.06, 0.95, Theme.snow)
        case .volcano:
            p.circle(0.2, 0.2, 0.07, c.accent)
            p.poly([(0.1, 0.85), (0.4 + j, 0.4), (0.6 + j, 0.4), (0.9, 0.85)], c.far)
            p.poly([(0.4 + j, 0.4), (0.6 + j, 0.4), (0.57 + j, 0.46), (0.5 + j, 0.43), (0.43 + j, 0.47)], c.primary)
            p.circle(0.52 + j, 0.28, 0.07, Theme.snow)
            p.circle(0.6 + j, 0.18, 0.05, Theme.snow)
            p.ridge(base: 0.86, amp: 0.05, freq: 2, phase: ph, c.secondary)
        case .wetland:
            p.circle(sx, 0.25, 0.1, c.accent)
            p.rect(0, 0.6, 1, 1, c.secondary)
            for i in 0..<7 {
                let u = 0.1 + 0.13 * Double(i) + j * 0.2
                p.rect(u, 0.38 + 0.06 * Double(i % 3), u + 0.025, 0.75, c.primary)
                p.circle(u + 0.012, 0.38 + 0.06 * Double(i % 3), 0.03, c.primary)
            }
            p.ridge(base: 0.9, amp: 0.04, freq: 3, phase: ph, c.far)
        case .plains:
            p.circle(sx, 0.3, 0.14, c.accent)
            p.ridge(base: 0.62, amp: 0.08, freq: 1, phase: ph, c.far)
            p.ridge(base: 0.74, amp: 0.07, freq: 1.5, phase: ph + 1, c.secondary)
            p.ridge(base: 0.88, amp: 0.05, freq: 2, phase: ph + 2, c.primary)
            p.rect(0.5 + j, 0.52, 0.52 + j, 0.76, c.primary)
            p.circle(0.51 + j, 0.5, 0.08, c.primary)
        case .cave:
            p.rect(0, 0, 1, 1, c.far)
            var arch = Path()
            arch.move(to: p.pt(0.22, 1)); arch.addLine(to: p.pt(0.22, 0.5))
            arch.addArc(center: p.pt(0.5, 0.5), radius: 0.28 * p.area.width, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            arch.addLine(to: p.pt(0.78, 1)); arch.closeSubpath()
            p.ctx.fill(arch, with: .color(c.primary))
            p.rect(0, 0.88, 1, 1, c.secondary)
            for i in 0..<5 { p.tri(0.1 + 0.2 * Double(i) + j * 0.3, 0.38 + 0.08 * Double(i % 2), 0.05, 0.0, c.secondary) }
            p.circle(0.5, 0.62, 0.07, c.accent)
        case .historic:
            p.circle(0.8, 0.2, 0.08, c.accent)
            p.rect(0.08, 0.82, 0.92, 0.9, c.far)
            p.poly([(0.14, 0.4), (0.5, 0.2), (0.86, 0.4)], c.primary)
            for i in 0..<4 { let u = 0.2 + 0.18 * Double(i); p.rect(u, 0.44, u + 0.08, 0.82, c.secondary) }
            p.rect(0.14, 0.4, 0.86, 0.44, c.primary)
        case .city:
            p.circle(sx, 0.22, 0.08, c.accent)
            var u = 0.04
            while u < 0.92 {
                let w = rng.range(0.1, 0.18), h = rng.range(0.25, 0.55)
                p.rect(u, 0.85 - h, u + w, 0.85, Int(u * 10) % 2 == 0 ? c.primary : c.secondary)
                p.rect(u + w * 0.3, 0.85 - h + 0.05, u + w * 0.5, 0.85 - h + 0.09, c.accent)
                u += w + 0.02
            }
            p.rect(0, 0.85, 1, 1, c.far)
        case .monument:
            p.circle(0.8, 0.2, 0.08, c.accent)
            p.ridge(base: 0.78, amp: 0.06, freq: 1.5, phase: ph, c.far)
            p.poly([(0.46 + j, 0.14), (0.54 + j, 0.14), (0.58 + j, 0.82), (0.42 + j, 0.82)], c.primary)
            p.poly([(0.46 + j, 0.14), (0.5 + j, 0.07), (0.54 + j, 0.14)], c.secondary)
            p.rect(0.3 + j, 0.82, 0.7 + j, 0.88, c.secondary)
            p.ridge(base: 0.92, amp: 0.03, freq: 2, phase: ph, c.far)
        }
    }

    /// Single-color glyph used for the not-collected silhouette and on stamps.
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

/// Die-cut sticker. Collected = full color; not collected = dashed silhouette with a biome glyph.
struct StickerArt: View {
    let place: Place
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
            if collected {
                ctx.fill(shape.path(in: full), with: .color(Theme.dieCut))
                var clipped = ctx
                clipped.clip(to: shape.path(in: inner))
                var rng = SeededRandom(place.id)
                var palRng = SeededRandom(place.id, salt: 77)
                let pal = StickerPalette(kind: place.kind, rng: &palRng)
                BiomeKit.draw(place.biome, Painter(ctx: clipped, area: inner), pal, &rng)
            } else {
                let path = shape.path(in: inner)
                let tint = Theme.color(for: place.kind)
                ctx.fill(path, with: .color(tint.opacity(0.12)))
                ctx.stroke(path, with: .color(tint), style: StrokeStyle(lineWidth: max(1, side * 0.025), dash: [side * 0.06, side * 0.05]))
                BiomeKit.glyph(place.biome, Painter(ctx: ctx, area: inner.insetBy(dx: inner.width * 0.12, dy: inner.height * 0.12)), tint)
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


/// Wide artwork scene (no die-cut shape) for cards. Fills its frame; the biome kit is stretched to fit.
struct StickerScene: View {
    let place: Place
    var body: some View {
        Canvas { ctx, size in
            var rng = SeededRandom(place.id)
            var palRng = SeededRandom(place.id, salt: 77)
            let pal = StickerPalette(kind: place.kind, rng: &palRng)
            BiomeKit.draw(place.biome, Painter(ctx: ctx, area: CGRect(origin: .zero, size: size)), pal, &rng)
        }
        .accessibilityHidden(true)
    }
}
