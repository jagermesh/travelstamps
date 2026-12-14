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

/// Modern Explorer palette. Artwork and stamp inks are fixed so print and screen agree.
enum Theme {
    static let canvas = Color(light: 0xEEF2EC, dark: 0x0A1018)
    static let surface = Color(light: 0xFFFFFF, dark: 0x141D2A)
    static let ink = Color(light: 0x14231A, dark: 0xEEF3FA)
    static let slate = Color(light: 0x52665D, dark: 0x9FAEC4)
    static let line = Color(light: 0xD8E2D7, dark: 0x263449)
    static let accent = Color(light: 0x2B6CB0, dark: 0x8CCBFF)
    static let forest = Color(light: 0x2C6942, dark: 0x6FD0F0)
    static let ocean = Color(light: 0x286A7B, dark: 0x86A8FF)
    static let violet = Color(light: 0x63558B, dark: 0xC2B0FF)
    static let coral = Color(light: 0x9E4946, dark: 0xFF9E9A)
    static let coralText = coral
    static let paper = Color(light: 0xE8EFEB, dark: 0xE8EFEB)
    static let paperInk = Color(light: 0x243F35, dark: 0x243F35)
    static let paperSlate = Color(light: 0x516C60, dark: 0x516C60)
    static let paperLine = Color(light: 0xBACBC0, dark: 0xBACBC0)
    // Standalone passport artwork. These swatches are fixed; PassportPaper selects its tone.
    static let passportCream = Color(light: 0xF3EBD7, dark: 0xF3EBD7)
    static let passportCreamLine = Color(light: 0x998365, dark: 0x998365)
    static let passportCreamInk = Color(light: 0x544733, dark: 0x544733)
    static let passportBlue = Color(light: 0xE1EAF0, dark: 0xE1EAF0)
    static let passportBlueLine = Color(light: 0x768EA4, dark: 0x768EA4)
    static let passportBlueInk = Color(light: 0x334F66, dark: 0x334F66)
    static let passportMidnight = Color(light: 0x263B54, dark: 0x263B54)
    static let passportMidnightLine = Color(light: 0x809EB8, dark: 0x809EB8)
    static let passportMidnightInk = Color(light: 0xCFDFEF, dark: 0xCFDFEF)

    // Visit stamp inks: fixed print swatches on cream and their lighter equivalents on midnight.
    static func visaInk(_ ink: PassportInk, dark: Bool) -> Color {
        let hex: UInt32 = switch (ink, dark) {
        case (.blue, false): 0x284A7C
        case (.blue, true): 0xB5C9E9
        case (.graphite, false): 0x383E43
        case (.graphite, true): 0xD5D6D9
        case (.pine, false): 0x285941
        case (.pine, true): 0xA4CFB2
        case (.violet, false): 0x594474
        case (.violet, true): 0xD1BFE7
        case (.wine, false): 0x72384C
        case (.wine, true): 0xE5AEBB
        case (.ochre, false): 0x795C2A
        case (.ochre, true): 0xE2C890
        }
        return Color(red: Double((hex >> 16) & 255) / 255,
                     green: Double((hex >> 8) & 255) / 255,
                     blue: Double(hex & 255) / 255)
    }

    static let passportCover = Color(light: 0x203A42, dark: 0x203A42)
    static let passportCoverLight = Color(light: 0x34535A, dark: 0x34535A)
    static let passportCoverShade = Color(light: 0x10282F, dark: 0x10282F)
    static let passportCoverEdge = Color(light: 0x15272C, dark: 0x15272C)
    static let passportFoil = Color(light: 0xD1B477, dark: 0xD1B477)
    static let passportFoilLight = Color(light: 0xF0D8A0, dark: 0xF0D8A0)
    static let passportFoilShade = Color(light: 0x735B35, dark: 0x735B35)
    static let onBright = Color(light: 0x14231A, dark: 0x14231A)
    static let snow = Color.white
    static let dieCut = Color.white

    // The print palette is fixed independently of interface appearance.
    static let artSky = Color(light: 0x789D9A, dark: 0x789D9A)
    static let artFog = Color(light: 0xA8C0B5, dark: 0xA8C0B5)
    static let artPine = Color(light: 0x244C46, dark: 0x244C46)
    /// Solid blue for filled chrome (primary buttons, selected chips): white text on it is 8.3:1 in both themes.
    static let actionFill = Color(light: 0x1F4E8C, dark: 0x1F4E8C)
    static let artEvergreen = Color(light: 0x153A34, dark: 0x153A34)
    static let artWater = Color(light: 0x407E80, dark: 0x407E80)
    static let artBlue = Color(light: 0x436D70, dark: 0x436D70)
    static let artNight = Color(light: 0x344553, dark: 0x344553)
    static let artSun = Color(light: 0xF6C977, dark: 0xF6C977)
    static let artStone = Color(light: 0xD1DCD2, dark: 0xD1DCD2)
    static let artMoss = Color(light: 0x77956E, dark: 0x77956E)
    static let artReed = Color(light: 0xADC994, dark: 0xADC994)
    static let artRose = Color(light: 0xCB8A71, dark: 0xCB8A71)
    static let artClay = Color(light: 0xA6665A, dark: 0xA6665A)
    static let artPlum = Color(light: 0x804F57, dark: 0x804F57)
    static let artDusk = Color(light: 0x594752, dark: 0x594752)
    static let artSand = Color(light: 0xE2BC8A, dark: 0xE2BC8A)
    static let artCream = Color(light: 0xF4F0DF, dark: 0xF4F0DF)

