import SwiftUI

// MARK: - Standalone passport paper and cover

/// Fixed paper swatches. The dark swatch has its own light ink for new compositions.
enum PassportPaperTone: CaseIterable {
    case cream, paleBlue, midnightBlue

    var paper: Color {
        switch self {
        case .cream: Theme.passportCream
        case .paleBlue: Theme.passportBlue
        case .midnightBlue: Theme.passportMidnight
        }
    }

    var ink: Color {
        switch self {
        case .cream: Theme.passportCreamInk
        case .paleBlue: Theme.passportBlueInk
        case .midnightBlue: Theme.passportMidnightInk
        }
    }

    fileprivate var line: Color {
        switch self {
        case .cream: Theme.passportCreamLine
        case .paleBlue: Theme.passportBlueLine
        case .midnightBlue: Theme.passportMidnightLine
        }
    }
}

/// A flexible, decorative paper background without any baked-in text or stamp positions.
/// An explicit tone is useful for print; nil follows light/dark appearance.
struct PassportPaper: View {
    var tone: PassportPaperTone? = nil
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let resolved = tone ?? (colorScheme == .dark ? .midnightBlue : .cream)
        Canvas { context, size in
            let unit = min(size.width, size.height)
            guard unit > 0 else { return }
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(resolved.paper))
            drawWeave(context, size: size, unit: unit, tone: resolved)
            drawEdges(context, size: size, unit: unit, tone: resolved)
            drawWatermark(context, size: size, unit: unit, tone: resolved)
        }
        .accessibilityHidden(true)
    }

    private func drawWeave(_ context: GraphicsContext, size: CGSize, unit: CGFloat, tone: PassportPaperTone) {
        let spacing = unit * 0.040
        let amplitude = unit * 0.018
        let pitch = unit * (tone == .cream ? 0.32 : 0.26)
        let overrun = size.width * 0.16 + amplitude
        let steps = Int(ceil(size.width / (unit * 0.016)))
        let rows = Int(ceil((size.height + overrun * 2) / spacing))
        var weave = Path()
        for direction in [-1.0, 1.0] {
            for row in 0...rows {
                let origin = CGFloat(row) * spacing - overrun
                let phase = CGFloat(row) * 0.44
                for i in 0...steps {
                    let x = CGFloat(i) / CGFloat(steps) * size.width
                    let slope = (x - size.width / 2) * 0.30 * direction
                    let wave = amplitude * sin(x / pitch * 2 * .pi + phase * direction)
                    let point = CGPoint(x: x, y: origin + slope + wave)
                    if i == 0 { weave.move(to: point) } else { weave.addLine(to: point) }
                }
            }
        }
        context.stroke(weave, with: .color(tone.line.opacity(tone == .midnightBlue ? 0.12 : 0.19)),
                       lineWidth: unit * 0.0016)
    }

    /// Interlaced border ribbons echo engraved print without imitating a real document.
    private func drawEdges(_ context: GraphicsContext, size: CGSize, unit: CGFloat, tone: PassportPaperTone) {
        let margin = unit * 0.045
        let inset = unit * 0.065
        let rect = CGRect(origin: .zero, size: size).insetBy(dx: margin, dy: margin)
        let inner = rect.insetBy(dx: unit * 0.010, dy: unit * 0.010)
        let color = tone.line.opacity(tone == .midnightBlue ? 0.28 : 0.42)
        context.stroke(Path(roundedRect: rect, cornerRadius: unit * 0.018), with: .color(color),
                       lineWidth: unit * 0.0018)
        context.stroke(Path(roundedRect: inner, cornerRadius: unit * 0.010), with: .color(color.opacity(0.65)),
                       lineWidth: unit * 0.0012)

        var ribbons = Path()
        let steps = Int(ceil(size.width / (unit * 0.008)))
        let length = size.width - 2 * inset
        for edge in [inset + unit * 0.030, size.height - inset - unit * 0.030] {
            for strand in 0..<9 {
                let phase = CGFloat(strand) * .pi / 4
                for index in 0...steps {
                    let t = CGFloat(index) / CGFloat(steps)
                    let x = inset + t * length
                    let envelope = sin(.pi * t)
                    let y = edge + envelope * unit * 0.017 * sin(x / (unit * 0.19) * 2 * .pi + phase)
                    let point = CGPoint(x: x, y: y)
                    if index == 0 { ribbons.move(to: point) } else { ribbons.addLine(to: point) }
                }
            }
        }
        context.stroke(ribbons, with: .color(color.opacity(0.65)), lineWidth: unit * 0.0013)
    }

    private func drawWatermark(_ context: GraphicsContext, size: CGSize, unit: CGFloat, tone: PassportPaperTone) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = unit * 0.25
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)
        let color = tone.line.opacity(tone == .midnightBlue ? 0.25 : 0.35)
        context.stroke(PassportGlobe().path(in: rect), with: .color(color), lineWidth: unit * 0.0024)
        // Translucent rosette surrounding the globe.
        var rosette = Path()
        for strand in 0..<6 {
            for index in 0...240 {
                let angle = CGFloat(index) / 240 * 2 * .pi
                let phase = CGFloat(strand) / 6 * 2 * .pi
                let r = radius * (1.13 + 0.065 * cos(angle * 16 + phase))
                let point = CGPoint(x: center.x + r * cos(angle), y: center.y + r * sin(angle))
                if index == 0 { rosette.move(to: point) } else { rosette.addLine(to: point) }
            }
            rosette.closeSubpath()
        }
        context.stroke(rosette, with: .color(color.opacity(0.8)), lineWidth: unit * 0.0015)
    }
}

