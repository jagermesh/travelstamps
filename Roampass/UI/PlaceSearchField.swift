import SwiftUI

/// Vertical rhythm of the search field, the scope row and the content below them; Explore and Journey both use it.
enum ScopeLayout { static let spacing = ScreenMetrics.sectionSpacing }

/// In-content search field (the navigation bar is hidden on root tabs, so `.searchable` is not available).
/// Shared by Explore and Journey.
struct PlaceSearchField: View {
    @Binding var text: String
    let prompt: String
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.slate).accessibilityHidden(true)
            TextField(prompt, text: $text)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .submitLabel(.search)
                .focused($focused)
                .accessibilityLabel(prompt)
            if !text.isEmpty {
                Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.slate) }
                    .buttonStyle(.plain).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 2).frame(minHeight: 44)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.controlRadius, style: .continuous))
        // Leaving the screen (a card opened a place page) drops the focus, so the keyboard neither stays nor returns on Back.
        .onDisappear { focused = false }
    }
}
