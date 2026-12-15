import SwiftUI

/// "Support Roampass": four tip strips. Tips unlock nothing.
struct TipJarView: View {
    @Environment(TipJarService.self) private var tips
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(TipLedger.self) private var ledger
    @State private var moment = MarkMoment()
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private static let spacing: CGFloat = 10

    /// Same style as the secondary line of the empty states (`EmptyStateView` message), centred.
    private var intro: some View {
        Text("Roampass is an independent project with no ads and no tracking. If you enjoy it, you can leave a tip. Tips do not unlock any features. As a thank-you you get a Trail Companion badge.")
            .font(Theme.rounded(.subheadline)).foregroundStyle(Theme.slate).multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity)
    }

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                // Large text: the strips keep a fixed height and the screen scrolls.
                ScrollView {
                    VStack(spacing: 16) {
                        intro
                        if tips.outcome == .thanks { thanks } else { content(stripHeight: 130) }
                    }
                    .padding(ScreenTitle.horizontalPadding)
                }
            } else {
                // Default sizes: the strips share the height left under the intro, so nothing scrolls.
                VStack(spacing: 16) {
                    intro
                    if tips.outcome == .thanks { thanks } else {
                        GeometryReader { geo in
                            let h = min(130, max(90, (geo.size.height - 3 * Self.spacing) / 4))
                            ScrollView { content(stripHeight: h) }.scrollBounceBehavior(.basedOnSize)
                        }
                    }
                }
                .padding(ScreenTitle.horizontalPadding)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.canvas)
        // Pinned outside the scroll area, always visible.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Text("Payments are handled by Apple. Roampass never sees your payment details.")
                .font(.footnote).foregroundStyle(Theme.slate).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.vertical, 8)
                .background(Theme.canvas)
        }
        // The first tip earns the Trail Companion badge: the medal card shows here, where the user is.
        .overlay(alignment: .top) { MilestoneBanners(moment: moment) }
        .onChange(of: ledger.tips.count) { old, new in
            if old == 0, new >= 1 {
                moment.announce(award: Award(id: Awards.supporterID, series: .supporter, earnedAt: Date(), progress: .init(current: 1, target: 1)))
            }
        }
        .navigationTitle("Support Roampass").navigationBarTitleDisplayMode(.inline)
        .task { if tips.loadState == .idle || tips.loadState == .unavailable { await tips.loadProducts() } }
        .onDisappear { tips.resetOutcome(); moment.cancel() }
    }

    @ViewBuilder private func content(stripHeight: CGFloat) -> some View {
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
            VStack(spacing: Self.spacing) {
                ForEach(TipJarService.tiers) { tier in button(tier, height: stripHeight) }
                if tips.outcome == .pending {
                    Text("Your tip is waiting for approval. Thank you!").font(.footnote).foregroundStyle(Theme.slate)
                } else if tips.outcome == .failed {
                    Text("The tip could not be completed.").font(.footnote).foregroundStyle(Theme.slate)
                } else if tips.outcome == .unverified {
                    Text("The purchase could not be verified. If you were charged, contact Apple support.")
                        .font(.footnote).foregroundStyle(Theme.slate)
                }
            }
        }
    }

    private func button(_ tier: TipJarService.Tier, height: CGFloat) -> some View {
        let price = tips.products[tier.id]?.displayPrice ?? ""
        return Button { Task { await tips.buy(tier) } } label: {
            TipCard(tier: tier, price: price, purchasing: tips.purchasingID == tier.id, height: height)
        }
        .buttonStyle(TipCardPressStyle())
        .disabled(tips.isPurchasing || tips.products[tier.id] == nil)
        .opacity(tips.isPurchasing && tips.purchasingID != tier.id ? 0.55 : 1)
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

/// Pressed state: a light dim and shrink, none with Reduce Motion for the scale.
private struct TipCardPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
    }
}

/// A tier as a low wide strip (18 pt corners, hairline): the picture anchored left, the plate scrim darkest in the
/// bottom-right corner, and the large price over the tier name in that corner. At accessibility text sizes the text
/// moves under the picture. Decorative picture for VoiceOver.
private struct TipCard: View {
    let tier: TipJarService.Tier
    let price: String
    let purchasing: Bool
    let height: CGFloat
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The four tip pictures, decoded once.
    private static var images: [String: UIImage] = [:]
    private static func image(named name: String) -> UIImage? {
        if let cached = images[name] { return cached }
        guard let url = Bundle.main.url(forResource: name, withExtension: "heic", subdirectory: "PlaceArt/tips"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        images[name] = image
        return image
    }

    private var picture: some View {
        Group {
            if let image = Self.image(named: tier.image) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Theme.line
            }
        }
    }

    private var art: some View {
        // Aspect-filled, anchored left and vertically centred.
        Color.clear.frame(maxWidth: .infinity).frame(height: height)
            .overlay(alignment: .leading) { picture.accessibilityHidden(true) }
            .clipped()
    }

    private var priceText: some View {
        Group {
            if purchasing { ProgressView().tint(scheme == .dark ? Theme.ink : .white) } else { Text(price) }
        }
        .font(Theme.rounded(.title2, weight: .bold))
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 0) {
                    art
                    VStack(alignment: .leading, spacing: 4) {
                        priceText.foregroundStyle(Theme.ink)
                        Text(tier.name).font(Theme.rounded(.callout, weight: .semibold)).foregroundStyle(Theme.slate)
                    }
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Theme.surface)
                }
            } else {
                art
                    .overlay { PlateScrim(trailing: true) }
                    .overlay {
                        VStack(alignment: .trailing, spacing: 2) {
                            priceText.foregroundStyle(scheme.plateTitleColor)
                            Text(tier.name)
                                .font(Theme.rounded(.subheadline, weight: .semibold))
                                .foregroundStyle(scheme == .dark ? Theme.slate : Color.white.opacity(0.92))
                                .lineLimit(2).multilineTextAlignment(.trailing)
                        }
                        .shadow(color: scheme.plateShadow, radius: 3)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                        .padding(12)
                    }
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Theme.line, lineWidth: 1))
        .contentShape(shape)
    }
}
