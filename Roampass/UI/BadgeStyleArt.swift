import SwiftUI
import UIKit

// The selectable badge art (owner decision 2026-12-18; selection logic in Core/BadgeArt.swift, hand-off in Art/badges/README.md).
// Classic is the native renderer (MedalArt, CompletionSeal, OutlineMedal). The three illustrated kits draw a bundled face picture and, in
// code on top of it, the rim (weight from the award level), the series tint, the material of the kit and the exact threshold plaque.
// Every place that shows award art asks `BadgeFaces` for a face and falls back to the Classic renderer when there is none.

private struct BadgeStyleKey: EnvironmentKey { static let defaultValue = BadgeStyle.default }

extension EnvironmentValues {
    /// The user's badge style. Set once at the app root from `AppSettings`; sheets inherit it, an `ImageRenderer` needs it set explicitly.
    var badgeStyle: BadgeStyle {
        get { self[BadgeStyleKey.self] }
        set { self[BadgeStyleKey.self] = newValue }
    }
}

/// The bundled faces: `BadgeArt/<style>/<key>.heic` (built from `Art/badges` by `Scripts/optimize_art.py`) and the registry copy
/// `BadgeArt/styles.json`. Decoded once, cached; a missing or unreadable file simply means "no face" (Classic is drawn).
enum BadgeFaces {
    static let registry: BadgeStyleRegistry = {
        guard let url = Bundle.main.url(forResource: "styles", withExtension: "json", subdirectory: "BadgeArt"),
              let data = try? Data(contentsOf: url) else { return .classicOnly }
        return BadgeStyleRegistry(data: data)
    }()

    private static let cache = NSCache<NSString, UIImage>()

    static func image(_ key: String, style: BadgeStyle) -> UIImage? {
        let name = "\(style.rawValue)/\(key)" as NSString
        if let hit = cache.object(forKey: name) { return hit }
        for ext in ["heic", "png"] {
            if let url = Bundle.main.url(forResource: key, withExtension: ext, subdirectory: "BadgeArt/\(style.rawValue)"),
               let image = UIImage(contentsOfFile: url.path) {
                cache.setObject(image, forKey: name)
                return image
            }
        }
        return nil
    }

    /// The face key to draw for the award, or nil for Classic (style Classic, key not in the registry, or file missing).
    static func face(for award: Award, style: BadgeStyle) -> String? {
        guard let key = BadgeArt.face(for: award, style: style, registry: registry), image(key, style: style) != nil else { return nil }
        return key
    }

    /// Where the picture's disc really sits: the faces are hand-made, so the disc is not exactly centred in its square (up to about 1.5% off)
    /// and its diameter varies from 83% to 99% of the square. Measured once per face from the alpha channel (the bounding box of the
    /// opaque pixels, on a 135 px copy), so the medal can draw every face centred and at one common disc size.
    struct Fit { let dx: CGFloat; let dy: CGFloat; let diameter: CGFloat }
    nonisolated(unsafe) private static var fits: [String: Fit] = [:]

    static func fit(_ key: String, style: BadgeStyle) -> Fit {
        let name = "\(style.rawValue)/\(key)"
        if let hit = fits[name] { return hit }
        var result = Fit(dx: 0, dy: 0, diameter: 1)
        if let cg = image(key, style: style)?.cgImage {
            let n = 135
            var data = [UInt8](repeating: 0, count: n * n * 4)
            if let ctx = CGContext(data: &data, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4, space: CGColorSpaceCreateDeviceRGB(),
                                   bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
                ctx.interpolationQuality = .high
                ctx.draw(cg, in: CGRect(x: 0, y: 0, width: n, height: n))
                var minX = n, maxX = -1, minY = n, maxY = -1
                for y in 0..<n { for x in 0..<n where data[(y * n + x) * 4 + 3] > 128 {
                    minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
                } }
                if maxX > minX, maxY > minY {
                    let f = CGFloat(n)
                    // Bitmap memory is top-down like the picture: a positive dy means the disc sits below the middle.
                    result = Fit(dx: (CGFloat(minX + maxX + 1) / 2 - f / 2) / f, dy: (CGFloat(minY + maxY + 1) / 2 - f / 2) / f,
                                 diameter: CGFloat(max(maxX - minX, maxY - minY) + 1) / f)
                }
            }
        }
        fits[name] = result
        return result
    }

