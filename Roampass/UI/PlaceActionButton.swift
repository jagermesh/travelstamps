import SwiftUI

/// The one look of every action button on the place page and in the Check-in sheet: same height, corner radius, font and
/// horizontal padding. Variants differ only by fill.
enum PlaceActionVariant {
    /// "Mark as visited" and the Visited bar: `actionFill`, white text.
    case primary
    /// Check in here, Official website, Search on Google, Report error, Suggest this place: `surface` fill, accent text.
    case secondary
    /// Removal confirmation only: `dangerFill`, white text.
    case destructive
}

enum PlaceActionMetrics {
    static let minHeight: CGFloat = 52
    static let cornerRadius: CGFloat = 14
    static let horizontalPadding: CGFloat = 16
    /// Gap between buttons side by side or stacked.
    static let spacing: CGFloat = 10
}

private struct PlaceActionLook: ViewModifier {
    let variant: PlaceActionVariant

    private var fill: Color {
        switch variant {
        case .primary: Theme.actionFill
        case .secondary: Theme.surface
        case .destructive: Theme.dangerFill
        }
    }

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: PlaceActionMetrics.cornerRadius, style: .continuous)
        content
            .font(Theme.rounded(.headline, weight: .semibold))
            .foregroundStyle(variant == .secondary ? Theme.accent : Color.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, PlaceActionMetrics.horizontalPadding).padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: PlaceActionMetrics.minHeight)
            .background(fill, in: shape)
            .overlay { if variant == .secondary { shape.strokeBorder(Theme.line, lineWidth: 1) } }
            .contentShape(shape)
    }
}

extension View {
    /// Styles a button or link label as a place-page action (see `PlaceActionVariant`).
    func placeAction(_ variant: PlaceActionVariant = .secondary) -> some View { modifier(PlaceActionLook(variant: variant)) }
}