/// Original globe linework shared by the paper watermark and cover emblem.
private struct PassportGlobe: Shape {
    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let ball = CGRect(x: rect.midX - side / 2, y: rect.midY - side / 2, width: side, height: side)
        var p = Path(ellipseIn: ball)
        for width in [0.42, 0.78] {
            let w = side * width
            p.addEllipse(in: CGRect(x: ball.midX - w / 2, y: ball.minY, width: w, height: side))
        }
        p.move(to: CGPoint(x: ball.midX, y: ball.minY))
        p.addLine(to: CGPoint(x: ball.midX, y: ball.maxY))
        for latitude in [-0.60, -0.30, 0, 0.30, 0.60] {
            let halfWidth = side / 2 * sqrt(1 - latitude * latitude)
            let y = ball.midY + latitude * side / 2
            p.move(to: CGPoint(x: ball.midX - halfWidth, y: y))
            p.addQuadCurve(to: CGPoint(x: ball.midX + halfWidth, y: y),
                           control: CGPoint(x: ball.midX, y: y + latitude * side * 0.18))
        }
        return p
    }
}

/// An original closed travel notebook: gold-foil title and compass over a globe.
struct ClosedPassportCover: View {
    var body: some View {
        GeometryReader { geometry in
            let scale = min(geometry.size.width / 300, geometry.size.height / 420)
            artwork
                .frame(width: 300, height: 420)
                .scaleEffect(scale)
                .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
        .aspectRatio(5.0 / 7.0, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Trailstamp passport cover")
    }

    private var artwork: some View {
        ZStack {
            // Back board, page block, then front board: the right and bottom edges remain visible.
            RoundedRectangle(cornerRadius: 16)
                .fill(Theme.passportCoverEdge)
                .frame(width: 282, height: 400)
                .position(x: 155, y: 214)
                .shadow(color: Theme.passportCoverEdge.opacity(0.30), radius: 5, x: 1, y: 3)
            RoundedRectangle(cornerRadius: 13)
                .fill(Theme.passportCreamLine)
                .frame(width: 274, height: 390)
                .position(x: 156, y: 213)
            RoundedRectangle(cornerRadius: 12)
                .fill(Theme.passportCream)
                .frame(width: 269, height: 387)
                .position(x: 156, y: 212)
            front
                .frame(width: 282, height: 400)
                .position(x: 145, y: 205)
        }
    }

    private var front: some View {
        let board = RoundedRectangle(cornerRadius: 15)
        return ZStack {
            board.fill(LinearGradient(colors: [Theme.passportCoverLight, Theme.passportCover, Theme.passportCoverShade],
                                      startPoint: .topLeading, endPoint: .bottomTrailing))
            leatherGrain
                .clipShape(board)
            board.strokeBorder(Theme.passportCoverLight, lineWidth: 1.4)
            board.strokeBorder(Theme.passportCoverShade.opacity(0.85), lineWidth: 3)
                .padding(3)

            // A shallow spine groove has a dark edge and a small reflected highlight.
            Rectangle()
                .fill(Theme.passportCoverShade.opacity(0.9))
                .frame(width: 3, height: 378)
                .position(x: 19, y: 200)
            Rectangle()
                .fill(Theme.passportCoverLight)
                .frame(width: 1, height: 378)
                .position(x: 22, y: 200)

            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Theme.passportFoilShade, lineWidth: 1.6)
                .frame(width: 229, height: 343)
                .position(x: 148, y: 200.8)
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Theme.passportFoil.opacity(0.65), lineWidth: 0.85)
                .frame(width: 229, height: 343)
                .position(x: 148, y: 200)
            RoundedRectangle(cornerRadius: 5)
                .strokeBorder(Theme.passportFoil.opacity(0.38), lineWidth: 0.65)
                .frame(width: 219, height: 333)
                .position(x: 148, y: 200)

            embossedTitle.position(x: 148, y: 99)
            embossedEmblem.frame(width: 146, height: 146).position(x: 148, y: 210)
            HStack(spacing: 7) {
                Rectangle().fill(Theme.passportFoil.opacity(0.65)).frame(width: 34, height: 1)
                Rectangle().fill(Theme.passportFoil).frame(width: 6, height: 6).rotationEffect(.degrees(45))
                Rectangle().fill(Theme.passportFoil.opacity(0.65)).frame(width: 34, height: 1)
            }
            .position(x: 148, y: 323)
        }
    }

