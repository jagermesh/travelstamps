import SwiftUI

// MARK: Place share card
//
// A portrait image (1080 x 1350 pt, 4:5, rendered with ImageRenderer at scale 1) for sharing one visited place: the place picture
// on top with a deep muted green "Visited!" corner sash (the single deliberate green accent on any Roampass card, owner decision 2026-12-15), and below it on
// `PassportPaper` the name, "Region, Country", an optional short description with its licence credit, a row of interest discs and the
// same footer as the Awards cards (the wordmark only; the link itself belongs in the share caption).
// No personal data: no name of the user, no date unless the caller passes `visitedLine`.

struct PlaceShareInterest: Identifiable {
    var id: String
    var title: String
    var symbol: String      // `PlaceGroup.symbol`
    var tint: Color         // `Theme.color(for: group)`
}

struct PlaceShareCard {
    var name: String
    /// "California, United States" (the postcard location line).
    var location: String
    /// The details summary, already cut at a sentence boundary (about 220 characters at most; the view shows four lines).
    var summary: String?
    /// "Text from Wikipedia, CC BY-SA 4.0" or "National Park Service"; required whenever `summary` is shown, nil otherwise.
    var textCredit: String?
    /// The place's groups in the order to show; the view draws the first 6.
    var interests: [PlaceShareInterest]
    /// Optional quiet facts such as "National Park" or "UNESCO World Heritage"; only fields that exist.
    var facts: [String] = []
    var picture: UIImage?
    /// The part of the picture that matters (unit coordinates, origin top-left), from `PictureFocus`; the card's picture crop keeps it in view
    /// when the card's frame is wider or narrower than the picture. Nil: centre crop.
    var pictureFocus: CGRect? = nil
    var fallbackTint: Color
    /// Optional, for example "Visited June 2022". Default nil: the card carries no date.
    var visitedLine: String? = nil
}

private func headFont(_ size: CGFloat, bold: Bool = false) -> Font { .custom(bold ? "Palatino-Bold" : "Palatino-Roman", fixedSize: size) }
private func labelFont(_ size: CGFloat, medium: Bool = false) -> Font { .custom(medium ? "AvenirNext-DemiBold" : "AvenirNext-Regular", fixedSize: size) }

struct PlaceShareCardView: View {
    /// The feed size (default format); see `size(for:)`.
    static let size = ShareCardFormat.feed4x5.size
    static func size(for format: ShareCardFormat) -> CGSize { format.size }
    /// The picture is the hero. Feed: 520 pt with a description, 740 pt without one. Story (1080 x 1920): 780 / 1040 pt; the picture may
    /// run under the Stories top bar (it is not text), the text and footer stay in the safe area.
    static func pictureHeight(hasSummary: Bool, format: ShareCardFormat = .feed4x5) -> CGFloat {
        format.isStory ? (hasSummary ? 780 : 1040) : (hasSummary ? 520 : 740)
    }
    /// Deep muted green (#2F6B4A) of the "Visited!" sash; cream text on it is 5.7:1.
    static let sashGreen = Color(red: 0.184, green: 0.420, blue: 0.290)

