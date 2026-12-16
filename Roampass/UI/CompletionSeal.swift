import SwiftUI

/// The one gold seal shared by every completion medal (all countries, continents, Curiosity,
/// an interest, and every collection completion). The emblem is a Roampass mark of our own:
/// a compass rose (eight points, a waypoint ring and a hollow centre) on a scalloped
/// passport-stamp rim. It carries no text and no series symbol; the title under the medal
/// says which completion it is.
struct CompletionSeal: View {
    var earned: Bool
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            if earned { foil } else { locked }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var foil: some View {
        let light = Theme.passportFoilLight, mid = Theme.passportFoil, shade = Theme.passportFoilShade
        let hairline = max(0.75, size / 90)
        return ZStack {
            // Scalloped rim with a soft embossed edge.
            ScallopedCircle(count: 24, depth: 0.045)
                .fill(LinearGradient(colors: [light, mid, shade.opacity(0.9)], startPoint: .topLeading, endPoint: .bottomTrailing))
            ScallopedCircle(count: 24, depth: 0.045)
                .stroke(shade.opacity(0.75), lineWidth: hairline)
            // Pressed ring and the inner field.
            Circle().inset(by: size * 0.10).strokeBorder(shade.opacity(0.7), lineWidth: max(1, size / 50))
            Circle().inset(by: size * 0.13)
                .fill(LinearGradient(colors: [mid, light.opacity(0.85)], startPoint: .bottomTrailing, endPoint: .topLeading))
            Circle().inset(by: size * 0.13).strokeBorder(light.opacity(0.8), lineWidth: hairline)
            // Embossed emblem: a highlight below-right and the pressed shade above-left.
            CompassEmblem().fill(light.opacity(0.9)).frame(width: size * 0.56, height: size * 0.56)
                .offset(x: size / 120, y: size / 120)
            CompassEmblem().fill(shade).frame(width: size * 0.56, height: size * 0.56)
        }
    }

    private var locked: some View {
        ZStack {
            Circle().strokeBorder(Theme.line, style: StrokeStyle(lineWidth: max(3, size / 18), dash: [4, 4]))
            CompassEmblem().fill(Theme.slate.opacity(0.32)).frame(width: size * 0.5, height: size * 0.5)
        }
    }
}

/// A circle whose edge is a ring of shallow scallops, like a die-cut seal or stamp edge.
struct ScallopedCircle: Shape {
    var count: Int
    /// Scallop depth as a fraction of the radius.
    var depth: CGFloat

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        var p = Path()
        let steps = count * 24
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2 * .pi
            let r = radius * (1 - depth * (1 - CGFloat(abs(cos(Double(count) * t / 2)))))
            let pt = CGPoint(x: c.x + r * CGFloat(cos(t)), y: c.y + r * CGFloat(sin(t)))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

/// Compass rose with a waypoint ring: four long points, four short ones, a ring, and a
/// hollow centre (even-odd fill). Reads as one solid mark at 24 pt and at 100 pt.
struct CompassEmblem: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let u = min(rect.width, rect.height) / 2
        var p = Path()
        // Cardinal points, then the shorter intercardinal points, as slim kites.
        func point(_ angle: Double, length: CGFloat, half: CGFloat) {
            let a = angle * .pi / 180
            let tip = CGPoint(x: c.x + length * CGFloat(cos(a)), y: c.y + length * CGFloat(sin(a)))
            let b1 = CGPoint(x: c.x + half * CGFloat(cos(a + .pi / 2)), y: c.y + half * CGFloat(sin(a + .pi / 2)))
            let b2 = CGPoint(x: c.x + half * CGFloat(cos(a - .pi / 2)), y: c.y + half * CGFloat(sin(a - .pi / 2)))
            p.move(to: tip); p.addLine(to: b1); p.addLine(to: b2); p.closeSubpath()
        }
        for k in 0..<4 { point(Double(k) * 90 - 90, length: u, half: u * 0.17) }
        for k in 0..<4 { point(Double(k) * 90 - 45, length: u * 0.62, half: u * 0.11) }
        // Waypoint ring around the hub.
        p.addEllipse(in: CGRect(x: c.x - u * 0.40, y: c.y - u * 0.40, width: u * 0.80, height: u * 0.80))
        p.addEllipse(in: CGRect(x: c.x - u * 0.32, y: c.y - u * 0.32, width: u * 0.64, height: u * 0.64))
        // Hollow hub.
        p.addEllipse(in: CGRect(x: c.x - u * 0.14, y: c.y - u * 0.14, width: u * 0.28, height: u * 0.28))
        return p
    }
}

#if DEBUG
#Preview("Completion seal") {
    VStack(spacing: 24) {
        HStack(spacing: 24) {
            CompletionSeal(earned: true, size: 44)
            CompletionSeal(earned: true, size: 80)
            CompletionSeal(earned: false, size: 80)
        }
        CompletionSeal(earned: true, size: 180)
    }
    .padding(30).background(Theme.canvas)
}
#endif
