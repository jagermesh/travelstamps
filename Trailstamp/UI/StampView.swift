import SwiftUI
import UIKit
import CoreText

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

/// Shared frame linework in the original 300 x 300 stamp design space.
private struct StampFrameRings: View {
    let template: StampTemplate
    let color: Color

    var body: some View {
        let box: CGSize = switch template {
        case .doubleRing, .scalloped, .octagon: CGSize(width: 270, height: 270)
        case .oval: CGSize(width: 278, height: 244)
        case .notchedRect, .ticket: CGSize(width: 278, height: 242)
        }
        ZStack {
            StampOutline(template: template)
                .stroke(color, lineWidth: 5)
                .frame(width: box.width, height: box.height)
            StampOutline(template: template, inset: 9)
                .stroke(color, lineWidth: 1.7)
                .frame(width: box.width, height: box.height)
        }
        .accessibilityHidden(true)
    }
}

/// Draws the complete string, measured with the same font and line breaking used to print it.
/// CoreText selects fallback fonts for non-Latin names and inscriptions. No ellipsis or fixed line count.
private struct StampText: View {
    let text: String
    let ink: Color
    let maxSize: CGFloat
    var italic = false

    var body: some View {
        Canvas { context, size in
            guard !text.isEmpty, size.width > 0, size.height > 0 else { return }
            let bounds = CGRect(origin: .zero, size: size)
            let color = UIColor(ink)
            func attributed(_ fontSize: CGFloat) -> NSAttributedString {
                let system = UIFont.systemFont(ofSize: fontSize, weight: .bold)
                var descriptor = system.fontDescriptor.withDesign(.serif) ?? system.fontDescriptor
                if italic, let slanted = descriptor.withSymbolicTraits(descriptor.symbolicTraits.union(.traitItalic)) {
                    descriptor = slanted
                }
                let paragraph = NSMutableParagraphStyle()
                paragraph.alignment = .center
                paragraph.lineBreakMode = .byWordWrapping
                return NSAttributedString(string: text, attributes: [
                    .font: UIFont(descriptor: descriptor, size: fontSize),
                    .foregroundColor: color,
                    .paragraphStyle: paragraph
                ])
            }
            func frame(_ fontSize: CGFloat, height: CGFloat) -> CTFrame {
                let setter = CTFramesetterCreateWithAttributedString(attributed(fontSize))
                let path = CGPath(rect: CGRect(x: 0, y: 0, width: size.width, height: height), transform: nil)
                return CTFramesetterCreateFrame(setter, CFRange(location: 0, length: 0), path, nil)
            }
            // Binary search actual visible text ranges instead of estimating by character count.
            var low: CGFloat = 0.5, high = maxSize
            let length = (text as NSString).length
            for _ in 0..<12 {
                let mid = (low + high) / 2
                let visible = CTFrameGetVisibleStringRange(frame(mid, height: size.height))
                if visible.length == length { low = mid } else { high = mid }
            }
            let setter = CTFramesetterCreateWithAttributedString(attributed(low))
            let measured = CTFramesetterSuggestFrameSizeWithConstraints(
                setter, CFRange(location: 0, length: 0), nil,
                CGSize(width: size.width, height: .greatestFiniteMagnitude), nil)
            let height = min(size.height, ceil(measured.height) + 1)
            let output = frame(low, height: size.height)
            context.withCGContext { cg in
                cg.saveGState()
                cg.clip(to: bounds)
                // CoreText is y-up while SwiftUI's drawing canvas is y-down.
                cg.translateBy(x: 0, y: size.height + (size.height - height) / 2)
                cg.scaleBy(x: 1, y: -1)
                cg.textMatrix = .identity
                CTFrameDraw(output, cg)
                cg.restoreGState()
            }
        }
        .accessibilityHidden(true)
    }
}

/// A standalone frame with caller-supplied ink, rotation and optional content.
/// Custom artwork is laid out in a 156 x 134 safe area of the 300 x 300 design.
struct VisaStampFrame<Content: View>: View {
    let shape: StampTemplate
    let ink: Color
    let angle: Angle
    private let content: Content

    /// Content dimensions in the shared, unrotated 300 x 300 design.
    static var safeTextArea: CGSize { CGSize(width: 156, height: 134) }

