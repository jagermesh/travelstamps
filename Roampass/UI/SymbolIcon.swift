import SwiftUI

/// Category glyphs that have no SF Symbol. `PlaceGroup.symbol` returns an SF Symbol name for every group except waterfalls and caves,
/// which return `SymbolIcon.waterfall` / `SymbolIcon.cave`; draw any symbol string through `SymbolIcon` and both cases work.
///
/// `SymbolIcon` behaves like `Image(systemName:)`: it is sized by the surrounding `.font(...)` (so `.font(.system(size: 22, weight: .semibold))`
/// works unchanged), takes its colour from `.foregroundStyle`, and its stroke weight follows the size (about the semibold SF Symbol weight).
struct SymbolIcon: View {
    static let waterfall = "glyph.waterfall"
    static let cave = "glyph.cave"

    let name: String
    init(_ name: String) { self.name = name }

    var body: some View {
        if name == Self.waterfall {
            // an invisible symbol gives the glyph the size and baseline of a normal SF Symbol at the current font
            Image(systemName: "square").opacity(0).overlay(WaterfallGlyph().aspectRatio(1, contentMode: .fit).scaleEffect(1.05))
        } else if name == Self.cave {
            Image(systemName: "square").opacity(0).overlay(CaveGlyph().aspectRatio(1, contentMode: .fit).scaleEffect(1.05))
        } else {
            Image(systemName: name)
        }
    }
}

/// A cliff wall with its lip, three falling water lines and a small pool. One colour (the foreground style).
struct WaterfallGlyph: View {
    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            let w = s * 0.085
            Path { p in
                func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
                // cliff: a wall on the left with its lip jutting out over the water
                p.move(to: pt(0.06, 0.80)); p.addLine(to: pt(0.14, 0.14)); p.addLine(to: pt(0.44, 0.14))
                // three streams falling from the lip
                p.move(to: pt(0.54, 0.14)); p.addLine(to: pt(0.54, 0.62))
                p.move(to: pt(0.70, 0.14)); p.addLine(to: pt(0.70, 0.50))
                p.move(to: pt(0.86, 0.14)); p.addLine(to: pt(0.86, 0.62))
                // pool
                p.move(to: pt(0.26, 0.86))
                p.addQuadCurve(to: pt(0.46, 0.86), control: pt(0.36, 0.76))
                p.addQuadCurve(to: pt(0.66, 0.86), control: pt(0.56, 0.96))
                p.addQuadCurve(to: pt(0.90, 0.86), control: pt(0.78, 0.76))
            }
            .stroke(.foreground, style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
            .frame(width: s, height: s)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }
}

/// An arched cave mouth in the rock with three stalactites hanging from the top of the arch and a stalagmite from the floor. Same stroke weight as `WaterfallGlyph`.
struct CaveGlyph: View {
    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            Path { p in
                func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
                // the arch in the rock and the ground line
                p.move(to: pt(0.06, 0.88)); p.addLine(to: pt(0.94, 0.88))
                p.move(to: pt(0.14, 0.88)); p.addLine(to: pt(0.14, 0.44))
                p.addQuadCurve(to: pt(0.50, 0.12), control: pt(0.14, 0.12))
                p.addQuadCurve(to: pt(0.86, 0.44), control: pt(0.86, 0.12))
                p.addLine(to: pt(0.86, 0.88))
                // stalactites
                p.move(to: pt(0.36, 0.22)); p.addLine(to: pt(0.36, 0.40))
                p.move(to: pt(0.50, 0.16)); p.addLine(to: pt(0.50, 0.46))
                p.move(to: pt(0.64, 0.22)); p.addLine(to: pt(0.64, 0.40))
                // a stalagmite rising from the floor
                p.move(to: pt(0.50, 0.88)); p.addLine(to: pt(0.50, 0.74))
            }
            .stroke(.foreground, style: StrokeStyle(lineWidth: s * 0.085, lineCap: .round, lineJoin: .round))
            .frame(width: s, height: s)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }
}
