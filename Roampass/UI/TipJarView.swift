import SwiftUI

/// "Support Roampass": four tip buttons. Tips unlock nothing.
struct TipJarView: View {
    @Environment(TipJarService.self) private var tips
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Roampass is an independent project with no ads and no tracking. If you enjoy it, you can leave a tip. Tips do not unlock anything.")
                    .font(.body).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                if tips.outcome == .thanks { thanks } else { content }
            }
            .padding(ScreenTitle.horizontalPadding)
        }
        .background(Theme.canvas)
        .navigationTitle("Support Roampass").navigationBarTitleDisplayMode(.inline)
        .task { if tips.loadState == .idle || tips.loadState == .unavailable { await tips.loadProducts() } }
        .onDisappear { tips.resetOutcome() }
    }

    @ViewBuilder private var content: some View {
        switch tips.loadState {
        case .idle, .loading:
            HStack(spacing: 10) { ProgressView(); Text("Loading tips…").foregroundStyle(Theme.slate) }
                .frame(maxWidth: .infinity, minHeight: PlaceActionMetrics.minHeight)
                .accessibilityElement(children: .combine)
        case .unavailable:
            VStack(spacing: PlaceActionMetrics.spacing) {
                Text("Tips are not available right now").font(Theme.rounded(.headline, weight: .semibold)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                Button { Task { await tips.loadProducts() } } label: {
                    Label("Retry", systemImage: "arrow.clockwise").placeAction(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
        case .loaded:
            VStack(spacing: PlaceActionMetrics.spacing) {
                ForEach(TipJarService.tiers) { tier in button(tier) }
                if tips.outcome == .pending {
                    Text("Your tip is waiting for approval. Thank you!").font(.footnote).foregroundStyle(Theme.slate)
                } else if tips.outcome == .failed {
                    Text("The tip could not be completed. You were not charged.").font(.footnote).foregroundStyle(Theme.slate)
                }
            }
        }
    }

    private func button(_ tier: TipJarService.Tier) -> some View {
        let price = tips.products[tier.id]?.displayPrice ?? ""
        return Button { Task { await tips.buy(tier) } } label: {
            HStack {
                Text(tier.name)
                Spacer(minLength: 8)
                Text(price)
            }
            .placeAction(.secondary)
        }
        .disabled(tips.isPurchasing || tips.products[tier.id] == nil)
        .opacity(tips.isPurchasing ? 0.6 : 1)
        .accessibilityLabel("\(tier.name), \(price)")
    }

    private var thanks: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill").font(.system(size: 56)).foregroundStyle(Theme.accent)
                .symbolEffect(.bounce, options: .nonRepeating, value: reduceMotion ? false : tips.outcome == .thanks)
                .accessibilityHidden(true)
            Text("Thank you!").font(Theme.rounded(.title2, weight: .bold)).foregroundStyle(Theme.ink)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 24)
        .accessibilityElement(children: .combine)
        .onAppear { UIAccessibility.post(notification: .announcement, argument: "Thank you!") }
    }
}