    static func hasFace(_ key: String, style: BadgeStyle) -> Bool {
        style != .classic && registry.asset(key, style: style) != nil && image(key, style: style) != nil
    }
}

/// The bundled Traveler rank emblems: `RankArt/<style>/rank_NN.heic` and the registry copy `RankArt/styles.json` (same rules as `BadgeFaces`).
enum RankFaces {
    static let registry: RankStyleRegistry = {
        guard let url = Bundle.main.url(forResource: "styles", withExtension: "json", subdirectory: "RankArt"),
              let data = try? Data(contentsOf: url) else { return .classicOnly }
        return RankStyleRegistry(data: data)
    }()

    private static let cache = NSCache<NSString, UIImage>()

    /// The illustrated emblem of the level in the style, or nil for the native `RankEmblem` (Classic, not listed, or the file is missing).
    static func image(level: Int, style: BadgeStyle) -> UIImage? {
        guard let key = RankArt.face(level: level, style: style, registry: registry) else { return nil }
        let name = "\(style.rawValue)/\(key)" as NSString
        if let hit = cache.object(forKey: name) { return hit }
        for ext in ["heic", "png"] {
            if let url = Bundle.main.url(forResource: key, withExtension: ext, subdirectory: "RankArt/\(style.rawValue)"),
               let image = UIImage(contentsOfFile: url.path) {
                cache.setObject(image, forKey: name)
                return image
            }
        }
        return nil
    }
}

/// Colours derived from a series tint for the fixed artwork (the pictures do not change with the appearance).
enum BadgeTone {
    private static func light(_ c: Color) -> UIColor { UIColor(c).resolvedColor(with: UITraitCollection(userInterfaceStyle: .light)) }

    /// A strong dark version of the tint, for contours on the ivory faces (Enamel, Postcard).
    static func deep(_ c: Color) -> Color {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        light(c).getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return Color(hue: Double(h), saturation: Double(min(1, s * 1.1 + 0.05)), brightness: Double(min(b, 1) * 0.55))
    }

    /// A clear mid-tone of the tint (lighter and cleaner than `deep`), the fill of an outline on an ivory face.
    static func mid(_ c: Color) -> Color {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        light(c).getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return Color(hue: Double(h), saturation: Double(min(0.85, max(s, 0.35))), brightness: 0.8)
    }

    /// A pale cream version of the tint, for contours on the dark slate face (Field Patch).
    static func pale(_ c: Color) -> Color {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        light(c).getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return Color(hue: Double(h), saturation: Double(s * 0.28), brightness: 0.97)
    }

    /// The dark navy of the number plaque (the light-mode ink, in both appearances).
    static let plaque = Color(uiColor: light(Theme.ink))
    static let neutralDark = Color(uiColor: light(Theme.slate))
}

// MARK: Medal

/// An illustrated medal: the face, then the rim and the plaque. `earned == false` is the muted neutral rendition with a dashed outline.
struct IllustratedBadge: View {
    let key: String
    let style: BadgeStyle
    let earned: Bool
    let tint: Color
    let rim: BadgeRim
    let plaque: String?
    let size: CGFloat
    /// Drawn above the face and below the rim (the collection outline).
    var inlay: AnyView? = nil
    /// The face scale inside the medal; the rest of the diameter is the rim annulus.
    var faceScale: CGFloat? = nil

