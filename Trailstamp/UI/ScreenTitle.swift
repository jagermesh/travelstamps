import SwiftUI

/// In-content title for the four root tab screens (their navigation bar is hidden).
/// Every root screen uses `screenHeader`, so position, font and spacing are identical by construction.
struct ScreenTitle: View {
    static let horizontalPadding: CGFloat = 18
    let title: String

    var body: some View {
        Text(title)
            .font(Theme.rounded(.largeTitle, weight: .heavy))
            .foregroundStyle(Theme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Self.horizontalPadding)
        .padding(.top, 8).padding(.bottom, 12)
        .background(Theme.canvas)
    }
}

extension View {
    /// Pins the shared title block above a root screen's scrolling content.
    func screenHeader(_ title: String) -> some View {
        safeAreaInset(edge: .top, spacing: 0) { ScreenTitle(title: title) }
    }
}

/// Lightweight placeholder while a background computation runs.
struct LoadingRow: View {
    var body: some View {
        ProgressView().frame(maxWidth: .infinity).padding(.vertical, 40)
            .accessibilityLabel("Loading")
    }
}

/// Lazy, windowed list of place cards for large result sets: shows a prefix and grows it
/// when the last visible card appears.
struct PagedPlaceGrid: View {
    let places: [Place]
    let visits: [String: Visit]
    let catalog: Catalog
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var limit = Self.pageSize

    private static let pageSize = 30

    private var columnCount: Int { (sizeClass == .regular && dynamicTypeSize < .accessibility1) ? 2 : 1 }

    var body: some View {
        let shown = places.prefix(limit)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16, alignment: .top), count: columnCount),
                  alignment: .leading, spacing: 16) {
            ForEach(shown) { place in
                PlaceCard(place: place, country: place.locationLine(in: catalog), visit: visits[place.id])
                    .onAppear {
                        if place.id == shown.last?.id, limit < places.count { limit += Self.pageSize }
                    }
            }
        }
        .onChange(of: places.first?.id) { _, _ in limit = Self.pageSize }
        .onChange(of: places.count) { _, _ in limit = Self.pageSize }
    }
}