    init(shape: StampTemplate, ink: Color, angle: Angle = .zero, @ViewBuilder content: () -> Content) {
        self.shape = shape
        self.ink = ink
        self.angle = angle
        self.content = content()
    }

    /// The first design-kit spelling is retained for callers already using it.
    init(template: StampTemplate, color: Color, angle: Angle = .zero, @ViewBuilder content: () -> Content) {
        self.init(shape: template, ink: color, angle: angle, content: content)
    }

    var body: some View {
        GeometryReader { geometry in
            // Keep the rotated design within the proposed size, even for steep angles.
            let rotatedSide = 300 * (abs(cos(angle.radians)) + abs(sin(angle.radians)))
            let scale = min(geometry.size.width, geometry.size.height) / rotatedSide
            ZStack {
                StampFrameRings(template: shape, color: ink)
                content
                    .foregroundStyle(ink)
                    .frame(width: Self.safeTextArea.width, height: Self.safeTextArea.height)
                    .clipped()
            }
            .frame(width: 300, height: 300)
            .rotationEffect(angle)
            .scaleEffect(scale)
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

typealias StampFrame<Content: View> = VisaStampFrame<Content>

extension VisaStampFrame where Content == EmptyView {
    init(shape: StampTemplate, ink: Color, angle: Angle = .zero) {
        self.init(shape: shape, ink: ink, angle: angle) { EmptyView() }
    }

    init(template: StampTemplate, color: Color, angle: Angle = .zero) {
        self.init(shape: template, ink: color, angle: angle)
    }
}

/// Text-only convenience shares the full-string fitting used by earned stamps.
struct StampFrameLabel: View {
    let text: String
    let color: Color

    var body: some View {
        StampText(text: text, ink: color, maxSize: 30)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
    }
}

extension VisaStampFrame where Content == StampFrameLabel {
    init(shape: StampTemplate, ink: Color, angle: Angle = .zero, text: String) {
        self.init(shape: shape, ink: ink, angle: angle) {
            StampFrameLabel(text: text, color: ink)
        }
    }

    init(template: StampTemplate, color: Color, angle: Angle = .zero, text: String) {
        self.init(shape: template, ink: color, angle: angle, text: text)
    }
}

/// An independently rendered ink stamp. Every template has a central text-safe area.
struct StampView: View {
    let place: Place
    let visit: Visit
    var inkTexture = true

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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let date = visit.visitedAt.map { $0.formatted(.dateTime.day().month(.wide).year()) } ?? "date unknown"
        let inscription = visit.inscription.isEmpty ? "" : ", \(visit.inscription)"
        return "Stamp: \(place.name), visited, \(date)\(inscription)"
    }

    private func artwork(_ spec: StampSpec) -> some View {
        let ink = Theme.color(for: spec.ink)
        return ZStack {
            StampFrameRings(template: spec.template, color: ink)

            // Positions are deliberately independent of the shape's curved/cut corners.
            StampText(text: place.name.uppercased(), ink: ink, maxSize: 23)
                .frame(width: 174, height: 62)
                .position(x: 150, y: 92)
            BiomeGlyph(biome: place.biome, color: ink)
                .frame(width: 40, height: 38)
                .position(x: 150, y: 143)
            StampText(text: dateText, ink: ink, maxSize: 20)
                .frame(width: 170, height: 25)
                .position(x: 150, y: 177)
            StampText(text: place.countryCodes.joined(separator: " · "), ink: ink, maxSize: 13)
                .frame(width: 144, height: 19)
                .position(x: 150, y: 199)
            if !visit.inscription.isEmpty {
                StampText(text: visit.inscription, ink: ink, maxSize: 14, italic: true)
                    .frame(width: 152, height: 25)
                    .position(x: 150, y: 221)
            }
        }
        .frame(width: 300, height: 300)
        .mask {
            if inkTexture { grain } else { Rectangle().fill(.white) }
        }
        .opacity(0.96)
        .rotationEffect(.degrees(spec.rotation))
    }

    /// Fine, deterministic texture is optional for a clean future print render.
    private var grain: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white))
            ctx.blendMode = .destinationOut
            var rng = SeededRandom(place.id, salt: UInt64(truncatingIfNeeded: visit.stampSeed) &+ 11)
            for _ in 0..<450 {
                let r = rng.range(0.4, 1.3)
                let x = rng.range(0, size.width), y = rng.range(0, size.height)
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(.black))
            }
        }
    }
}
