import SwiftUI

/// Rows of `columns` equal cells; a short last row keeps the column positions (leading aligned).
struct RingGrid: Layout {
    let columns: Int
    let spacing: CGFloat

    private func rows(_ count: Int) -> [Range<Int>] {
        stride(from: 0, to: count, by: columns).map { $0..<min($0 + columns, count) }
    }
    private func cellWidth(_ width: CGFloat) -> CGFloat {
        max(0, (width - spacing * CGFloat(columns - 1)) / CGFloat(columns))
    }
    private func heights(_ subviews: Subviews, width: CGFloat) -> [CGFloat] {
        let w = cellWidth(width)
        return rows(subviews.count).map { r in
            r.map { subviews[$0].sizeThatFits(.init(width: w, height: nil)).height }.max() ?? 0
        }
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 300
        let h = heights(subviews, width: width)
        return CGSize(width: width, height: h.reduce(0, +) + spacing * CGFloat(max(0, h.count - 1)))
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let w = cellWidth(bounds.width)
        let h = heights(subviews, width: bounds.width)
        var y = bounds.minY
        for (i, r) in rows(subviews.count).enumerated() {
            var x = bounds.minX
            for idx in r {
                subviews[idx].place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: .init(width: w, height: h[i]))
                x += w + spacing
            }
            y += h[i] + spacing
        }
    }
}

/// One category: an 88 pt progress ring (the size of the badge medals) with the group symbol, its title and "N of M".
struct RingCell: View {
    let progress: GroupProgress
    @ScaledMetric(relativeTo: .body) private var scaledSize: CGFloat = 88
    @ScaledMetric(relativeTo: .body) private var scaledSmall: CGFloat = 56
    /// The welcome tour sample keeps the small ring.
    var small = false
    private var size: CGFloat { small ? min(scaledSmall, 80) : min(scaledSize, 104) }

    /// visited / total, but at least 4% once anything is visited so the arc is visible.
    private var fraction: Double {
        guard progress.total > 0, progress.visited > 0 else { return 0 }
        return min(1, max(0.04, Double(progress.visited) / Double(progress.total)))
    }

    var body: some View {
        let tint = Theme.color(for: progress.group)
        VStack(spacing: 6) {
            ZStack {
                Circle().stroke(Theme.line, lineWidth: 6)
                Circle().trim(from: 0, to: fraction)
                    .stroke(tint, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                SymbolIcon(progress.group.symbol)
                    .font(.system(size: size * 0.34, weight: .semibold)).foregroundStyle(tint)
            }
            .frame(width: size, height: size)
            Text(progress.group.title)
                .font(.footnote.weight(.medium)).foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7).allowsTightening(true)
                .fixedSize(horizontal: false, vertical: true)
            // The count stays on its own line and shrinks instead of wrapping.
            Text("\(progress.visited.formatted()) of \(progress.total.formatted())")
                .font(.caption).foregroundStyle(Theme.slate).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
    }
}

