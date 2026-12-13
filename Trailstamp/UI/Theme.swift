import SwiftUI
import UIKit

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }
}

/// Palette tokens from docs/art-style.md ("bright travel sticker"). No hex values anywhere else.
enum Theme {
    // Surfaces and text
    static let canvas = Color(light: 0xF4F7FB, dark: 0x0E1726)
    static let surface = Color(light: 0xFFFFFF, dark: 0x17233A)
    static let ink = Color(light: 0x14213D, dark: 0xEAF0FA)
    /// Secondary text (>= 4.5:1 on canvas and surface).
    static let slate = Color(light: 0x52627A, dark: 0xA9B7CC)
    // Vivid accents
    static let forest = Color(light: 0x12A672, dark: 0x2BD18F)
    static let ocean = Color(light: 0x1E90F0, dark: 0x4BA8FF)
    static let violet = Color(light: 0x7C5CFF, dark: 0x9B82FF)
    static let coral = Color(light: 0xFF5D73, dark: 0xFF7A8C)
    static let sun = Color(light: 0xFFC22E, dark: 0xFFD04D)
    static let mint = Color(light: 0x5FE0B7, dark: 0x5FE0B7)
    static let navy = Color(light: 0x1B2B55, dark: 0x9DB4F0)
    /// Distant shapes inside stickers.
    static let fog = Color(light: 0x9FB3D1, dark: 0x6F86AD)
    /// Small coral text (>= 4.5:1).
    static let coralText = Color(light: 0xCC2F49, dark: 0xFF8A9A)
    /// Fixed colors that do not change in dark mode: snow and highlights in stickers, die-cut border,
    /// hero gradient ends (white text on top), text on bright cards.
    static let snow = Color.white
    static let dieCut = Color.white
    static let heroStart = Color(light: 0x1B7FDD, dark: 0x1B7FDD)
    static let heroEnd = Color(light: 0x6A4BF0, dark: 0x6A4BF0)
    static let onBright = Color(light: 0x14213D, dark: 0x14213D)

    static func color(for kind: PlaceKind) -> Color {
        switch kind {
        case .national: return forest
        case .regional: return violet
        case .protected: return ocean
        case .landmark: return coral
        }
    }

    /// Legacy `StampInk` names (rust, pine, plum, sky, ink) map to the new palette.
    static func color(for stampInk: StampInk) -> Color {
        switch stampInk {
        case .rust: return coral
        case .pine: return forest
        case .plum: return violet
        case .sky: return ocean
        case .ink: return navy
        }
    }

    static func rounded(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .rounded, weight: weight)
    }
}

extension PlaceKind {
    var chipTitle: String {
        switch self {
        case .national: return "National"
        case .regional: return "Regional"
        case .protected: return "Nature"
        case .landmark: return "Landmarks"
        }
    }
}

enum Flag {
    static func emoji(_ code: String) -> String {
        let base: UInt32 = 127397
        return String(code.uppercased().unicodeScalars.compactMap { UnicodeScalar(base + $0.value) }.map(Character.init))
    }
}

extension Place {
    func countryNames(in catalog: Catalog) -> String {
        countryCodes.map { catalog.profile(for: $0)?.name ?? $0 }.joined(separator: ", ")
    }
}

/// One large unfilled sticker silhouette and one line of copy.
struct EmptyStateView: View {
    let title: String
    var message: String? = nil
    var systemImage: String = "leaf"
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 56)).foregroundStyle(Theme.slate)
                .padding(28)
                .overlay(Circle().strokeBorder(Theme.slate, style: StrokeStyle(lineWidth: 2, dash: [6, 5])))
                .accessibilityHidden(true)
            Text(title).font(Theme.rounded(.headline, weight: .semibold)).foregroundStyle(Theme.ink)
            if let message { Text(message).font(Theme.rounded(.subheadline)).foregroundStyle(Theme.slate).multilineTextAlignment(.center) }
        }
        .padding(32).frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// Warning shown when visits are not being persisted.
struct PersistenceWarning: View {
    let mode: PersistenceMode
    var body: some View {
        if mode == .memoryOnly {
            Label("Visits will not be saved. The app could not open its storage, so anything you mark is lost when you close it.",
                  systemImage: "exclamationmark.triangle.fill")
                .font(Theme.rounded(.subheadline, weight: .medium)).foregroundStyle(Theme.coralText)
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityElement(children: .combine)
        }
    }
}
