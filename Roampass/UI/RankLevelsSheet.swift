import SwiftUI

/// The seven traveler levels with the emblem, the name and the points each needs; the current one is highlighted.
struct RankLevelsSheet: View {
    let rank: TravelerRank
    @Environment(\.dismiss) private var dismiss
    /// The same emblem size as the Journey header (`DashboardView.emblemSize`).
    @ScaledMetric(relativeTo: .title3) private var emblemSize: CGFloat = 92

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
                    SectionCard {
                        ForEach(Array(TravelerLevel.allCases.enumerated()), id: \.element) { i, level in
                            if i > 0 { Divider() }
                            row(level)
                        }
                    }
                    Text("Points: 1 per place, +1 for a place you checked in at, 5 per country, 15 per continent.")
                        .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                        .padding(.horizontal, ScreenMetrics.cardPadding)
                }
                .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.vertical, 12)
            }
            .background(Theme.canvas)
            .navigationTitle("Traveler rank").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.large])
        .appearanceChoice()
    }

    private func row(_ level: TravelerLevel) -> some View {
        let current = level == rank.level
        return HStack(spacing: 14) {
            RankEmblem(level: level.index, size: emblemSize)
            VStack(alignment: .leading, spacing: 2) {
                Text(level.name).font(Theme.rounded(.body, weight: current ? .bold : .semibold)).foregroundStyle(Theme.ink)
                Text(level.minimumPoints == 0 ? "From the start" : "\(level.minimumPoints.formatted()) points")
                    .font(.footnote).foregroundStyle(Theme.slate)
            }
            Spacer(minLength: 8)
            if current {
                Text("You are here").font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
                    .multilineTextAlignment(.trailing).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
        // The highlight reaches 10 pt past the content on both sides (into the card's own padding), so the emblem and the label clear
        // its rounded edge while every row keeps the same alignment.
        .padding(.horizontal, 10)
        .background(current ? Theme.accent.opacity(0.08) : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .padding(.horizontal, -10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(level.name), \(level.minimumPoints == 0 ? "from the start" : "\(level.minimumPoints) points")\(current ? ", your level" : "")")
    }
}
