import SwiftUI

/// Traveler rank emblems, levels 1 to 7 (Beginner, Wanderer, Explorer, Traveler, Pathfinder, Globetrotter, Legend). Code-drawn, no raster.
///
/// A rounded HEXAGON (trail-marker shape, deliberately not the round badge disc nor the scalloped completion seal) holding a motif that
/// grows with the level: 1 one footprint, 2 two footprints, 3 compass, 4 compass rose in a ring, 5 map pin between laurels,
/// 6 globe with an orbit ring, 7 globe with orbit ring and a crown of three stars. The rim follows the badge level language: levels 1 to 2 a
/// thin single ring, 3 to 4 a double ring, 5 to 6 a thicker double ring, 7 the passport gold foil (the style guide's gold, used here for the
/// top rank only). One tint (`Theme.ocean`, no red, orange, amber or green), so it works in light and dark; level 7's rim is gold in both.
///
/// Sizes: 28 pt (Journey summary line), 56 pt, 120 pt (share card, level-up notice). The caller sets the accessibility label (the level name):
/// the view is an accessibility element with that label, or hidden when `accessibilityLabel` is nil.
struct RankEmblem: View {
    let level: Int
    var size: CGFloat = 56
    var accessibilityLabel: String? = nil
    @Environment(\.badgeStyle) private var badgeStyle

    init(level: Int, size: CGFloat = 56, accessibilityLabel: String? = nil) {
        self.level = min(7, max(1, level)); self.size = size; self.accessibilityLabel = accessibilityLabel
    }

    private var tint: Color { Theme.ocean }

    var body: some View {
        let art = Group {
            if let image = RankFaces.image(level: level, style: badgeStyle) {
                // An illustrated badge style (Settings): the finished artwork, never tinted; same frame as the native hexagon.
                Image(uiImage: image).resizable().interpolation(.high).aspectRatio(1, contentMode: .fit)
            } else {
                ZStack {
                    hexagon(inset: 0).fill(Theme.surface)
                    hexagon(inset: 0).fill(tint.opacity(0.14))
                    rim
                    Canvas { ctx, sz in RankGlyph.draw(level: level, in: &ctx, size: sz, tint: tint, foil: level == 7) }
                        .padding(size * 0.2)
                }
            }
        }
        .frame(width: size, height: size)
        if let accessibilityLabel {
            art.accessibilityElement(children: .ignore).accessibilityLabel(accessibilityLabel)
        } else {
            art.accessibilityHidden(true)
        }
    }

    private func hexagon(inset: CGFloat) -> RoundedHexagon { RoundedHexagon(inset: inset * size) }

    @ViewBuilder private var rim: some View {
        let w = max(1.2, size * 0.035)
        switch level {
        case 1:
            hexagon(inset: 0.02).stroke(tint.opacity(0.75), lineWidth: w)
        case 2:
            hexagon(inset: 0.02).stroke(tint, lineWidth: w * 1.3)
        case 3, 4:
            hexagon(inset: 0.02).stroke(tint, lineWidth: w * 1.3)
            hexagon(inset: 0.07).stroke(tint.opacity(0.55), lineWidth: w * 0.7)
        case 5, 6:
            hexagon(inset: 0.025).stroke(tint, lineWidth: w * 2.0)
            hexagon(inset: 0.09).stroke(tint.opacity(0.6), lineWidth: w * 0.8)
        default:
            hexagon(inset: 0.025).stroke(LinearGradient(colors: [Theme.passportFoilLight, Theme.passportFoil, Theme.passportFoilShade],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: w * 2.4)
            hexagon(inset: 0.095).stroke(Theme.passportFoil.opacity(0.8), lineWidth: w * 0.8)
        }
    }
}

/// Pointy-top hexagon with softly rounded corners, inscribed in the square.
struct RoundedHexagon: InsettableShape {
    var inset: CGFloat = 0
    func inset(by amount: CGFloat) -> RoundedHexagon { RoundedHexagon(inset: inset + amount) }
    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
        let c = CGPoint(x: r.midX, y: r.midY), R = min(r.width, r.height) / 2
        // vertices of a pointy-top hexagon, corners rounded by arcs through the midpoints
        let pts = (0..<6).map { k -> CGPoint in
            let a = CGFloat(k) * .pi / 3 - .pi / 2
            return CGPoint(x: c.x + R * cos(a), y: c.y + R * sin(a))
        }
        var p = Path()
        let radius = R * 0.16
        func toward(_ from: CGPoint, _ to: CGPoint) -> CGPoint {
            let dx = to.x - from.x, dy = to.y - from.y, len = max(0.001, hypot(dx, dy))
            return CGPoint(x: from.x + dx / len * radius, y: from.y + dy / len * radius)
        }
        for k in 0..<6 {
            let cur = pts[k], next = pts[(k + 1) % 6], prev = pts[(k + 5) % 6]
            if k == 0 { p.move(to: toward(cur, prev)) } else { p.addLine(to: toward(cur, prev)) }
            p.addQuadCurve(to: toward(cur, next), control: cur)
        }
        p.closeSubpath()
        return p
    }
}

