import SwiftUI

/// Describes the future Pro plan. No purchase flow and nothing to buy yet.
struct ProPreviewView: View {

    private static let items: [(ProFeature, String, String, String)] = [
        (.friendFeed, "person.2", "Friend feeds", "See where friends have been, privately."),
        (.printedBook, "book.closed", "Printed passport book", "Your stamps and notes as a real book."),
        (.stickerPrints, "printer", "Sticker prints", "Order your collected stickers as real stickers."),
        (.extraStampThemes, "paintpalette", "Extra stamp themes", "More inks, shapes and lettering for your stamps.")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
                Text("Roampass Pro").font(Theme.rounded(.largeTitle, weight: .bold))
                Text("Roampass stays free. These are the extras we are planning for people who want more.")
                    .font(Theme.rounded(.body)).foregroundStyle(Theme.slate)
                ForEach(Self.items, id: \.0) { feature, icon, title, text in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: icon).font(.title2).foregroundStyle(Theme.accent).frame(width: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(title).font(Theme.rounded(.headline))
                            Text(text).font(Theme.rounded(.subheadline)).foregroundStyle(Theme.slate)
                            Text(Entitlements.isAvailable(feature) ? "Available" : "Coming later")
                                .font(Theme.rounded(.caption)).foregroundStyle(Theme.violet)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                // Nothing is purchasable yet: no subscribe button, only the plain statement.
                Text("Pro is not available yet.").font(Theme.rounded(.subheadline)).foregroundStyle(Theme.slate)
                    .frame(maxWidth: .infinity)
            }
            .foregroundStyle(Theme.ink)
            .padding()
        }
        .background(Theme.canvas)
        .navigationTitle("Roampass Pro")
        .navigationBarTitleDisplayMode(.inline)
    }
}
