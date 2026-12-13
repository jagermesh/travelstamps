import SwiftUI

private extension StampTemplate {
    var isRound: Bool { self == .doubleRing || self == .scalloped }
}

/// Outline of each template inside a rect. Design space is 300 x 300.
private struct StampOutline: Shape {
    let template: StampTemplate
    var inset: CGFloat = 0

    func path(in full: CGRect) -> Path {
        let r = full.insetBy(dx: inset, dy: inset)
        var p = Path()
        switch template {
        case .doubleRing, .oval:
            p.addEllipse(in: r)
        case .scalloped:
            let c = CGPoint(x: r.midX, y: r.midY), radius = r.width / 2, n = 28.0
            for i in 0...360 {
                let t = Double(i) * .pi / 180
                let rr = radius * (1 - 0.035 * abs(sin(n * t / 2)))
                let pt = CGPoint(x: c.x + rr * cos(t), y: c.y + rr * sin(t))
                i == 0 ? p.move(to: pt) : p.addLine(to: pt)
            }
            p.closeSubpath()
        case .octagon:
            let k = min(r.width, r.height) * 0.29
            p.addLines([CGPoint(x: r.minX + k, y: r.minY), CGPoint(x: r.maxX - k, y: r.minY), CGPoint(x: r.maxX, y: r.minY + k),
                        CGPoint(x: r.maxX, y: r.maxY - k), CGPoint(x: r.maxX - k, y: r.maxY), CGPoint(x: r.minX + k, y: r.maxY),
                        CGPoint(x: r.minX, y: r.maxY - k), CGPoint(x: r.minX, y: r.minY + k)])
            p.closeSubpath()
        case .notchedRect:
            let k: CGFloat = 18
            p.move(to: CGPoint(x: r.minX + k, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - k, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + k), control: CGPoint(x: r.maxX - k, y: r.minY + k))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - k))
            p.addQuadCurve(to: CGPoint(x: r.maxX - k, y: r.maxY), control: CGPoint(x: r.maxX - k, y: r.maxY - k))
            p.addLine(to: CGPoint(x: r.minX + k, y: r.maxY))
            p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - k), control: CGPoint(x: r.minX + k, y: r.maxY - k))
            p.addLine(to: CGPoint(x: r.minX, y: r.minY + k))
            p.addQuadCurve(to: CGPoint(x: r.minX + k, y: r.minY), control: CGPoint(x: r.minX + k, y: r.minY + k))
            p.closeSubpath()
        case .ticket:
            let n: CGFloat = 20
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.midY - n))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.midY + n), control: CGPoint(x: r.maxX - 2 * n, y: r.midY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.midY + n))
            p.addQuadCurve(to: CGPoint(x: r.minX, y: r.midY - n), control: CGPoint(x: r.minX + 2 * n, y: r.midY))
            p.closeSubpath()
        }
        return p
    }
}

/// Characters laid along a circle, centered at the top.
private struct ArcText: View {
    let text: String
    let radius: CGFloat
    var body: some View {
        let chars = Array(text)
        let n = Double(max(chars.count, 1))
        let size = min(22.0, 230 * Double.pi / 180 * Double(radius) / (0.85 * n))
        let step = size * 0.85 / Double(radius) * 180 / .pi
        ZStack {
            ForEach(chars.indices, id: \.self) { i in
                Text(String(chars[i]))
                    .font(.system(size: size, weight: .bold, design: .serif))
                    .frame(height: radius * 2, alignment: .top)
                    .rotationEffect(.degrees((Double(i) - (n - 1) / 2) * step))
            }
        }
        .frame(width: radius * 2, height: radius * 2)
    }
}

/// An ink stamp for a visited place, drawn in code (scales like an image).
struct StampView: View {
    let place: Place
    let visit: Visit

    private var dateText: String {
        visit.visitedAt.map { $0.formatted(.dateTime.day().month(.abbreviated).year()).uppercased() } ?? "VISITED"
    }

    var body: some View {
        let spec = StampSpec.make(placeID: place.id, seed: visit.stampSeed)
        GeometryReader { geo in
            let scale = min(geo.size.width, geo.size.height) / 300
            artwork(spec)
                .frame(width: 300, height: 300)
                .scaleEffect(scale)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        if let d = visit.visitedAt { return "Stamp: \(place.name), visited \(d.formatted(.dateTime.month(.wide).year()))" }
        return "Stamp: \(place.name), visited, date unknown"
    }

    private func artwork(_ spec: StampSpec) -> some View {
        let color = Theme.color(for: spec.ink)
        let name = place.name.uppercased()
        let shortName = name.count > 30 ? String(name.prefix(29)) + "…" : name
        let code = place.countryCodes.joined(separator: " · ")
        let round = spec.template.isRound
        let box = round ? CGRect(x: 10, y: 10, width: 280, height: 280)
                        : (spec.template == .oval ? CGRect(x: 10, y: 50, width: 280, height: 200) : CGRect(x: 15, y: 55, width: 270, height: 190))
        return ZStack {
            StampOutline(template: spec.template).stroke(color, lineWidth: 6).frame(width: box.width, height: box.height)
                .position(x: box.midX, y: box.midY)
            StampOutline(template: spec.template, inset: 13).stroke(color, lineWidth: 2).frame(width: box.width, height: box.height)
                .position(x: box.midX, y: box.midY)
            if round {
                ArcText(text: shortName, radius: 100)
                VStack(spacing: 2) {
                    BiomeGlyph(biome: place.biome, color: color).frame(width: 52, height: 52)
                    Text(dateText).font(.system(size: 17, weight: .bold, design: .serif)).tracking(1.5)
                    Text(code).font(.system(size: 13, weight: .bold, design: .serif)).tracking(2)
                    if !visit.inscription.isEmpty { inscription }
                }
                .offset(y: visit.inscription.isEmpty ? 6 : -2)
            } else {
                VStack(spacing: 4) {
                    Text(shortName)
                        .font(.system(size: 22, weight: .bold, design: .serif)).tracking(1.5)
                        .lineLimit(2).minimumScaleFactor(0.6).multilineTextAlignment(.center)
                    HStack(spacing: 8) {
                        BiomeGlyph(biome: place.biome, color: color).frame(width: 30, height: 30)
                        Text(dateText).font(.system(size: 17, weight: .bold, design: .serif)).tracking(1.5)
                    }
                    Text(code).font(.system(size: 13, weight: .bold, design: .serif)).tracking(2)
                    if !visit.inscription.isEmpty { inscription }
                }
                .frame(width: box.width - 70)
                .position(x: box.midX, y: box.midY)
            }
        }
        .foregroundStyle(color)
        .frame(width: 300, height: 300)
        .mask { grain }
        .opacity(0.85)
        .rotationEffect(.degrees(spec.rotation))
    }

    private var inscription: some View {
        Text(visit.inscription)
            .font(.custom("SnellRoundhand-Bold", size: 20))
            .lineLimit(1).minimumScaleFactor(0.5)
            .frame(width: 170)
    }

    /// Knocks out roughly 6% of the ink with small specks, stable per stamp.
    private var grain: some View {
        let seed = visit.stampSeed
        return Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white))
            ctx.blendMode = .destinationOut
            var rng = SeededRandom(place.id, salt: UInt64(truncatingIfNeeded: seed) &+ 11)
            for _ in 0..<700 {
                let r = rng.range(0.8, 2.4)
                let x = rng.range(0, size.width), y = rng.range(0, size.height)
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(.black))
            }
        }
    }
}