    var body: some View {
        let isSeal = rim == .goldSeal
        let scale = faceScale ?? (isSeal ? 1 : 0.9)
        ZStack {
            if let image = BadgeFaces.image(key, style: style) {
                // Centred and normalised: the disc of every face lands exactly in the middle of the rim, at the average disc size (93%).
                let fit = BadgeFaces.fit(key, style: style)
                let side = size * scale
                let k = 0.93 / max(0.5, fit.diameter)
                Image(uiImage: image).resizable().interpolation(.high).aspectRatio(1, contentMode: .fit)
                    .frame(width: side, height: side)
                    .scaleEffect(k)
                    .offset(x: -fit.dx * side * k, y: -fit.dy * side * k)
                    .saturation(earned ? 1 : 0).opacity(earned ? 1 : 0.42)
            }
            if let inlay { inlay }
            if earned {
                if !isSeal { BadgeRimView(rim: rim, style: style, tint: tint, size: size) }
            } else {
                Circle().strokeBorder(Theme.line, style: StrokeStyle(lineWidth: max(1.5, size / 28), dash: [max(2, size / 14), max(2, size / 14)]))
            }
            if let plaque { BadgePlaque(text: plaque, size: size, earned: earned) }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The additional rim in the annulus at the edge of the face. Strokes and spacing scale with the medal size.
private struct BadgeRimView: View {
    let rim: BadgeRim
    let style: BadgeStyle
    let tint: Color
    let size: CGFloat

    var body: some View {
        let outer: CGFloat = {
            switch rim {
            case .single: return max(1.6, size * 0.04)
            case .double: return max(2, size * 0.05)
            default: return max(2.4, size * 0.065)
            }
        }()
        let hair = max(0.5, size * 0.008)
        ZStack {
            Circle().strokeBorder(tint, lineWidth: outer)
            switch style {
            case .enamel:
                // Metal edge: a bright outer lip and a dark inner lip.
                Circle().strokeBorder(Color.white.opacity(0.45), lineWidth: hair)
                Circle().inset(by: outer - hair).strokeBorder(Color.black.opacity(0.28), lineWidth: hair)
            case .postcard:
                // Printed border: a paper keyline inside the ink band.
                Circle().inset(by: outer * 0.7).strokeBorder(Color.white.opacity(0.8), lineWidth: hair)
            case .fieldpatch:
                // Embroidery: a dashed stitch along the middle of the band.
                Circle().inset(by: outer / 2)
                    .stroke(Color.white.opacity(0.85), style: StrokeStyle(lineWidth: max(0.7, size * 0.011), lineCap: .round,
                                                                         dash: [max(1.4, size * 0.026), max(1.2, size * 0.02)]))
            case .classic:
                EmptyView()
            }
            if rim != .single {
                let gap = max(1, size * 0.02)
                Circle().inset(by: outer + gap).strokeBorder(tint.opacity(0.78), lineWidth: max(0.8, size * 0.016))
            }
            if rim == .accentedDouble {
                let d = max(2, size * 0.032)
                let r = size / 2 - outer / 2
                ForEach(0..<4, id: \.self) { i in
                    let angle = Double(i) * .pi / 2
                    Circle().fill(Color.white.opacity(0.95)).frame(width: d, height: d)
                        .offset(x: r * CGFloat(cos(angle)), y: r * CGFloat(sin(angle)))
                }
            }
        }
    }
}

/// The short bottom plaque with the exact threshold: bold tabular digits on a calm dark ground, no word or unit.
private struct BadgePlaque: View {
    let text: String
    let size: CGFloat
    let earned: Bool

    var body: some View {
        let font = size * 0.165
        let h = size * 0.23
        let w = max(h * 1.5, CGFloat(text.count) * font * 0.62 + font * 1.1)
        Text(text)
            .font(.system(size: font, weight: .bold, design: .rounded)).monospacedDigit()
            .foregroundStyle(Color.white.opacity(earned ? 1 : 0.9)).lineLimit(1).fixedSize()
            .frame(width: w, height: h)
            .background((earned ? BadgeTone.plaque : Theme.slate.opacity(0.8)), in: RoundedRectangle(cornerRadius: h * 0.32, style: .continuous))
            .offset(y: size / 2 - h / 2 - size * 0.035)
    }
}

// MARK: Seal and outline

/// The gold completion seal in the chosen style (collection and interest headers); Classic draws `CompletionSeal`.
struct BadgeSeal: View {
    let earned: Bool
    let size: CGFloat
    @Environment(\.badgeStyle) private var style

    var body: some View {
        if BadgeFaces.hasFace("completion", style: style) {
            IllustratedBadge(key: "completion", style: style, earned: earned, tint: Theme.accent, rim: .goldSeal, plaque: nil, size: size)
        } else {
            CompletionSeal(earned: earned, size: size)
        }
    }
}

/// A collection item (country, state, territory) in the chosen style: the `collectionBase` face with the outline drawn at about 58% of
/// the diameter, in a strong dark hue on the ivory faces and a pale cream hue on the dark Field Patch face. Classic draws `OutlineMedal`.
struct StyledOutlineMedal: View {
    let shape: OutlineShape?
    let earned: Bool
    let tint: Color
    let size: CGFloat
    @Environment(\.badgeStyle) private var style
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        // A visited item: `collectionBase` with a single rim. An unvisited one: `collectionBaseLocked` (a fine muted edge of its own, so no
        // rim). Classic, or a style without the face (an unvisited item is never drawn on the earned face), draws `OutlineMedal`.
        let faceKey = earned ? "collectionBase" : "collectionBaseLocked"
        if BadgeFaces.hasFace(faceKey, style: style) {
            // Earned: a strong dark hue on the ivory faces, a pale one on the dark Field Patch face. Unvisited: the locked face has a light
            // centre in every kit, so a restrained fixed dark-neutral outline (no tint, no extra rim, no dashed ring).
            let onDark = earned && style == .fieldpatch
            let c = earned ? (onDark ? BadgeTone.pale(tint) : BadgeTone.deep(tint)) : BadgeTone.neutralDark
            // Legibility: a clear mid-tone fill (cream-tinted on the dark patch) against the face, and a strong, slightly thicker contour.
            let fill = earned ? (onDark ? c.opacity(0.6) : BadgeTone.mid(tint).opacity(0.85)) : c.opacity(0.18)
            let stroke = earned ? c : c.opacity(0.8)
            let inner = size * 0.58
            IllustratedBadge(key: faceKey, style: style, earned: true, tint: tint, rim: earned ? .single : .goldSeal,
                             plaque: nil, size: size, inlay: AnyView(figure(shape: shape, fill: fill, stroke: stroke, inner: inner)),
                             // An unvisited item has no rim: its face takes the rim's place, so it is about as wide as a visited one.
                             faceScale: earned ? 0.9 : 1.07)
            // An unvisited item must read as inactive at a glance: desaturated, darkened on a dark page, and see-through.
            .saturation(earned ? 1 : 0)
            .brightness(earned ? 0 : (scheme == .dark ? -0.42 : 0.04))
            .opacity(earned ? 1 : (scheme == .dark ? 0.6 : 0.5))
        } else {
            OutlineMedal(shape: shape, earned: earned, tint: tint, size: size)
        }
    }

    @ViewBuilder private func figure(shape: OutlineShape?, fill: Color, stroke: Color, inner: CGFloat) -> some View {
        if let shape {
            if shape.isTiny {
                let d = inner * 0.5
                ZStack {
                    Circle().fill(fill).frame(width: d, height: d)
                    Circle().strokeBorder(stroke, lineWidth: max(1, size / 40)).frame(width: d * 1.5, height: d * 1.5)
                    Circle().fill(stroke).frame(width: d * 0.28, height: d * 0.28)
                }
            } else {
                OutlineFigure(shape: shape, fill: fill, stroke: stroke, hairline: max(1, size / 45)).frame(width: inner, height: inner)
            }
        } else {
            OutlinePlaceholder(size: size * 0.36)
        }
    }
}