    // Group colours (UI only). No red, coral, orange or amber: those mean "problem" and are reserved for `danger`.
    // Muted, dusty tones (saturation <= 65%), like a printed map. Dark mode uses soft light tints (<= 40%).
    static let groupNational = Color(light: 0x355C8C, dark: 0x9DBBDC)   // blue
    static let groupNature = Color(light: 0x2E6764, dark: 0x8CC0BC)     // teal
    static let groupRegional = Color(light: 0x62568A, dark: 0xB8AED8)   // violet
    static let groupLandmark = Color(light: 0x765F2B, dark: 0xDCC285)   // gold / ochre
    private static let fillNational = Color(light: 0x3F6C9E, dark: 0x9DBBDC)
    private static let fillNature = Color(light: 0x3E7B78, dark: 0x8CC0BC)
    private static let fillRegional = Color(light: 0x6E6296, dark: 0xB8AED8)
    private static let fillLandmark = Color(light: 0xA98A3F, dark: 0xDCC285)
    /// Errors and destructive actions only.
    static let danger = coral

    /// Text / tint colour of a group (contrast >= 4.5:1 on canvas, surface and its own 12% tint, light and dark).
    static func color(for kind: PlaceKind) -> Color {
        switch kind {
        case .national: return groupNational
        case .regional: return groupRegional
        case .protected: return groupNature
        case .landmark: return groupLandmark
        }
    }

    /// Solid fill of a group. Pair it with `onFill(for:)`.
    static func fill(for kind: PlaceKind) -> Color {
        switch kind {
        case .national: return fillNational
        case .regional: return fillRegional
        case .protected: return fillNature
        case .landmark: return fillLandmark
        }
    }

    /// Text on `fill(for:)`: white on the dark light-mode fills, dark ink on the gold fill and on all dark-mode fills (>= 5:1).
    static func onFill(for kind: PlaceKind) -> Color {
        kind == .landmark ? Color(light: 0x14231A, dark: 0x0A1018) : Color(light: 0xFFFFFF, dark: 0x0A1018)
    }

    /// Stamps are always shown on passport paper; their inks never change with appearance.
    static func color(for stampInk: StampInk) -> Color {
        switch stampInk {
        case .rust: return Color(light: 0x97433D, dark: 0x97433D)
        case .pine: return Color(light: 0x285C50, dark: 0x285C50)
        case .plum: return Color(light: 0x665078, dark: 0x665078)
        case .sky: return Color(light: 0x405B80, dark: 0x405B80)
        case .ink: return Color(light: 0x344553, dark: 0x344553)
        }
    }

    static func rounded(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, weight: weight)
    }
}

extension Place {
    /// The one type label shown everywhere ("National Park", "State Park", ...); falls back to the group name.
    var typeLabel: String {
        let subtype = self.subtype.replacingOccurrences(of: "_", with: " ").capitalized
        return subtype.isEmpty ? kind.chipTitle : subtype
    }
    /// The one colour of the type label everywhere; one distinct colour per group.
    var typeColor: Color { Theme.color(for: kind) }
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
    /// "Region, Country" for one-line display; just the country when there is no region, and once when they are equal.
    func locationLine(in catalog: Catalog) -> String {
        let country = countryNames(in: catalog)
        let all = allRegions
        guard let first = all.first, !first.isEmpty, !(all.count == 1 && first == country) else { return country }
        return "\(first)\(all.count > 1 ? " +\(all.count - 1)" : ""), \(country)"
    }

    func countryNames(in catalog: Catalog) -> String {
        countryCodes.map { catalog.profile(for: $0)?.name ?? $0 }.joined(separator: ", ")
    }
}

/// Shared empty state: icon (no frame), bold title, secondary text and an optional plain button.
struct EmptyStateView: View {
    let title: String
    var message: String? = nil
    var systemImage: String = "leaf"
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    var body: some View {
        VStack(spacing: 12) {
            VStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 56)).foregroundStyle(Theme.slate)
                    .accessibilityHidden(true)
                Text(title).font(Theme.rounded(.headline, weight: .semibold)).foregroundStyle(Theme.ink)
                if let message { Text(message).font(Theme.rounded(.subheadline)).foregroundStyle(Theme.slate).multilineTextAlignment(.center) }
            }
            .accessibilityElement(children: .combine)
            if let actionTitle, let action {
                Button(actionTitle, action: action).buttonStyle(.bordered).tint(Theme.accent)
            }
        }
        .padding(32).frame(maxWidth: .infinity)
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
