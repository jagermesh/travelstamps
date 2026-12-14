import SwiftUI

/// Stable, process-independent hash for the visual treatment (String.hashValue changes at launch).
func stableHash(_ text: String, salt: UInt64 = 0) -> UInt64 {
    var h: UInt64 = 14695981039346656037 &+ salt &* 1099511628211
    for b in text.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
    return h
}

/// Six muted print-ink families, with lighter values on midnight paper.
enum PassportInk: Int, CaseIterable {
    case blue, graphite, pine, violet, wine, ochre

    static func forCountry(_ countryCode: String) -> Self {
        allCases[Int(stableHash(countryCode.uppercased(), salt: 7) % UInt64(allCases.count))]
    }

    func color(dark: Bool) -> Color {
        Theme.visaInk(self, dark: dark)
    }
}

/// Original line drawings. The string mapper also accepts landscape categories that
/// the current catalog represents with a broader Biome and a more specific subtype.
enum VisaStampSymbol: String, CaseIterable {
    case mountain, coast, forest, desert, lake, river, waterfall, canyon, cave
    case plains, wetland, island, city, historic, monument, glacier, volcano

    static func forBiome(_ biome: String) -> Self {
        Self(rawValue: biome.lowercased()) ?? .plains
    }

    static func forBiome(_ biome: Biome, subtype: String = "") -> Self {
        switch subtype {
        case "river": return .river
        case "waterfall": return .waterfall
        case "island": return .island
        case "skyscraper", "tower": return .city
        default: return forBiome(biome.rawValue)
        }
    }

