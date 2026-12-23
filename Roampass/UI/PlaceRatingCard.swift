import SwiftUI

/// The place page's "Roampass rating" card: the place's known scores (worldwide, country, interest group, country + group), one row
/// each. The rows come from `PlaceRatingRows` (Core); nothing is shown when there are none. Design: `support/rps-rows-design.md`.
struct PlaceRatingCard: View {
    let rows: [PlaceRatingRow]

    var body: some View {
        if !rows.isEmpty {
            SectionCard(title: "Roampass rating") {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                        if index > 0 { RatingRowDivider() }
                        PlaceRatingRowView(row: row)
                    }
                }
            }
        }
    }
}

/// A 1 pt hairline inset to the title column, like the Travel story rows.
private struct RatingRowDivider: View {
    @ScaledMetric(relativeTo: .body) private var slot: CGFloat = 28
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        Rectangle().fill(Theme.line).frame(height: 1)
            .padding(.leading, typeSize.isAccessibilitySize ? 0 : min(slot, 40) + 12)
    }
}

struct PlaceRatingRowView: View {
    let row: PlaceRatingRow
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var slotBase: CGFloat = 28

    private var slot: CGFloat { min(slotBase, 40) }

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 12) {
                        icon
                        Spacer(minLength: 8)
                        number
                    }
                    title
                }
                .padding(.vertical, 10)
            } else {
                HStack(spacing: 12) {
                    icon
                    title
                    Spacer(minLength: 8)
                    number
                }
                .frame(minHeight: 44)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.accessibilityLabel)
    }

    private var title: some View {
        Text(row.title).font(Theme.rounded(.body)).foregroundStyle(Theme.ink)
            .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
            .fixedSize(horizontal: false, vertical: true)
            .multilineTextAlignment(.leading)
    }

    private var number: some View {
        Text(row.display).font(Theme.rounded(.title3, weight: .bold).monospacedDigit()).foregroundStyle(Theme.accent)
            .lineLimit(1).minimumScaleFactor(1)
    }

    private var icon: some View {
        RatingRowIcon(kind: row.kind, group: row.group, slot: slot).frame(width: slot, height: slot).accessibilityHidden(true)
    }
}

/// The icon of a rating row: globe, flag, the group's own symbol, or flag + group symbol.
struct RatingRowIcon: View {
    let kind: PlaceRatingRow.Kind
    let group: PlaceGroup?
    var slot: CGFloat = 28

    var body: some View {
        let glyph = slot * 24 / 28
        ZStack {
            switch kind {
            case .worldwide:
                RatingMark(shape: GlobeMark(), color: Theme.accent, size: glyph)
            case .country:
                RatingMark(shape: FlagMark(), color: Theme.ocean, size: glyph)
            case .interest:
                if let group { groupSymbol(group, size: glyph) }
            case .countryInterest:
                ZStack(alignment: .topLeading) {
                    RatingMark(shape: FlagMark(), color: Theme.ocean, size: slot * 0.70)
                    if let group {
                        Circle().fill(Theme.surface).frame(width: slot * 0.70, height: slot * 0.70)
                            .position(x: slot * 0.70, y: slot * 0.70)
                        groupSymbol(group, size: slot * 0.62).position(x: slot * 0.70, y: slot * 0.70)
                    }
                }
                .frame(width: slot, height: slot)
            }
        }
        .frame(width: slot, height: slot)
    }

    private func groupSymbol(_ group: PlaceGroup, size: CGFloat) -> some View {
        SymbolIcon(group.symbol).font(.system(size: size, weight: .semibold)).foregroundStyle(Theme.color(for: group))
    }
}

/// A shape drawn as the enamel look of the glyphs: 16% fill under a round-capped stroke.
private struct RatingMark<S: Shape>: View {
    let shape: S
    let color: Color
    let size: CGFloat
    var body: some View {
        ZStack {
            shape.fill(color.opacity(0.16))
            shape.stroke(color, style: StrokeStyle(lineWidth: 0.085 * size, lineCap: .round, lineJoin: .round))
        }
        .frame(width: size, height: size)
    }
}

/// A plain sphere with one meridian and the equator. Own artwork (code-drawn).
struct GlobeMark: Shape {
    func path(in r: CGRect) -> Path {
        let s = min(r.width, r.height)
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * s, y: r.minY + y * s) }
        var p = Path()
        p.addEllipse(in: CGRect(x: r.minX + 0.08 * s, y: r.minY + 0.08 * s, width: 0.84 * s, height: 0.84 * s))
        p.addEllipse(in: CGRect(x: r.minX + 0.33 * s, y: r.minY + 0.08 * s, width: 0.34 * s, height: 0.84 * s))
        p.move(to: pt(0.08, 0.50)); p.addLine(to: pt(0.92, 0.50))
        return p
    }
}

/// A pennant on a pole (a neutral flag, not a country's). Own artwork (code-drawn).
struct FlagMark: Shape {
    func path(in r: CGRect) -> Path {
        let s = min(r.width, r.height)
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * s, y: r.minY + y * s) }
        var p = Path()
        p.move(to: pt(0.20, 0.08)); p.addLine(to: pt(0.20, 0.92))
        p.move(to: pt(0.20, 0.14))
        p.addCurve(to: pt(0.86, 0.14), control1: pt(0.40, 0.04), control2: pt(0.66, 0.24))
        p.addLine(to: pt(0.86, 0.56))
        p.addCurve(to: pt(0.20, 0.56), control1: pt(0.66, 0.66), control2: pt(0.40, 0.46))
        p.closeSubpath()
        return p
    }
}

#Preview {
    let rows = [
        PlaceRatingRow(kind: .worldwide, country: nil, group: nil, score: 8.6, display: "8.6", title: "Worldwide", accessibilityLabel: "Worldwide rating 8.6 of 10"),
        PlaceRatingRow(kind: .country, country: "DE", group: nil, score: 9.1, display: "9.1", title: "Germany", accessibilityLabel: "Germany rating 9.1 of 10"),
        PlaceRatingRow(kind: .interest, country: nil, group: .waterfalls, score: 8.4, display: "8.4", title: "Waterfalls", accessibilityLabel: "Waterfalls rating 8.4 of 10"),
        PlaceRatingRow(kind: .countryInterest, country: "DE", group: .waterfalls, score: 9.3, display: "9.3", title: "Germany · Waterfalls", accessibilityLabel: "Germany · Waterfalls rating 9.3 of 10"),
    ]
    PlaceRatingCard(rows: rows).padding().background(Theme.canvas)
}
