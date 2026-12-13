import Foundation

enum ProFeature: String, CaseIterable, Sendable {
    case friendFeed, printedBook, stickerPrints, extraStampThemes
}

/// Monetization stub: Pro features are declared, never available yet.
enum Entitlements {
    static func isAvailable(_ feature: ProFeature) -> Bool { false }
}