    private var embossedTitle: some View {
        let title = Text("TRAILSTAMP")
            .font(.system(size: 25, weight: .medium, design: .serif))
            .tracking(2.4)
            .fixedSize()
        return ZStack {
            title.foregroundStyle(Theme.passportFoilShade).offset(y: 1.3)
            title.foregroundStyle(Theme.passportFoilLight).offset(y: -0.6)
            title.foregroundStyle(LinearGradient(colors: [Theme.passportFoilLight, Theme.passportFoil],
                                                 startPoint: .top, endPoint: .bottom))
        }
    }

    private var embossedEmblem: some View {
        ZStack {
            PassportCompassEmblem().stroke(Theme.passportFoilShade, lineWidth: 2.3).offset(y: 1.1)
            PassportCompassEmblem().stroke(Theme.passportFoilLight, lineWidth: 1.8).offset(y: -0.5)
            PassportCompassEmblem().stroke(Theme.passportFoil, style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
        }
    }

    private var leatherGrain: some View {
        Canvas { context, size in
            var rng = SeededRandom("trailstamp-passport-cover")
            var highlights = Path()
            var shadows = Path()
            for _ in 0..<5400 {
                let x = rng.range(0, size.width)
                let y = rng.range(0, size.height)
                let dx = rng.range(-1.6, 1.6)
                let dy = rng.range(0.3, 1.7)
                let start = CGPoint(x: x, y: y)
                let end = CGPoint(x: x + dx, y: y + dy)
                highlights.move(to: start)
                highlights.addLine(to: end)
                shadows.move(to: CGPoint(x: x + 0.45, y: y + 0.55))
                shadows.addLine(to: CGPoint(x: end.x + 0.45, y: end.y + 0.55))
            }
            context.stroke(highlights, with: .color(Theme.passportCoverLight.opacity(0.34)), lineWidth: 0.6)
            context.stroke(shadows, with: .color(Theme.passportCoverShade.opacity(0.30)), lineWidth: 0.5)
        }
    }
}

private struct PassportCompassEmblem: Shape {
    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let center = CGPoint(x: rect.midX, y: rect.midY)
        func pt(_ radius: CGFloat, _ angle: CGFloat) -> CGPoint {
            CGPoint(x: center.x + radius * side * cos(angle),
                    y: center.y + radius * side * sin(angle))
        }
        func ring(_ fraction: CGFloat) -> CGRect {
            let d = side * fraction
            return CGRect(x: center.x - d / 2, y: center.y - d / 2, width: d, height: d)
        }
        var p = Path(ellipseIn: ring(0.75))
        p.addEllipse(in: ring(0.84))
        p.addPath(PassportGlobe().path(in: ring(0.55)))
        for tick in 0..<32 where tick % 8 != 0 {
            let angle = CGFloat(tick) / 32 * 2 * .pi
            p.move(to: pt(0.375, angle))
            p.addLine(to: pt(tick % 4 == 0 ? 0.345 : 0.36, angle))
        }
        for cardinal in 0..<4 {
            let angle = CGFloat(cardinal) / 4 * 2 * .pi
            p.move(to: pt(0.49, angle))
            p.addLine(to: pt(0.39, angle - 0.14))
            p.addLine(to: pt(0.30, angle))
            p.addLine(to: pt(0.39, angle + 0.14))
            p.closeSubpath()
            p.move(to: pt(0.49, angle))
            p.addLine(to: pt(0.30, angle))
        }
        return p
    }
}

#if DEBUG
#Preview("Passport papers") {
    VStack(spacing: 12) {
        ForEach(PassportPaperTone.allCases, id: \.self) { tone in
            PassportPaper(tone: tone)
                .aspectRatio(1.7, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
    .padding()
    .background(Theme.canvas)
}

#Preview("Closed passport cover") {
    ClosedPassportCover()
        .frame(maxWidth: 300)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.canvas)
}
#endif

#if DEBUG
private struct VisaStampFramePreview: View {
    let tone: PassportPaperTone

    private let examples: [(StampTemplate, String, StampInk, Double)] = [
        (.doubleRing, "Double ring", .pine, -4),
        (.notchedRect, "Notched rectangle", .rust, 3),
        (.oval, "Oval", .sky, -3),
        (.octagon, "Octagon", .plum, 4),
        (.scalloped, "Postal cancel", .ink, 2),
        (.ticket, "Ticket", .pine, -3)
    ]

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(examples.indices, id: \.self) { index in
                let (template, name, ink, rotation) = examples[index]
                VStack(spacing: 4) {
                    VisaStampFrame(shape: template,
                                   ink: tone == .midnightBlue ? tone.ink : Theme.color(for: ink),
                                   angle: .degrees(rotation), text: "VISITED")
                    Text(name).font(.caption).foregroundStyle(tone.ink)
                }
            }
        }
        .padding(25)
        .background { PassportPaper(tone: tone) }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding()
        .background(Theme.canvas)
    }
}

#Preview("Stamp frames — cream paper") {
    VisaStampFramePreview(tone: .cream)
}

#Preview("Stamp frames — midnight paper") {
    VisaStampFramePreview(tone: .midnightBlue)
        .preferredColorScheme(.dark)
}
#endif