    let card: PlaceShareCard
    var format: ShareCardFormat = .feed4x5
    /// true (default): the green "Visited!" sash across the picture's corner. false: a place that is not visited yet, no sash and no `visitedLine`;
    /// the picture, text and footer layout are identical.
    var visited: Bool = true
    private let ink = PassportPaperTone.cream.ink
    private let margin: CGFloat = 80
    private var hasSummary: Bool { !(card.summary ?? "").isEmpty }
    private var pictureHeight: CGFloat { Self.pictureHeight(hasSummary: hasSummary, format: format) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            PassportPaper(tone: .cream)
            picture
            VStack(spacing: 0) {
                Spacer().frame(height: pictureHeight + 40)
                text
                Spacer(minLength: 16)
                interests
                Spacer(minLength: 16)
                ShareCardFooter(format: format)
            }
            .padding(.horizontal, margin)
            .padding(.bottom, format.isStory ? ShareCardFooter.storyBottomInset : 0)
        }
        .frame(width: format.size.width, height: format.size.height)
        .environment(\.colorScheme, .light)
        .clipped()
    }

    // MARK: Picture with the sash

    private var picture: some View {
        ZStack {
            if let img = card.picture {
                focusedPicture(img)
            } else {
                card.fallbackTint.opacity(0.35)
            }
            // Corner sash across the bottom-right corner, clipped by the picture.
            if visited { sash.rotationEffect(.degrees(-45)).offset(x: 1080 / 2 - 96, y: pictureHeight / 2 - 96) }
        }
        .frame(width: Self.size.width, height: pictureHeight)
        .clipped()
        .overlay(alignment: .bottom) { Rectangle().fill(ink.opacity(0.35)).frame(height: 2) }
    }

    /// The picture filling the picture frame; the crop window is placed over the picture's focus rectangle instead of always the centre, so a
    /// tall subject (a summit near the top edge) is not cut off.
    private func focusedPicture(_ img: UIImage) -> some View {
        let frame = CGSize(width: Self.size.width, height: pictureHeight)
        let crop = PictureFocus.crop(imageSize: img.size, frame: frame, focus: card.pictureFocus)
        return Image(uiImage: img).resizable()
            .frame(width: crop.size.width, height: crop.size.height)
            .offset(x: -crop.origin.x, y: -crop.origin.y)
            .frame(width: frame.width, height: frame.height, alignment: .topLeading)
    }

    private var sash: some View {
        Text("Visited!").font(headFont(40, bold: true)).tracking(2).foregroundStyle(Color(red: 0.98, green: 0.95, blue: 0.88))
            .frame(width: 420, height: 72)
            .background {
                Rectangle().fill(Self.sashGreen)
                Rectangle().strokeBorder(Color(red: 0.98, green: 0.95, blue: 0.88).opacity(0.55), lineWidth: 2).padding(6)
            }
            .shadow(color: .black.opacity(0.3), radius: 6, y: 2)
    }

    // MARK: Text

    private var text: some View {
        VStack(spacing: 14) {
            Text(card.name).font(headFont(60)).foregroundStyle(ink).multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.55)
            Text(card.location.uppercased()).font(labelFont(25, medium: true)).tracking(25 * 0.2).foregroundStyle(ink.opacity(0.7))
                .lineLimit(1).minimumScaleFactor(0.6)
            let facts = ((visited ? [card.visitedLine] : []).compactMap { $0 } + card.facts).joined(separator: "  ·  ")
            if !facts.isEmpty {
                Text(facts.uppercased()).font(labelFont(20)).tracking(20 * 0.16).foregroundStyle(ink.opacity(0.68))
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            if let summary = card.summary, !summary.isEmpty {
                Text(summary).font(headFont(30)).foregroundStyle(ink.opacity(0.92)).multilineTextAlignment(.center)
                    .lineSpacing(6).lineLimit(4).padding(.top, 8)
                if let credit = card.textCredit {
                    Text(credit).font(labelFont(19)).foregroundStyle(ink.opacity(0.66))
                }
            }
        }
    }

    // MARK: Interests

    private var interests: some View {
        let items = Array(card.interests.prefix(6))
        let big = card.summary == nil || card.summary?.isEmpty == true
        let disc: CGFloat = format.isStory ? (big ? 130 : 100) : (big ? 112 : 80)
        let cell = (Self.size.width - 2 * margin) / CGFloat(max(items.count, 3))
        return HStack(alignment: .top, spacing: 0) {
            ForEach(items) { item in
                VStack(spacing: 10) {
                    ZStack {
                        Circle().fill(item.tint.opacity(0.16))
                        Circle().strokeBorder(item.tint, lineWidth: max(3, disc / 16))
                        SymbolIcon(item.symbol).font(.system(size: disc * 0.38, weight: .semibold)).foregroundStyle(item.tint)
                    }
                    .frame(width: disc, height: disc)
                    Text(item.title).font(labelFont(19, medium: true)).foregroundStyle(ink.opacity(0.7)).lineLimit(2)
                        .multilineTextAlignment(.center).minimumScaleFactor(0.8).frame(width: cell - 8, height: 50, alignment: .top)
                }
                .frame(width: cell)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

#if DEBUG
#Preview("Place share card") {
    PlaceShareCardView(card: PlaceShareCard(
        name: "Lake Tahoe", location: "California, United States", summary: nil, textCredit: nil,
        interests: [PlaceShareInterest(id: "lakes", title: "Lakes", symbol: "drop.fill", tint: Theme.color(for: .lakes))],
        facts: ["Lake"], picture: nil, fallbackTint: .teal))
}
#endif
