import SwiftUI

/// "Open in Maps" on the place page: a menu of the map apps. The chosen link is handed to the system.
/// The caller sets the font and tint.
struct OpenInMapsMenu: View {
    let place: Place

    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let links = MapApp.allCases.compactMap { app in app.url(for: place).map { (app: app, url: $0) } }
        // The 44 pt tap target adds air above and below the text line; pull it back out of the card's layout.
        let line = UIFont.preferredFont(forTextStyle: .subheadline).lineHeight
        let trim = dynamicTypeSize <= .large ? max(0, (44 - line) / 2) : 0
        if !links.isEmpty {
            Menu {
                ForEach(links, id: \.app) { link in
                    Button(link.app.title) { openURL(link.url) }
                }
            } label: {
                Label("Open in Maps", systemImage: "map")
                    // A Menu label does not take the tint by itself (a link does).
                    .foregroundStyle(.tint)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            // Keeps Apple, Google, Waze in this order when the menu opens upwards.
            .menuOrder(.fixed)
            .accessibilityHint("Choose Apple Maps, Google Maps or Waze")
            .padding(.vertical, -trim)
        }
    }
}