    /// All coordinates are in a 60 × 44 engraving space, independent of stamp size.
    fileprivate var engraving: Path {
        var p = Path()
        func line(_ points: (CGFloat, CGFloat)...) {
            p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        }
        func ellipse(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
            p.addEllipse(in: CGRect(x: x, y: y, width: w, height: h))
        }
        func wave(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
            p.move(to: CGPoint(x: x, y: y))
            p.addQuadCurve(to: CGPoint(x: x + w / 2, y: y), control: CGPoint(x: x + w / 4, y: y - h))
            p.addQuadCurve(to: CGPoint(x: x + w, y: y), control: CGPoint(x: x + w * 3 / 4, y: y + h))
        }
        func pine(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
            line((x, y), (x, y + 30 * s))
            line((x - 7 * s, y + 12 * s), (x, y), (x + 7 * s, y + 12 * s))
            line((x - 10 * s, y + 20 * s), (x, y + 8 * s), (x + 10 * s, y + 20 * s))
            line((x - 12 * s, y + 26 * s), (x, y + 15 * s), (x + 12 * s, y + 26 * s))
        }
        switch self {
        case .mountain, .glacier:
            line((2, 36), (18, 13), (25, 24), (37, 5), (58, 36), (2, 36))
            line((30, 16), (35, 20), (39, 15), (44, 19))
            if self == .glacier {
                line((13, 36), (21, 27), (27, 31), (34, 24), (43, 36))
                line((22, 32), (24, 36))
                line((35, 31), (39, 36))
            }
        case .coast:
            p.move(to: CGPoint(x: 3, y: 31))
            p.addQuadCurve(to: CGPoint(x: 27, y: 12), control: CGPoint(x: 14, y: 31))
            p.addQuadCurve(to: CGPoint(x: 49, y: 18), control: CGPoint(x: 44, y: 0))
            p.addQuadCurve(to: CGPoint(x: 36, y: 29), control: CGPoint(x: 37, y: 14))
            p.addQuadCurve(to: CGPoint(x: 57, y: 31), control: CGPoint(x: 42, y: 37))
            wave(3, 38, 27, 5); wave(30, 38, 27, 5)
        case .forest:
            pine(30, 3, 1.15); pine(11, 15, 0.75); pine(49, 13, 0.8)
            line((2, 39), (58, 39))
        case .desert:
            ellipse(38, 3, 11, 11)
            p.move(to: CGPoint(x: 2, y: 34))
            p.addQuadCurve(to: CGPoint(x: 35, y: 34), control: CGPoint(x: 16, y: 12))
            p.addQuadCurve(to: CGPoint(x: 58, y: 31), control: CGPoint(x: 46, y: 41))
            p.move(to: CGPoint(x: 2, y: 40))
            p.addQuadCurve(to: CGPoint(x: 30, y: 39), control: CGPoint(x: 15, y: 30))
            p.addQuadCurve(to: CGPoint(x: 58, y: 37), control: CGPoint(x: 43, y: 45))
        case .lake:
            line((3, 24), (20, 7), (33, 22), (44, 12), (57, 24))
            wave(3, 30, 27, 3); wave(30, 30, 27, 3)
            wave(11, 37, 38, 3)
        case .river:
            line((3, 19), (18, 4), (31, 18), (44, 7), (57, 21))
            p.move(to: CGPoint(x: 31, y: 18))
            p.addQuadCurve(to: CGPoint(x: 40, y: 30), control: CGPoint(x: 58, y: 26))
            p.addQuadCurve(to: CGPoint(x: 16, y: 41), control: CGPoint(x: 12, y: 36))
            p.move(to: CGPoint(x: 26, y: 21))
            p.addQuadCurve(to: CGPoint(x: 28, y: 29), control: CGPoint(x: 39, y: 26))
            p.addQuadCurve(to: CGPoint(x: 6, y: 41), control: CGPoint(x: 0, y: 33))
        case .waterfall:
            line((2, 40), (8, 12), (18, 12), (18, 6), (40, 6), (40, 12), (52, 12), (58, 40))
            for x: CGFloat in [22, 30, 38] {
                p.move(to: CGPoint(x: x, y: 10))
                p.addQuadCurve(to: CGPoint(x: x - 3, y: 34), control: CGPoint(x: x + 2, y: 30))
            }
            wave(15, 39, 30, 4)
        case .canyon:
            line((2, 6), (13, 6), (16, 13), (22, 13), (24, 25), (30, 29),
                 (35, 24), (38, 15), (44, 15), (48, 7), (58, 7))
            line((2, 16), (13, 18), (16, 29), (24, 35))
            line((58, 17), (47, 20), (44, 31), (36, 35))
            wave(19, 40, 24, 4)
        case .cave:
            line((3, 39), (8, 20), (16, 7), (29, 3), (43, 8), (53, 18), (58, 39))
            line((13, 39), (16, 24), (24, 15), (34, 13), (44, 24), (48, 39))
            line((24, 15), (29, 25), (33, 14)); line((38, 18), (40, 29), (44, 24))
            line((13, 39), (48, 39))
        case .plains:
            p.move(to: CGPoint(x: 2, y: 30))
            p.addQuadCurve(to: CGPoint(x: 58, y: 30), control: CGPoint(x: 31, y: 11))
            for x: CGFloat in [9, 23, 44, 53] {
                line((x, 39), (x, 27)); line((x - 4, 29), (x, 34), (x + 4, 26))
            }
            for i in 0..<5 {
                let a = Double(i) * 2 * .pi / 5
                ellipse(33 + 4 * cos(a) - 2.3, 14 + 4 * sin(a) - 2.3, 4.6, 4.6)
            }
            line((33, 19), (33, 26))
        case .wetland:
            for x: CGFloat in [12, 25, 43, 50] {
                line((x, 32), (x, 9)); line((x - 7, 17), (x, 28), (x + 6, 19))
            }
            ellipse(9, 4, 6, 10); ellipse(40, 4, 6, 10)
            wave(3, 37, 27, 4); wave(30, 37, 27, 4)
        case .island:
            p.move(to: CGPoint(x: 5, y: 31))
            p.addQuadCurve(to: CGPoint(x: 55, y: 31), control: CGPoint(x: 30, y: 11))
            line((5, 31), (55, 31)); wave(8, 38, 44, 4)
            p.move(to: CGPoint(x: 30, y: 22))
            p.addQuadCurve(to: CGPoint(x: 36, y: 7), control: CGPoint(x: 27, y: 12))
            for x: CGFloat in [19, 28, 45, 53] {
                p.move(to: CGPoint(x: 36, y: 7))
                p.addQuadCurve(to: CGPoint(x: x, y: 12), control: CGPoint(x: (x + 36) / 2, y: -1))
            }
        case .city:
            line((3, 39), (57, 39))
            line((6, 39), (6, 19), (20, 19), (20, 39))
            line((24, 39), (24, 4), (39, 4), (39, 39))
            line((43, 39), (43, 14), (54, 14), (54, 39))
            for y: CGFloat in [10, 16, 22, 28, 34] { line((29, y), (34, y)) }
            for y: CGFloat in [25, 31] { line((10, y), (16, y)); line((46, y), (51, y)) }
        case .historic:
            line((5, 15), (30, 4), (55, 15), (5, 15))
            line((7, 19), (53, 19)); line((7, 34), (53, 34)); line((3, 39), (57, 39))
            for x: CGFloat in [13, 25, 37, 47] { line((x, 20), (x, 33)) }
        case .monument:
            line((5, 39), (55, 39)); line((12, 34), (48, 34), (48, 39), (12, 39), (12, 34))
            line((22, 34), (25, 8), (30, 3), (35, 8), (38, 34))
            line((27, 12), (27, 28))
        case .volcano:
            line((3, 37), (21, 13), (39, 13), (57, 37), (3, 37))
            line((21, 13), (28, 20), (36, 17), (39, 13))
            wave(20, 7, 20, 5)
        }
        return p
    }
}

