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
    static let canvas = Color(light: 0xEEF2F8, dark: 0x0A1018)
    static let surface = Color(light: 0xFFFFFF, dark: 0x141D2A)
    static let ink = Color(light: 0x0E1B33, dark: 0xEEF3FA)
    static let slate = Color(light: 0x4B5C73, dark: 0x9FAEC4)
    static let line = Color(light: 0xD6DEEA, dark: 0x263449)
    static let accent = Color(light: 0x2B6CB0, dark: 0x8CCBFF)
    /// Fill of a prominent button: the same solid mid blue in both appearances (white text on it is 5.4:1), unlike the pale dark-mode `accent`.
    static let buttonBlue = Color(light: 0x2B6CB0, dark: 0x2B6CB0)
    static let forest = Color(light: 0x2B6CB0, dark: 0x6FD0F0)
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

    /// Icon accent families for round visit stamps: calm vintage inks, no red, coral or amber.
    /// Light values sit on cream paper (contrast 5.2:1 or better), dark values on midnight paper.
    static func visaAccent(_ accent: VisaStampAccent, dark: Bool) -> Color {
        let hex: UInt32 = switch (accent, dark) {
        case (.moss, false): 0x3A6B2C
        case (.moss, true): 0xA9D08F
        case (.olive, false): 0x6B6128
        case (.olive, true): 0xD2C98C
        case (.slate, false): 0x4A6078
        case (.slate, true): 0xB4C7DB
        case (.teal, false): 0x1F6B73
        case (.teal, true): 0x91D0D4
        case (.indigo, false): 0x34417F
        case (.indigo, true): 0xB3BDEC
        case (.plum, false): 0x6A4377
        case (.plum, true): 0xD6B8E4
        case (.umber, false): 0x6A5236
        case (.umber, true): 0xD8BE9C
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
    /// Muted red fill for removal confirmations (white text on it).
    static let dangerFill = Color(red: 0.69, green: 0.23, blue: 0.23)  // #B03B3B
    /// Visited markers on the map and the legend swatch: bright blue in both appearances for contrast on the dark map.
    static let mapVisited = Color(red: 0.353, green: 0.690, blue: 1.0)  // #5AB0FF
    /// Map card scrim under its text: near-white in light mode, dark navy in dark mode.
    static let cardScrim = Color(light: 0xF5F8FC, dark: 0x0A0F1A)
    /// Darkening laid over the frosted material of the "Mark as visited" chip in light mode, so its white label
    /// stays legible on pale art; clear in dark mode.
    static let chipScrim = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? .clear : UIColor(red: 0.04, green: 0.08, blue: 0.16, alpha: 0.5) })
    /// Milestone banner: surface, accent ring and the two icon tints.
    static let bannerSurface = Color(red: 0.07, green: 0.11, blue: 0.19)
    static let bannerBlue = Color(red: 0.55, green: 0.80, blue: 1.0)
    static let bannerGold = Color(red: 0.93, green: 0.78, blue: 0.35)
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
    static let groupNature = Color(light: 0x2F7391, dark: 0x8EC3DB)     // steel blue
    static let groupRegional = Color(light: 0x62568A, dark: 0xB8AED8)   // violet
    static let groupLandmark = Color(light: 0x7A6A55, dark: 0xD2C3A8)   // stone
    static let groupWorldHeritage = Color(light: 0x4C5BAE, dark: 0xA9B4F0) // indigo
    static let groupHistoric = Color(light: 0x84507F, dark: 0xD3A6CE)   // mauve
    private static let fillNational = Color(light: 0x3F6C9E, dark: 0x9DBBDC)
    private static let fillNature = Color(light: 0x3E86A6, dark: 0x8EC3DB)
    private static let fillRegional = Color(light: 0x6E6296, dark: 0xB8AED8)
    private static let fillLandmark = Color(light: 0x8C7B65, dark: 0xD2C3A8)
    // Interest groups (UI only): blue, violet, cyan and slate families; no green, amber or red.
    static let groupLighthouses = Color(light: 0x2C5F9E, dark: 0x8FB6E8)
    static let groupCastles = Color(light: 0x6B4F9A, dark: 0xC1A9E6)
    static let groupMountains = Color(light: 0x3A6E86, dark: 0x9CCADF)
    static let groupDive = Color(light: 0x2A7A8C, dark: 0x86D0DE)
    static let groupCaves = Color(light: 0x56637A, dark: 0xB7C3D6)
    static let groupCapitals = Color(light: 0x84489A, dark: 0xD9A6EA)
    static let groupCities = Color(light: 0x3F5F8F, dark: 0xA3BCE0)
    static let groupBeaches = Color(light: 0x978455, dark: 0xE0D199)
    static let groupSki = Color(light: 0x5B7FA6, dark: 0xB5CDE6)
    static let groupSacred = Color(light: 0x8E6470, dark: 0xDDB8C2)
    static let groupAirports = Color(light: 0x4A6572, dark: 0xAFC4CF)
    static let groupEntertainment = Color(light: 0x6C5BA8, dark: 0xC4BBF0)
    static let groupZoos = Color(light: 0x7E6A5A, dark: 0xD0BFAF)
    static let groupFilmLocations = Color(light: 0x4A4F72, dark: 0xB8BDDB)   // film-noir graphite violet-blue
    // Award series tints (reuse the existing tokens: blue family, cyan, violet; firsts use their group colour).
    static let awardPlaces = accent
    static let awardCountries = groupNature
    static let awardContinents = groupRegional

    // Collection outline medals: one calm tint per collection (no red, orange or green).
    static let collectionUS = Color(light: 0x4F73A6, dark: 0x9DB9DE)            // faded denim
    static let collectionCanada = Color(light: 0x8C5E6E, dark: 0xE0B9C6)        // dusty rose
    static let collectionAustralia = Color(light: 0x8A7440, dark: 0xDCC98F)     // sand gold
    static let collectionEurope = Color(light: 0x3F4F94, dark: 0xB0BAEA)        // indigo
    static let collectionAsia = Color(light: 0x7A4F8C, dark: 0xD6B6E4)          // plum
    static let collectionAfrica = Color(light: 0x7C6445, dark: 0xDBC3A0)        // umber
    static let collectionNorthAmerica = Color(light: 0x2F6F7E, dark: 0x8FCAD6)  // teal
    static let collectionSouthAmerica = Color(light: 0x756F5E, dark: 0xD0CBB8)  // stone
    static let collectionOceania = Color(light: 0x6C5BA8, dark: 0xC4BBF0)       // periwinkle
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

    /// Tint of a `PlaceGroup` (the six group colours).
    static func color(for group: PlaceGroup) -> Color {
        switch group {
        case .nationalParks: return groupNational
        case .stateAndRegionalParks: return groupRegional
        case .natureReserves: return groupNature
        case .historicSites: return groupHistoric
        case .landmarks: return groupLandmark
        case .lighthouses: return groupLighthouses
        case .castles: return groupCastles
        case .mountains: return groupMountains
        case .diveSites: return groupDive
        case .caves: return groupCaves
        case .capitals: return groupCapitals
        case .cities: return groupCities
        case .beaches: return groupBeaches
        case .skiResorts: return groupSki
        case .sacredPlaces: return groupSacred
        case .airports: return groupAirports
        case .entertainmentParks: return groupEntertainment
        case .zoosAndGardens: return groupZoos
        case .museums: return groupHistoric   // existing mauve token, no new colour
        case .unesco: return groupWorldHeritage   // the former World Heritage indigo
        case .filmLocations: return groupFilmLocations
        case .waterfalls: return groupMountains   // existing steel blue-cyan token, differs from Lakes
        case .lakes: return groupLighthouses   // existing deep blue token, distinct from the Cities ocean teal
        case .regionalCities: return ocean   // existing teal-blue token: no new colour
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
        Color(light: 0xFFFFFF, dark: 0x0A1018)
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
    var typeColor: Color { Theme.color(for: group) }
}

extension GroupProgress {
    /// The single rule for showing a category plate (Explore) or ring (Awards > Progress): the group must hold more than
    /// one place in the current scope (`total` is the membership count the plate already uses). A group with one place or
    /// none is left out, even if visited; the visit stays in badges, Activity and Passport.
    var isListed: Bool { total > 1 }
}

extension PlaceGroup {
    /// Short title (rings, chips, rows).
    var title: String {
        switch self {
        case .nationalParks: return "National parks"
        case .stateAndRegionalParks: return "State and regional"
        case .natureReserves: return "Nature reserves"
        case .historicSites: return "Historic sites"
        case .landmarks: return "Landmarks"
        case .lighthouses: return "Lighthouses"
        case .castles: return "Castles"
        case .mountains: return "Mountains"
        case .diveSites: return "Dive sites"
        case .caves: return "Caves"
        case .capitals: return "Capitals"
        case .cities: return "Iconic cities"
        case .beaches: return "Beaches"
        case .skiResorts: return "Ski resorts"
        case .sacredPlaces: return "Sacred places"
        case .airports: return "Airports"
        case .entertainmentParks: return "Entertainment parks"
        case .zoosAndGardens: return "Zoos and gardens"
        case .museums: return "Museums"
        case .lakes: return "Lakes"
        case .waterfalls: return "Waterfalls"
        case .unesco: return "UNESCO World Heritage"
        case .filmLocations: return "Film locations"
        case .regionalCities: return "Cities"
        }
    }
    /// A short plain note shown under the group's row in Settings (only the optional layers have one).
    var footnote: String? {
        switch self {
        case .nationalParks: return "Parks run by national governments"
        case .stateAndRegionalParks: return "State, provincial and regional parks"
        case .natureReserves: return "Nature reserves and protected areas"
        case .historicSites: return "Historic sites, towns and ruins"
        case .landmarks: return "Monuments and other well-known sights"
        case .lighthouses: return "Notable lighthouses"
        case .castles: return "Castles and fortresses"
        case .mountains: return "Peaks and volcanoes"
        case .diveSites: return "Well known places to scuba dive"
        case .caves: return "Show caves and cave systems"
        case .capitals: return "National capital cities"
        case .cities: return "Famous cities of the world"
        case .beaches: return "Famous beaches and coastlines"
        case .skiResorts: return "Major ski areas and resorts"
        case .sacredPlaces: return "Religious and pilgrimage sites"
        case .airports: return "Major airports around the world"
        case .entertainmentParks: return "Theme parks and amusement parks"
        case .zoosAndGardens: return "Notable zoos and gardens"
        case .museums: return "Art, history and science museums"
        case .lakes: return "Lakes and reservoirs"
        case .waterfalls: return "Waterfalls and cascades"
        case .unesco: return "Sites on the UNESCO World Heritage List"
        case .filmLocations: return "Places where well-known films and series were shot"
        case .regionalCities: return "Regional capitals and large cities"
        }
    }
    /// Long title for list headers.
    var longTitle: String {
        self == .stateAndRegionalParks ? "State and regional parks" : title
    }
    var symbol: String {
        switch self {
        case .nationalParks: return "tree"
        case .stateAndRegionalParks: return "tent"
        case .natureReserves: return "pawprint"
        case .historicSites: return "building.columns"
        case .landmarks: return "mappin.and.ellipse"
        case .lighthouses: return "light.beacon.max"
        case .castles: return "shield"
        case .mountains: return "mountain.2"
        case .diveSites: return "water.waves"
        case .caves: return SymbolIcon.cave   // our own glyph (no SF Symbol)
        case .capitals: return "building.2"
        case .cities: return "building.2.crop.circle"
        case .beaches: return "beach.umbrella"
        case .skiResorts: return "figure.skiing.downhill"
        case .sacredPlaces: return "sun.max"
        case .airports: return "airplane"
        case .entertainmentParks: return "ticket"
        case .zoosAndGardens: return "hare"
        case .museums: return "photo.artframe"
        case .lakes: return "drop.fill"
        case .waterfalls: return SymbolIcon.waterfall   // our own glyph (no SF Symbol); draw symbols through `SymbolIcon`
        case .unesco: return "globe.europe.africa"   // the former World Heritage symbol
        case .filmLocations: return "movieclapper"
        case .regionalCities: return "building.fill"
        }
    }
}

extension Interest {
    var title: String {
        switch self {
        case .lighthouses: return "Lighthouses"
        case .castles: return "Castles"
        case .mountains: return "Mountains"
        case .diveSites: return "Dive sites"
        case .caves: return "Caves"
        case .capitals: return "Capitals"
        case .cities: return "Iconic cities"
        case .beaches: return "Beaches"
        case .skiResorts: return "Ski resorts"
        case .sacredPlaces: return "Sacred places"
        case .airports: return "Airports"
        case .entertainmentParks: return "Entertainment parks"
        case .zoosAndGardens: return "Zoos and gardens"
        case .museums: return "Museums"
        case .lakes: return "Lakes"
        case .waterfalls: return "Waterfalls"
        case .unesco: return "UNESCO World Heritage"
        case .filmLocations: return "Film locations"
        case .regionalCities: return "Cities"
        }
    }
    var group: PlaceGroup { PlaceGroup(rawValue: rawValue) ?? .landmarks }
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
    /// "Region, Country" for one-line display, from the Home country's point of view: one country, at most one region.
    func locationLine(in catalog: Catalog, home: String) -> String {
        let country = countryNames(in: catalog, home: home)
        guard let region = displayRegion(home: home), region != country else { return country }
        return "\(region), \(country)"
    }

    /// The primary country's name only (Home when the place lists it, else the first code).
    func countryNames(in catalog: Catalog, home: String) -> String {
        guard let code = primaryCountry(home: home) else { return "" }
        return catalog.profile(for: code)?.name ?? code
    }

    /// The one region shown for the place: the region of its primary country.
    func displayRegion(home: String) -> String? { primaryRegion(home: home) }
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
                Button(actionTitle, action: action).buttonStyle(.borderedProminent).tint(Theme.buttonBlue)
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
            Label("Visits cannot be saved right now. Anything you mark is lost when you close the app.",
                  systemImage: "exclamationmark.triangle.fill")
                .font(Theme.rounded(.subheadline, weight: .medium)).foregroundStyle(Theme.coralText)
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityElement(children: .combine)
        }
    }
}
