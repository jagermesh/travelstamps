import SwiftUI

/// In-content title for the four root tab screens (their navigation bar is hidden).
/// Every root screen uses `screenHeader`, so position, font and spacing are identical by construction.
struct ScreenTitle: View {
    static let horizontalPadding: CGFloat = 18
    /// Header padding and the content's top padding: the search field starts `topPadding + 44 + bottomPadding + contentTop` below the safe area.
    static let topPadding: CGFloat = 8
    static let bottomPadding: CGFloat = 12
    static let contentTop: CGFloat = 4
    let title: String
    /// Extra round controls at the right (Explore's check-in and map toggle).
    var trailing: AnyView? = nil
    /// No canvas strip behind the title (a full-screen background shows through).
    var plain = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(title)
                .font(Theme.rounded(.largeTitle, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                // One line (down to 80%) at default sizes so a long title fits beside the buttons; it wraps at accessibility sizes.
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.8)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Self.horizontalPadding)
        .padding(.top, Self.topPadding).padding(.bottom, Self.bottomPadding)
        .background(plain ? Color.clear : Theme.canvas)
    }
}

extension View {
    /// Pins the shared title block above a root screen's scrolling content.
    func screenHeader(_ title: String, trailing: AnyView? = nil, plain: Bool = false) -> some View {
        safeAreaInset(edge: .top, spacing: 0) { ScreenTitle(title: title, trailing: trailing, plain: plain) }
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
    /// Short one-line plates instead of the large cards (Journey's compact mode).
    var compact = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var limit = Self.pageSize

    // The window only ever grows while the list stays the same: a change of the count (a place marked or unmarked) must not shrink
    // it, or the rows under the reader's finger disappear and the scroll jumps. It resets when the first place changes (a new list).
    private static let pageSize = 30

    private var columnCount: Int { (sizeClass == .regular && dynamicTypeSize < .accessibility1) ? 2 : 1 }

    var body: some View {
        let shown = places.prefix(limit)
        if compact {
            LazyVStack(spacing: 12) {
                ForEach(shown) { place in
                    CompactPlaceRow(place: place, visit: visits[place.id], catalog: catalog)
                        .onAppear {
                            if place.id == shown.last?.id, limit < places.count { limit += Self.pageSize; ExploreLog.note("list window grew: \(min(limit, places.count)) of \(places.count) rows") }
                        }
                }
            }
            .onChange(of: places.first?.id) { _, _ in limit = Self.pageSize }
        } else {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16, alignment: .top), count: columnCount),
                  alignment: .leading, spacing: 16) {
            ForEach(shown) { place in
                ListedPlaceCard(place: place, visits: visits, catalog: catalog)
                    .onAppear {
                        if place.id == shown.last?.id, limit < places.count { limit += Self.pageSize; ExploreLog.note("list window grew: \(min(limit, places.count)) of \(places.count) rows") }
                    }
            }
        }
        .onChange(of: places.first?.id) { _, _ in limit = Self.pageSize }
        }
    }
}

// MARK: settings entry

private struct OpenSettingsKey: EnvironmentKey { static let defaultValue: () -> Void = {} }

extension EnvironmentValues {
    /// Switches to the Settings tab (owned by `MainTabs`).
    var openSettings: () -> Void {
        get { self[OpenSettingsKey.self] }
        set { self[OpenSettingsKey.self] = newValue }
    }
}

/// Round blurred 44 pt button used for the corner controls (check-in, map toggle, locate me).
/// With a `title` it becomes a 44 pt capsule (icon + short label) in the same material and outline.
struct CircleIconButton: View {
    let systemImage: String
    let label: String
    var title: String? = nil
    var onMap = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .semibold))
                if let title {
                    Text(title).font(.system(size: 15, weight: .semibold)).lineLimit(1).fixedSize()
                }
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, title == nil ? 0 : 14)
            .frame(minWidth: 44, minHeight: 44, maxHeight: 44)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 0.5))
            .shadow(color: .black.opacity(onMap ? 0.2 : 0), radius: 3, y: 1)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
