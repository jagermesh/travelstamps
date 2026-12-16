import SwiftUI

/// Map pins drawn once into bitmaps by the caller's cache (`MarkerImages`). Same footprint for the visited marker and the unvisited
/// category marker, so tapping, anchoring and clustering behave the same:
///
///   * normal: 22 pt disc, selected: 28 pt disc; both get a 1.5 pt black 35% outer ring and 6 pt transparent padding (the image is
///     d + 3 + 12 pt square: 37 pt normal, 43 pt selected), exactly the visited marker of `MarkerImages.pin`.
///   * visited: unchanged (`Theme.mapVisited` disc, white 2 pt ring, heavy white check mark).
///   * unvisited with a category symbol: a paper-coloured disc (`Theme.canvas`) with a 2 pt ring and the category glyph (`SymbolIcon`,
///     semibold, 52% of the disc) in the group tint: calm and legible on the muted map. Selected: the disc is filled with the tint,
///     white 2 pt ring, glyph in the paper colour (stronger).
///   * unvisited without a symbol: the plain pin as before (8 pt slate dot, 14 pt slate disc with a white ring when selected).
///
/// No new colours: the tint is the group colour `Theme.color(for: group)`.
enum MapMarkerArt {
    static func disc(_ selected: Bool) -> CGFloat { selected ? 28 : 22 }

    /// The marker as a SwiftUI view (what the contact sheet renders; `image` wraps it).
    @ViewBuilder
    static func view(symbol: String?, visited: Bool, selected: Bool, tint: Color) -> some View {
        let d = disc(selected)
        Group {
            if visited {
                Circle().fill(Theme.mapVisited)
                    .frame(width: d, height: d)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                    .overlay(Image(systemName: "checkmark").font(.system(size: d * 0.45, weight: .heavy)).foregroundStyle(.white))
                    .padding(1.5)
                    .background(Circle().fill(.black.opacity(0.35)))
            } else if let symbol, !symbol.isEmpty {
                Circle().fill(selected ? tint : Theme.canvas)
                    .frame(width: d, height: d)
                    .overlay(Circle().strokeBorder(selected ? Color.white : tint, lineWidth: 2))
                    .overlay(SymbolIcon(symbol).font(.system(size: d * 0.52, weight: .semibold)).foregroundStyle(selected ? Theme.canvas : tint))
                    .padding(1.5)
                    .background(Circle().fill(.black.opacity(0.35)))
            } else if selected {
                Circle().fill(Theme.slate).frame(width: 14, height: 14)
                    .overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: 2))
            } else {
                Circle().fill(Theme.slate).frame(width: 8, height: 8)
            }
        }
        .padding(6)
    }

    #if canImport(UIKit)
    /// The marker bitmap at the screen scale. The CALLER caches it, keyed on symbol + visited + selected + scheme (tint follows the symbol's group).
    /// `symbol` is `PlaceGroup.symbol` (nil for a place without a category: the plain pin).
    @MainActor
    static func image(symbol: String?, visited: Bool, selected: Bool, scheme: ColorScheme, tint: Color) -> UIImage {
        let renderer = ImageRenderer(content: view(symbol: symbol, visited: visited, selected: selected, tint: tint).environment(\.colorScheme, scheme))
        renderer.scale = UIScreen.main.scale
        return renderer.uiImage ?? UIImage()
    }
    #endif
}