/// Independent, transparent, round visit stamp. The artwork has fixed typography;
/// only the whole drawing scales. Nominal diameters are 160 pt and 200 pt.
struct VisaStamp: View {
    let placeName: String
    let region: String?
    let country: String
    let date: Date?
    let symbol: VisaStampSymbol
    let ink: PassportInk
    let rotation: Angle
    var size: CGFloat = 160
    var showsSymbolWithDate = true
    var inkTexture = true

    @Environment(\.colorScheme) private var colorScheme

    private let center = CGPoint(x: 80, y: 80)
    private let radius: CGFloat = 63.5
    private let topSpan = 220.0 * Double.pi / 180
    private let bottomSpan = 126.0 * Double.pi / 180

    static let standardSize: CGFloat = 160
    static let largeSize: CGFloat = 200

    static func rotation(for placeID: String, seed: Int) -> Angle {
        let value = stableHash(placeID, salt: UInt64(truncatingIfNeeded: seed))
        // Most impressions are nearly straight; some lean by 8–20 degrees.
        let magnitude = value % 4 == 0 ? 8 + Double((value >> 6) % 13) : Double((value >> 6) % 8)
        return .degrees(value & 1 == 0 ? magnitude : -magnitude)
    }

    private var location: String {
        if let region, !region.isEmpty, region != country { return "\(region), \(country)" }
        return country
    }

    private var dateText: String? {
        guard let date else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMM dd yyyy"
        return formatter.string(from: date).uppercased()
    }

