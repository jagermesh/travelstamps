import SwiftUI

/// The hero picture of the place details page. A place with seasonal art shows a swipeable paged gallery that starts at the
/// season of the visit date (or of today for an unvisited place); no auto-advance. One picture (or none) shows as a plain hero.
struct SeasonalHero: View {
    let place: Place
    let visit: Visit?
    @Binding var page: Int

    private var urls: [URL] { BundledPlaceArt.variants(for: place, date: visit?.visitedAt) }

    var body: some View {
        let urls = urls
        if urls.count > 1 {
            TabView(selection: $page) {
                ForEach(Array(urls.enumerated()), id: \.offset) { i, url in
                    PlaceArtwork(place: place, visit: visit, style: .hero, pictureURL: url).tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .interactive))
            .accessibilityLabel("Pictures of \(place.name), \(urls.count) seasons")
            .accessibilityHint("Swipe to see another season")
        } else {
            PlaceArtwork(place: place, visit: visit, style: .hero)
        }
    }
}
