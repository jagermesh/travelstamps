import SwiftUI

/// One collapsible interest of the Progress tab: its group symbol and colour, "X of N places visited", a thin progress bar and, once
/// "interest.<name>.all" is earned, the small gold seal. Expanded: the earned medals and the locked next one, in ladder order.
struct InterestSection: View {
    let series: AwardSeriesResult
    let interest: Interest
    let visited: Int
    let total: Int
    let columns: [GridItem]
    let isExpanded: Bool
    let setExpanded: (Bool) -> Void

    var body: some View {
        let group = interest.group
        let tint = Theme.color(for: group)
        let progress = total == 0 ? 0 : min(1, Double(visited) / Double(total))
        let done = series.earned.contains { $0.isCompletion }
        VStack(spacing: 0) {
            Color.clear.frame(height: 0).id("interest.\(interest.rawValue)")
            Button { withAnimation(.easeInOut(duration: 0.2)) { setExpanded(!isExpanded) } } label: {
                HStack(spacing: 12) {
                    SymbolIcon(group.symbol).font(.system(size: 18, weight: .semibold)).foregroundStyle(tint)
                        .frame(width: 44, height: 44).background(tint.opacity(0.16), in: Circle())
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(group.title).font(.headline).foregroundStyle(Theme.ink)
                        Text("\(visited) of \(total) places visited").font(.caption).foregroundStyle(Theme.slate).monospacedDigit()
                        ProgressView(value: progress).tint(tint).scaleEffect(x: 1, y: 0.6, anchor: .center)
                    }
                    if done { CompletionSeal(earned: true, size: 28) }
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.slate)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(16).frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(group.title), \(visited) of \(total) places visited, \(isExpanded ? "expanded" : "collapsed")")
            .accessibilityAddTraits(.isButton)
            if isExpanded {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(series.earned + (series.next.map { [$0] } ?? [])) { MedalCell(award: $0) }
                }
                .padding(.horizontal, 16).padding(.bottom, 16)
            }
        }
    }
}