    var body: some View {
        Canvas { context, renderedSize in
            var canvas = context
            let scale = min(renderedSize.width, renderedSize.height) / Self.standardSize
            canvas.scaleBy(x: scale, y: scale)
            // Rotate in the circle itself: unlike a rectangular frame the circle does not
            // grow when turned. A small margin prevents edge clipping with the ink texture.
            canvas.translateBy(x: center.x, y: center.y)
            canvas.rotate(by: rotation)
            canvas.translateBy(x: -center.x, y: -center.y)
            let color = ink.color(dark: colorScheme == .dark)
            canvas.drawLayer { layer in
                drawInk(layer, color: color)
                if inkTexture { wear(&layer) }
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(placeName), \(location), visited, \(dateText ?? "date unknown")")
    }

    private func drawInk(_ ctx: GraphicsContext, color: Color) {
        for (r, width): (CGFloat, CGFloat) in [(77.8, 1.55), (72.6, 0.85)] {
            ctx.stroke(Path(ellipseIn: circle(radius: r)), with: .color(color), lineWidth: width)
        }

        // Optional small accents fit exactly between the two understated rings.
        let variation = stableHash(placeName, salt: 3) % 3
        if variation != 0 {
            for angle in [0.0, .pi] {
                let point = onCircle(angle, radius: 75.2)
                let r: CGFloat = variation == 1 ? 1.15 : 1.4
                if variation == 1 {
                    ctx.fill(Path(ellipseIn: CGRect(x: point.x - r, y: point.y - r, width: r * 2, height: r * 2)), with: .color(color))
                } else {
                    var star = Path()
                    for i in 0..<8 {
                        let theta = CGFloat(i) * .pi / 4
                        let distance = i.isMultiple(of: 2) ? r : r * 0.35
                        let pt = CGPoint(x: point.x + distance * cos(theta), y: point.y + distance * sin(theta))
                        if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
                    }
                    star.closeSubpath()
                    ctx.fill(star, with: .color(color))
                }
            }
        }

        let top = fitName(in: ctx, color: color)
        drawArc(top, in: ctx, upper: true)
        let bottom = fitLocation(in: ctx, color: color)
        drawArc(bottom, in: ctx, upper: false)

        if let dateText {
            let date = Text(verbatim: dateText)
                .font(.system(size: 14.2, weight: .heavy, design: .monospaced))
                .tracking(0.65).foregroundColor(color)
            ctx.draw(date, at: CGPoint(x: 80, y: showsSymbolWithDate ? 73 : 80))
            if showsSymbolWithDate { drawSymbol(in: ctx, color: color, width: 38, y: 102) }
        } else {
            drawSymbol(in: ctx, color: color, width: 66, y: 80)
        }
    }

    private func circle(radius: CGFloat) -> CGRect {
        CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    }

    private func onCircle(_ theta: Double, radius: CGFloat) -> CGPoint {
        CGPoint(x: center.x + radius * cos(theta), y: center.y + radius * sin(theta))
    }

    private struct ArcGlyph {
        let drawing: GraphicsContext.ResolvedText
        let advance: CGFloat
        let isSpace: Bool
    }
    private struct ArcLine {
        let glyphs: [ArcGlyph]
        var width: CGFloat { glyphs.reduce(0) { $0 + $1.advance } }
    }

    /// Measure the actual character advances at the same fixed font size used to draw them.
    /// The ring can accommodate accents and multi-scalar grapheme clusters as a unit.
    private func line(_ string: String, in ctx: GraphicsContext, color: Color, fontSize: CGFloat, upper: Bool) -> ArcLine {
        let weight: Font.Weight = upper ? .bold : .semibold
        let glyphs = string.map { char in
            let text = Text(verbatim: String(char))
                .font(.system(size: fontSize, weight: weight))
                .foregroundColor(color)
            let drawing = ctx.resolve(text)
            let measuredWidth = drawing.measure(in: CGSize(width: 1000, height: 1000)).width
            // Explicit space width prevents the layout engine trimming a lone whitespace glyph.
            let width = char.isWhitespace ? fontSize * 0.28 : measuredWidth
            return ArcGlyph(drawing: drawing, advance: width + fontSize * 0.045, isSpace: char.isWhitespace)
        }
        return ArcLine(glyphs: glyphs)
    }

    private func fit(_ string: String, in ctx: GraphicsContext, color: Color,
                     maxSize: CGFloat, upper: Bool) -> ArcLine? {
        let length = radius * (upper ? topSpan : bottomSpan)
        let largest = line(string, in: ctx, color: color, fontSize: maxSize, upper: upper)
        if largest.width <= length { return largest }
        let smallest = line(string, in: ctx, color: color, fontSize: maxSize * 0.60, upper: upper)
        guard smallest.width <= length else { return nil }
        // Proportional tracking and font metrics scale together; verify the actual result.
        let target = maxSize * length / largest.width
        var low = maxSize * 0.60
        var high = max(low, min(target * 1.015, maxSize))
        var best = smallest
        for _ in 0..<6 {
            let mid = (low + high) / 2
            let candidate = line(string, in: ctx, color: color, fontSize: mid, upper: upper)
            if candidate.width <= length { low = mid; best = candidate } else { high = mid }
        }
        return best
    }

    private func fitName(in ctx: GraphicsContext, color: Color) -> ArcLine {
        let name = normalized(placeName).uppercased()
        func fitted(_ value: String) -> ArcLine? {
            fit(value, in: ctx, color: color, maxSize: 13, upper: true)
        }
        if let full = fitted(name) { return full }
        let compact = [
            ("\\bAND PRESERVE\\b", ""),
            ("\\bMEMORIAL (?:&|AND) MUSEUM\\b", "MEMORIAL"),
            ("\\bAND RECREATION AREA\\b", ""),
            ("\\bHISTORIC SITE\\b", "HIST. SITE"),
            ("\\bNATURE RESERVE\\b", "RESERVE")
        ].reduce(name) { value, replacement in
            value.replacingOccurrences(of: replacement.0, with: replacement.1, options: .regularExpression)
        }
        let shortened = normalized(compact)
        if let shorter = fitted(shortened) { return shorter }
        return fitEllipsis(shortened, in: ctx, color: color, maxSize: 13, upper: true, limit: 34)
    }

    private func fitLocation(in ctx: GraphicsContext, color: Color) -> ArcLine {
        let full = normalized(location)
        if let complete = fit(full, in: ctx, color: color, maxSize: 10.5, upper: false) { return complete }
        let fallback = region.flatMap { $0.isEmpty ? nil : normalized($0) } ?? normalized(country)
        if let regionOnly = fit(fallback, in: ctx, color: color, maxSize: 10.5, upper: false) { return regionOnly }
        return fitEllipsis(fallback, in: ctx, color: color, maxSize: 10.5, upper: false, limit: fallback.count)
    }

    private func normalized(_ string: String) -> String {
        string.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private func fitEllipsis(_ value: String, in ctx: GraphicsContext, color: Color,
                             maxSize: CGFloat, upper: Bool, limit: Int) -> ArcLine {
        var end = max(0, min(value.count, limit) - 1)
        while end > 0 {
            let shortened = String(value.prefix(end)).trimmingCharacters(in: .whitespacesAndNewlines) + "…"
            if let result = fit(shortened, in: ctx, color: color, maxSize: maxSize, upper: upper) { return result }
            end -= 1
        }
        return line("…", in: ctx, color: color, fontSize: maxSize * 0.6, upper: upper)
    }

    private func drawArc(_ text: ArcLine, in ctx: GraphicsContext, upper: Bool) {
        // Upper arc moves clockwise past 12 o'clock; lower arc moves anticlockwise
        // past 6 o'clock. In both cases glyphs read from left to right, never inverted.
        let middle = upper ? -Double.pi / 2 : Double.pi / 2
        let direction = upper ? 1.0 : -1.0
        var advance = -text.width / 2
        for glyph in text.glyphs {
            let theta = middle + direction * Double((advance + glyph.advance / 2) / radius)
            let position = onCircle(theta, radius: radius)
            advance += glyph.advance
            guard !glyph.isSpace else { continue }
            var letter = ctx
            letter.translateBy(x: position.x, y: position.y)
            letter.rotate(by: .radians(theta + direction * .pi / 2))
            letter.draw(glyph.drawing, at: .zero, anchor: .center)
        }
    }

    private func drawSymbol(in ctx: GraphicsContext, color: Color, width: CGFloat, y: CGFloat) {
        var drawing = ctx
        let scale = width / 60
        drawing.translateBy(x: center.x - width / 2, y: y - 22 * scale)
        drawing.scaleBy(x: scale, y: scale)
        drawing.stroke(symbol.engraving, with: .color(color),
                       style: StrokeStyle(lineWidth: 1.65, lineCap: .round, lineJoin: .round))
    }

    /// Remove pinprick-sized flecks from the actual impression, not from its background,
    /// then slightly fade one edge. Both treatments remain deterministic on redrawing.
    private func wear(_ ctx: inout GraphicsContext) {
        var random = stableHash(placeName + "|" + country, salt: 13)
        func unit() -> CGFloat {
            random = random &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat(Double(random >> 32) / Double(UInt32.max))
        }
        var specks = Path()
        for _ in 0..<1700 {
            let x = unit() * 160, y = unit() * 160
            let size = 0.16 + unit() * 0.65
            specks.addEllipse(in: CGRect(x: x, y: y, width: size, height: size * 0.65))
        }
        ctx.blendMode = .destinationOut
        ctx.fill(specks, with: .color(.black.opacity(0.62)))
        ctx.fill(Path(CGRect(x: 0, y: 0, width: 160, height: 160)),
                 with: .linearGradient(Gradient(colors: [.black.opacity(0.24), .black.opacity(0.025)]),
                                       startPoint: CGPoint(x: 0, y: 15), endPoint: CGPoint(x: 160, y: 145)))
    }
}

#if DEBUG
/// Twelve sample impressions, showing the same place names in both paper themes.
/// Dates are illustrative, not actual user visits.
struct VisaStampPreviewSheet: View {
    let tone: PassportPaperTone

    private struct Example {
        let name: String
        let region: String?
        let country: String
        let code: String
        let symbol: VisaStampSymbol
        let tilt: Double
        var undated = false
    }

    private let examples: [Example] = [
        .init(name: "Acadia National Park", region: "Maine", country: "United States", code: "US", symbol: .forest, tilt: -4),
        .init(name: "Banff National Park", region: "Alberta", country: "Canada", code: "CA", symbol: .mountain, tilt: 2),
        .init(name: "Þingvellir", region: "Southern Region", country: "Iceland", code: "IS", symbol: .canyon, tilt: -12),
        .init(name: "Mogao Caves", region: "Gansu", country: "China", code: "CN", symbol: .cave, tilt: 5, undated: true),
        .init(name: "Snowdonia National Park", region: "Wales", country: "United Kingdom", code: "GB", symbol: .lake, tilt: -3),
        .init(name: "Cinque Terre", region: "Liguria", country: "Italy", code: "IT", symbol: .coast, tilt: 17),
        .init(name: "Baaj Nwaavjo I'tah Kukveni – Ancestral Footprints of the Grand Canyon National Monument",
              region: "Arizona", country: "United States", code: "US", symbol: .canyon, tilt: 0),
        .init(name: "Denali National Park and Preserve", region: "Alaska", country: "United States", code: "US", symbol: .glacier, tilt: -8),
        .init(name: "One World Trade Center", region: "New York", country: "United States", code: "US", symbol: .city, tilt: 4),
        .init(name: "Caves and Ice Age Art in the Swabian Jura", region: "Baden-Württemberg", country: "Germany", code: "DE", symbol: .cave, tilt: 0),
        .init(name: "Stari Most", region: "Federation of Bosnia and Herzegovina", country: "Bosnia and Herzegovina",
              code: "BA", symbol: .historic, tilt: -18, undated: true),
        .init(name: "Iguazú Falls", region: "Misiones", country: "Argentina", code: "AR", symbol: .waterfall, tilt: 7)
    ]

    var body: some View {
        let day = Date(timeIntervalSince1970: 1_654_776_000) // JUN 09 2022
        VStack(spacing: 16) {
            VStack(spacing: 4) {
                Text("TRAILSTAMP / VISIT IMPRESSIONS").font(.system(size: 19, weight: .heavy, design: .serif))
                Text(tone == .midnightBlue ? "MIDNIGHT PAPER • 12 STUDIES" : "CREAM PAPER • 12 STUDIES")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.8)
            }
            .foregroundStyle(tone.ink)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(200), spacing: 15), count: 3), spacing: 14) {
                ForEach(examples.indices, id: \.self) { i in
                    let example = examples[i]
                    let size = i < 6 ? VisaStamp.standardSize : VisaStamp.largeSize
                    VStack(spacing: 4) {
                        VisaStamp(placeName: example.name, region: example.region, country: example.country,
                                  date: example.undated ? nil : day, symbol: example.symbol,
                                  ink: .forCountry(example.code), rotation: .degrees(example.tilt), size: size)
                            .frame(width: 200, height: 200)
                        Text("\(Int(size)) PT").font(.system(size: 9, weight: .medium, design: .monospaced))
                            .foregroundStyle(tone.ink.opacity(0.7))
                    }
                }
            }
        }
        .padding(30)
        .background { PassportPaper(tone: tone) }
        .environment(\.colorScheme, tone == .midnightBlue ? .dark : .light)
    }
}

#Preview("Round visit stamps — cream paper", traits: .sizeThatFitsLayout) {
    VisaStampPreviewSheet(tone: .cream)
}

#Preview("Round visit stamps — midnight paper", traits: .sizeThatFitsLayout) {
    VisaStampPreviewSheet(tone: .midnightBlue)
}
#endif
