import SwiftUI

/// The one set of layout numbers shared by every screen. A role that appears on more than one screen reads its number from here, so a
/// change in this file changes every screen. (`ScreenTitle` holds the header numbers: horizontalPadding, topPadding, bottomPadding,
/// contentTop.) Raw literals for these roles anywhere else in `Roampass/UI` are a drift bug.
enum ScreenMetrics {
    /// Vertical gap between the blocks (sections, cards, rows of cards) of a screen.
    static let sectionSpacing: CGFloat = 16
    /// Space under the last block of a scrolling screen.
    static let contentBottom: CGFloat = 24
    /// Corner radius of every surface card (place cards, progress cards, detail cards, check-in rows).
    static let cardRadius: CGFloat = 18
    /// Gap between a section title and its card.
    static let titleGap: CGFloat = 8
    /// Inner padding of a surface card.
    static let cardPadding: CGFloat = 16
    /// Corner radius of inline notices (check-in result card).
    static let noticeRadius: CGFloat = 14
    /// Corner radius of input controls (search field, scope button background).
    static let controlRadius: CGFloat = 12
}

extension View {
    /// The padding of a scrolling root screen's content: side margins, the gap under the title block and the bottom space.
    func screenContentPadding() -> some View {
        padding(.horizontal, ScreenTitle.horizontalPadding).padding(.top, ScreenTitle.contentTop).padding(.bottom, ScreenMetrics.contentBottom)
    }
}

/// One group of rows on a surface card with its (optional) section title ABOVE the card, outside it: the single section look of the
/// place page, Settings and Sources and licenses. The gap title to card is `ScreenMetrics.titleGap` everywhere, and the gap between a
/// card and the next section's title is the screen's `ScreenMetrics.sectionSpacing`. A group without a title has no title row and
/// reserves no space: its card hugs its rows.
struct SectionCard<Content: View>: View {
    var title: String? = nil
    /// Overrides the bottom padding when the last row carries its own air.
    var bottomPadding: CGFloat = ScreenMetrics.cardPadding
    /// True when the card holds exactly one 44 pt row (a link row or a picker row): the row's own height is the card height, with no
    /// extra vertical padding (the card hugs a normal list row).
    var singleRow = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: ScreenMetrics.titleGap) {
            if let title {
                Text(title).font(Theme.rounded(.subheadline, weight: .bold)).foregroundStyle(Theme.slate)
                    .padding(.horizontal, ScreenMetrics.cardPadding)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(alignment: .leading, spacing: 10) {
                content
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, ScreenMetrics.cardPadding).padding(.top, singleRow ? 0 : ScreenMetrics.cardPadding).padding(.bottom, singleRow ? 0 : bottomPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius, style: .continuous))
        }
    }
}

/// A navigation row inside a `SectionCard`: the label, a chevron, at least 44 pt tall.
struct CardLinkRow<Label: View, Destination: View>: View {
    @ViewBuilder let destination: Destination
    @ViewBuilder let label: Label
    var body: some View {
        NavigationLink { destination } label: {
            HStack {
                label
                Spacer(minLength: 8)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.slate).accessibilityHidden(true)
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
