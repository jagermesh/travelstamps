import SwiftUI

// MARK: Geometry model

/// One outline: polygons (each an outer ring plus hole rings) in a 0...quant box normalised to the
/// shape's bounding box, y from the north. `ar` is width / height.
struct OutlineShape: Codable, Sendable, Equatable {
    let ar: Double
    let p: [[[Int]]]
    let tiny: Bool?
    let c: [Double]?

    var isTiny: Bool { tiny ?? false }
}

/// The bundled `outlines.json` (built by `Scripts/build_outlines.py`).
struct OutlineGeometry: Codable, Sendable {
    let version: Int
    let quant: Int
    let countries: [String: OutlineShape]
    let continents: [String: OutlineShape]
    let subdivisions: [String: [String: OutlineShape]]

    /// Decoded once on first use. A missing or malformed file gives nil, never a crash.
    static let shared: OutlineGeometry? = load()

    static func load(bundle: Bundle = .main) -> OutlineGeometry? {
        guard let url = bundle.url(forResource: "outlines", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(OutlineGeometry.self, from: data)
    }

    func country(_ iso2: String) -> OutlineShape? { countries[iso2.uppercased()] }
    func continent(_ name: String) -> OutlineShape? { continents[name] }
    func subdivision(country: String, region: String) -> OutlineShape? { subdivisions[country.uppercased()]?[region] }
}

// MARK: Shape

/// Draws the polygons fitted into the rect, preserving the aspect ratio and centred.
/// Fill it with the even-odd rule (`OutlineShapeView(...).fill(style: FillStyle(eoFill: true))`) so holes show;
/// `OutlineMedal` and `CollectionHeaderOutline` do this for you.
struct OutlineShapeView: Shape {
    let shape: OutlineShape
    var quant: Double = 1000

    func path(in rect: CGRect) -> Path {
        let ar = max(shape.ar, 0.01)
        let w = min(rect.width, rect.height * ar)
        let h = w / ar
        let origin = CGPoint(x: rect.midX - w / 2, y: rect.midY - h / 2)
        var path = Path()
        for polygon in shape.p {
            for ring in polygon where ring.count >= 6 {
                var i = 0
                while i + 1 < ring.count {
                    let pt = CGPoint(x: origin.x + CGFloat(Double(ring[i]) / quant) * w,
                                     y: origin.y + CGFloat(Double(ring[i + 1]) / quant) * h)
                    if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                    i += 2
                }
                path.closeSubpath()
            }
        }
        return path
    }
}

private struct OutlineFigure: View {
    let shape: OutlineShape
    let fill: Color
    let stroke: Color
    let hairline: CGFloat

    var body: some View {
        // Fill plus a same-colour stroke closes hairline seams between merged parts.
        ZStack {
            OutlineShapeView(shape: shape).fill(fill, style: FillStyle(eoFill: true))
            OutlineShapeView(shape: shape).stroke(stroke, style: StrokeStyle(lineWidth: hairline, lineJoin: .round))
        }
    }
}

private struct OutlinePlaceholder: View {
    let size: CGFloat
    var body: some View {
        Image(systemName: "map").font(.system(size: size, weight: .regular)).foregroundStyle(Theme.slate.opacity(0.7))
    }
}

// MARK: Medal

/// Collection medal showing a region's outline. Earned: 16% tint disc, series-colour ring, outline filled with a soft tint
/// and a thin tint stroke. Unvisited: the same outline in a pale neutral with a hairline, no dashed ring.
/// Tiny shapes (islands, microstates) show an enlarged marker dot with a ring instead of an unreadable contour.
struct OutlineMedal: View {
    let shape: OutlineShape?
    let earned: Bool
    let tint: Color
    let size: CGFloat

    var body: some View {
        let inner = size * 0.58
        let hairline = max(0.5, size / 80)
        ZStack {
            if earned {
                Circle().fill(tint.opacity(0.16))
                Circle().strokeBorder(tint, lineWidth: max(2.5, size / 16))
            } else {
                Circle().fill(Theme.line.opacity(0.35))
                Circle().strokeBorder(Theme.line, lineWidth: max(1, size / 40))
            }
            let fill = earned ? tint.opacity(0.42) : Theme.slate.opacity(0.14)
            let stroke = earned ? tint : Theme.slate.opacity(0.45)
            if let shape {
                if shape.isTiny {
                    let d = inner * 0.5
                    Circle().fill(fill).frame(width: d, height: d)
                    Circle().strokeBorder(stroke, lineWidth: max(1, size / 40)).frame(width: d * 1.5, height: d * 1.5)
                    Circle().fill(stroke).frame(width: d * 0.28, height: d * 0.28)
                } else {
                    OutlineFigure(shape: shape, fill: fill, stroke: stroke, hairline: hairline)
                        .frame(width: inner, height: inner)
                }
            } else {
                OutlinePlaceholder(size: size * 0.36)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// MARK: Header

/// Collection header outline (about 44 pt): the outline filled with the tint, stronger as progress (0...1) grows.
struct CollectionHeaderOutline: View {
    let shape: OutlineShape?
    let progress: Double
    let tint: Color
    var size: CGFloat = 44

    var body: some View {
        let strength = 0.25 + 0.75 * min(max(progress, 0), 1)
        ZStack {
            if let shape {
                if shape.isTiny {
                    Circle().fill(tint.opacity(strength)).frame(width: size * 0.4, height: size * 0.4)
                } else {
                    OutlineFigure(shape: shape, fill: tint.opacity(strength), stroke: tint.opacity(strength), hairline: 0.5)
                }
            } else {
                OutlinePlaceholder(size: size * 0.5)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Outline medals") {
    let g = OutlineGeometry.shared
    VStack(spacing: 20) {
        HStack(spacing: 16) {
            OutlineMedal(shape: g?.subdivision(country: "US", region: "Alaska"), earned: true, tint: Theme.collectionUS, size: 44)
            OutlineMedal(shape: g?.country("FR"), earned: false, tint: Theme.collectionEurope, size: 80)
            OutlineMedal(shape: g?.country("AD"), earned: true, tint: Theme.collectionEurope, size: 80)
            OutlineMedal(shape: nil, earned: false, tint: Theme.accent, size: 80)
        }
        OutlineMedal(shape: g?.continent("africa"), earned: true, tint: Theme.collectionAfrica, size: 180)
        CollectionHeaderOutline(shape: g?.continent("europe"), progress: 0.4, tint: Theme.collectionEurope)
    }
    .padding(24).background(Theme.canvas)
}
#endif