/// The motifs, in unit coordinates, one tint (the foil only for the level 7 crown stars).
enum RankGlyph {
    static func draw(level: Int, in ctx: inout GraphicsContext, size: CGSize, tint: Color, foil: Bool) {
        let s = min(size.width, size.height)
        let lw = max(1.3, s * 0.075)
        let stroke = StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s + (size.width - s) / 2, y: y * s + (size.height - s) / 2) }
        func ring(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: pt(cx, cy).x - r * s, y: pt(cx, cy).y - r * s, width: 2 * r * s, height: 2 * r * s))
        }
        func foot(_ cx: CGFloat, _ cy: CGFloat, _ scale: CGFloat, _ angle: CGFloat) -> Path {
            // a footprint: an oval sole and a round heel, rotated about its centre
            var p = Path()
            p.addEllipse(in: CGRect(x: -0.11 * scale, y: -0.26 * scale, width: 0.22 * scale, height: 0.34 * scale))
            p.addEllipse(in: CGRect(x: -0.085 * scale, y: 0.12 * scale, width: 0.17 * scale, height: 0.14 * scale))
            let t = CGAffineTransform(translationX: 0, y: 0).rotated(by: angle)
            let q = p.applying(t).applying(CGAffineTransform(scaleX: s, y: s))
            return q.offsetBy(dx: pt(cx, cy).x, dy: pt(cx, cy).y)
        }
        func star(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
            var p = Path()
            for k in 0..<10 {
                let a = CGFloat(k) * .pi / 5 - .pi / 2, rr = k % 2 == 0 ? r : r * 0.42
                let q = pt(cx + rr * cos(a), cy + rr * sin(a))
                if k == 0 { p.move(to: q) } else { p.addLine(to: q) }
            }
            p.closeSubpath(); return p
        }
        let gold = Theme.passportFoil
        switch level {
        case 1:
            ctx.fill(foot(0.5, 0.5, 1.5, 0.12), with: .color(tint))
        case 2:
            ctx.fill(foot(0.36, 0.58, 1.05, -0.15), with: .color(tint))
            ctx.fill(foot(0.64, 0.42, 1.05, 0.15), with: .color(tint))
        case 3:
            ctx.stroke(ring(0.5, 0.5, 0.42), with: .color(tint), style: stroke)
            var n = Path(); n.move(to: pt(0.5, 0.16)); n.addLine(to: pt(0.62, 0.5)); n.addLine(to: pt(0.5, 0.84)); n.addLine(to: pt(0.38, 0.5)); n.closeSubpath()
            ctx.fill(n, with: .color(tint))
            ctx.fill(ring(0.5, 0.5, 0.05), with: .color(Theme.surface))
        case 4:
            ctx.stroke(ring(0.5, 0.5, 0.42), with: .color(tint), style: stroke)
            var rose = Path()
            for k in 0..<8 {
                let a = CGFloat(k) * .pi / 4 - .pi / 2, long = k % 2 == 0, rr: CGFloat = long ? 0.36 : 0.19, w: CGFloat = long ? 0.09 : 0.07
                let tip = pt(0.5 + rr * cos(a), 0.5 + rr * sin(a))
                let l = pt(0.5 + w * cos(a - .pi / 2), 0.5 + w * sin(a - .pi / 2)), r = pt(0.5 + w * cos(a + .pi / 2), 0.5 + w * sin(a + .pi / 2))
                rose.move(to: l); rose.addLine(to: tip); rose.addLine(to: r); rose.closeSubpath()
            }
            ctx.fill(rose, with: .color(tint))
        case 5:
            // map pin between two laurel sprigs
            var pin = Path()
            pin.addEllipse(in: CGRect(x: pt(0.5, 0.40).x - 0.13 * s, y: pt(0.5, 0.40).y - 0.13 * s, width: 0.26 * s, height: 0.26 * s))
            ctx.stroke(pin, with: .color(tint), style: stroke)
            var tip = Path(); tip.move(to: pt(0.40, 0.50)); tip.addLine(to: pt(0.5, 0.72)); tip.addLine(to: pt(0.60, 0.50))
            ctx.stroke(tip, with: .color(tint), style: stroke)
            ctx.fill(ring(0.5, 0.40, 0.045), with: .color(tint))
            for side in [-1.0, 1.0] {
                var arc = Path()
                arc.addArc(center: pt(0.5, 0.5), radius: 0.40 * s, startAngle: .degrees(side < 0 ? 120 : 60), endAngle: .degrees(side < 0 ? 240 : 300), clockwise: side < 0)
                ctx.stroke(arc, with: .color(tint.opacity(0.9)), style: StrokeStyle(lineWidth: lw * 0.8, lineCap: .round))
                for k in 0..<4 {
                    let a = (side < 0 ? 140.0 : 40.0) + Double(k) * (side < 0 ? 32.0 : -32.0)
                    let rad = a * .pi / 180
                    let c = pt(0.5 + 0.40 * cos(rad), 0.5 + 0.40 * sin(rad))
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - 0.045 * s - (side < 0 ? 0.05 * s : -0.005 * s), y: c.y - 0.03 * s, width: 0.09 * s, height: 0.06 * s)), with: .color(tint))
                }
            }
        default:
            let top: CGFloat = level == 7 ? 0.60 : 0.5
            let cy = top, r: CGFloat = level == 7 ? 0.27 : 0.32
            ctx.stroke(ring(0.5, cy, r), with: .color(tint), style: stroke)
            var m = Path(); m.addEllipse(in: CGRect(x: pt(0.5, cy).x - r * 0.45 * s, y: pt(0.5, cy).y - r * s, width: r * 0.9 * s, height: 2 * r * s))
            ctx.stroke(m, with: .color(tint), style: StrokeStyle(lineWidth: lw * 0.7, lineCap: .round))
            var eq = Path(); eq.move(to: pt(0.5 - r, cy)); eq.addLine(to: pt(0.5 + r, cy))
            ctx.stroke(eq, with: .color(tint), style: StrokeStyle(lineWidth: lw * 0.7, lineCap: .round))
            // tilted orbit ring
            var orbit = Path(); orbit.addEllipse(in: CGRect(x: -0.43 * s, y: -0.10 * s, width: 0.86 * s, height: 0.20 * s))
            let o = orbit.applying(CGAffineTransform(rotationAngle: -0.45)).offsetBy(dx: pt(0.5, cy).x, dy: pt(0.5, cy).y)
            ctx.stroke(o, with: .color(tint.opacity(0.85)), style: StrokeStyle(lineWidth: lw * 0.6, lineCap: .round))
            if level == 7 {
                for (x, y, rr) in [(0.5, 0.17, 0.10), (0.30, 0.25, 0.065), (0.70, 0.25, 0.065)] {
                    ctx.fill(star(CGFloat(x), CGFloat(y), CGFloat(rr)), with: .color(foil ? gold : tint))
                }
            }
        }
    }
}
