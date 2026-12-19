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
    /// Top and bottom inner padding of every surface card (a card of one row included): the one number for the air above the first and
    /// below the last line of a card. Rows inside a card are as tall as their content; their 44 pt touch target is added with
    /// `cardRowHitArea()` without growing the card.
    static let cardVerticalPadding: CGFloat = cardPadding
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
    var bottomPadding: CGFloat = ScreenMetrics.cardVerticalPadding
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
            .padding(.horizontal, ScreenMetrics.cardPadding).padding(.top, ScreenMetrics.cardVerticalPadding).padding(.bottom, bottomPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius, style: .continuous))
        }
    }
}

extension View {
    /// Makes a row at least 44 pt tall for touches without making it, or the card around it, taller: the hit area reaches into the card's
    /// vertical padding (a card row is as tall as its content; see `ScreenMetrics.cardVerticalPadding`).
    func cardRowHitArea(contentHeight: CGFloat = 22) -> some View {
        let extra = max(0, (44 - contentHeight) / 2)
        return padding(.vertical, extra).contentShape(Rectangle()).padding(.vertical, -extra)
    }
}

/// A navigation row inside a `SectionCard`: the label, a chevron; as tall as its content, with a 44 pt touch target.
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
            .cardRowHitArea()
        }
        .buttonStyle(.plain)
    }
}
