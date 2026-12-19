import SwiftUI

// MARK: Postcard art
//
// Pure postcard drawings: plain values in, a view of a fixed layout size out. No dependency on the screen, the catalog or the
// stamp; `PostcardView.swift` composes these. Layout is in points at a 1000 pt wide card (the preview scales it, the export
// renders it at 3000 px on the long side). The postcard is the front only: no note, no back, no stamp.
//
// Fonts come from the iOS system set only, no bundled fonts (every face ships on iPhone, so ImageRenderer draws the same
// glyphs as the preview):
// - Panorama: Palatino. Its calligraphic Roman capitals are the closest shipped match to the reference's humanist serif.
// - Gallery: Avenir Next, a quiet geometric sans, so the two styles differ in voice and not only in layout.

/// The two postcard styles. Gallery is the default (its caption sits on white paper, so it needs no picture-based colour).
/// `PostcardStyle` (Core) maps: `.gallery` -> `.gallery`, `.panorama` -> `.panorama`.
enum PostcardArtStyle: Sendable, CaseIterable {
    /// White mat around the picture, the caption on the mat below it.
    case gallery
    /// Full-bleed picture with a small semi-transparent plate in its top-right corner.
    case panorama

    /// The `maxCharsPerLine` given to `PostcardText.fitTitle` (the views call it themselves; exposed for tests and previews).
    var titleMaxChars: Int { self == .gallery ? 24 : 15 }
}

/// The look of the Panorama plate: a frosted-glass plate (a blurred copy of the picture under a tint of `fill` at `opacity`), name ink, accent for the location line. Chosen from the picture region
/// under the plate (Core `PostcardPalette.choose`, see "Postcard palette" in docs/art-style.md); map the Core palette 1:1.
/// The text always sits on the plate, so legibility does not depend on the picture.
struct PostcardArtPlateStyle: Sendable {
    var fill: Color
    var opacity: Double         // tint opacity over the blurred picture, 0.28...0.46
    var ink: Color              // name and type line
    var accent: Color           // location line; the hairline is the accent at 35%
    var lightInk: Bool          // pale ink on a dark plate: the wordmark switches to its cream version

    /// Fallback: the fixed entry `paperWarm` at the top tint step (the palette's own fallback; also used when the region was not sampled).
    static let paperDefault = PostcardArtPlateStyle(fill: Color(red: 0.980, green: 0.953, blue: 0.878), opacity: 0.46,
        ink: Color(red: 0.055, green: 0.106, blue: 0.2), accent: Color(red: 0.490, green: 0.353, blue: 0.102), lightInk: false)
}

/// The corner of the Panorama picture the title plate sits in (top-right by default).
enum PostcardCorner: Int, CaseIterable, Sendable {
    case topLeft, topRight, bottomLeft, bottomRight

    var isLeft: Bool { self == .topLeft || self == .bottomLeft }
    var isTop: Bool { self == .topLeft || self == .topRight }
    var alignment: Alignment {
        switch self {
        case .topLeft: .topLeading
        case .topRight: .topTrailing
        case .bottomLeft: .bottomLeading
        case .bottomRight: .bottomTrailing
        }
    }
    /// An SF Symbol showing a rectangle with the corner filled.
    var symbol: String {
        switch self {
        case .topLeft: "rectangle.inset.topleft.filled"
        case .topRight: "rectangle.inset.topright.filled"
        case .bottomLeft: "rectangle.inset.bottomleft.filled"
        case .bottomRight: "rectangle.inset.bottomright.filled"
        }
    }
    var title: String {
        switch self {
        case .topLeft: "Top left"
        case .topRight: "Top right"
        case .bottomLeft: "Bottom left"
        case .bottomRight: "Bottom right"
        }
    }
    /// The picture region under the plate, as fractions of the 3:2 crop: x, y (the plate samples 44% by 30%).
    var sampleOrigin: (x: Double, y: Double) {
        (isLeft ? 0 : 0.56, isTop ? 0 : 0.70)
    }
}

/// Everything the front of a postcard shows.
struct PostcardArtContent {
    var style: PostcardArtStyle
    var title: String
    /// "NATIONAL PARK"; nil when the name already says it.
    var typeLine: String?
    /// "California, United States"; shown upper-cased.
    var location: String
    var picture: UIImage?
    var fallbackTint: Color
    /// Panorama only; `.paperDefault` when the region was not sampled.
    var plate: PostcardArtPlateStyle = .paperDefault
    /// Panorama: the corner of the picture the plate sits in. `plate` must be sampled from that corner.
    var corner: PostcardCorner = .topRight
    /// Gallery: use the dark wordmark for the watermark on the picture (a light picture in its bottom-right corner); default cream.
    var darkWatermark: Bool = false
    /// The visit date ("Dec 14, 2026") when "Include date" is on; nil: no date line.
    var date: String? = nil
}

enum PostcardArtPalette {
    static let navy = Color(red: 0.055, green: 0.106, blue: 0.2)
    static let creamInk = Color(red: 0.961, green: 0.925, blue: 0.835)
    static let paperPlate = Color(red: 0.98, green: 0.953, blue: 0.878)
    static let gold = Color(red: 0.902, green: 0.749, blue: 0.416)
    static let darkGold = Color(red: 0.49, green: 0.353, blue: 0.1)
    static let muted = Color(red: 0.35, green: 0.37, blue: 0.42)
}

private func serif(_ size: CGFloat, bold: Bool = false) -> Font {
    .custom(bold ? "Palatino-Bold" : "Palatino-Roman", fixedSize: size)
}
private func sans(_ size: CGFloat, weight: String = "Regular") -> Font {
    .custom("AvenirNext-\(weight)", fixedSize: size)
}
/// The Roampass wordmark (vector asset), drawn at a fixed aspect so a missing asset cannot change the layout.
private func wordmark(dark: Bool, width: CGFloat) -> some View {
    Image(dark ? "WordmarkDark" : "WordmarkCream").resizable().scaledToFit().frame(width: width, height: width * 365 / 1200)
}

// MARK: Front

struct PostcardArtFront: View {
    static let width: CGFloat = 1000
    /// Panorama: full-bleed 3:2 picture.
    static let panoramaHeight: CGFloat = 667
    /// Gallery: a 920 x 600 picture inside a 40 pt white mat, with the caption below.
    static let matWidth: CGFloat = 40
    static let galleryPictureHeight: CGFloat = 600

    let content: PostcardArtContent
    private var titleFit: PostcardTitle { PostcardText.fitTitle(content.title, maxCharsPerLine: content.style.titleMaxChars) }

    /// Gallery: height of the white caption area under the picture (grows with a two- or three-line title).
    static func captionHeight(title: String) -> CGFloat {
        let fit = PostcardText.fitTitle(title, maxCharsPerLine: PostcardArtStyle.gallery.titleMaxChars)
        // The right block (date slot + up to two location lines) is at least 90 pt high, so the height never depends on the date.
        let left = CGFloat(fit.lines.count) * 32 * fit.sizeFactor * 1.22 + 12 + 26
        return 30 + max(left, 90) + 30
    }

    static func size(for c: PostcardArtContent) -> CGSize {
        switch c.style {
        case .panorama: CGSize(width: width, height: panoramaHeight)
        case .gallery: CGSize(width: width, height: matWidth + galleryPictureHeight + captionHeight(title: c.title))
        }
    }

    var body: some View {
        let size = Self.size(for: content)
        ZStack(alignment: .topLeading) {
            switch content.style {
            case .panorama:
                picture.frame(width: size.width, height: size.height).clipped()
                PanoramaPlate(content: content, picture: picture, cardSize: size)
                    .frame(width: size.width, height: size.height, alignment: content.corner.alignment)
            case .gallery:
                Color.white
                picture.frame(width: size.width - 2 * Self.matWidth, height: Self.galleryPictureHeight).clipped()
                    .overlay(alignment: .bottomTrailing) { watermark }
                    .offset(x: Self.matWidth, y: Self.matWidth)
                GalleryCaption(content: content, fit: titleFit)
                    .frame(width: size.width, height: Self.captionHeight(title: content.title), alignment: .topLeading)
                    .offset(y: Self.matWidth + Self.galleryPictureHeight)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .coordinateSpace(name: PostcardArtFront.space)
        .environment(\.colorScheme, .light)
        .clipped()
    }

    static let space = "postcardArtCard"

    /// Quiet wordmark watermark in the picture's bottom-right corner: 18% of the picture width, inset 3%, soft shadow, 65% opacity.
    private var watermark: some View {
        let w = (PostcardArtFront.width - 2 * PostcardArtFront.matWidth)
        let dark = content.darkWatermark
        return wordmark(dark: dark, width: w * 0.18).opacity(0.65)
            .shadow(color: dark ? .white.opacity(0.35) : .black.opacity(0.3), radius: 3, y: 0.5)
            .padding(.trailing, w * 0.03).padding(.bottom, w * 0.03)
    }

    private var picture: some View {
        ZStack {
            if let img = content.picture {
                Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
            } else {
                content.fallbackTint.opacity(0.35)
            }
        }
    }
}

// MARK: Panorama

/// The title block on a frosted-glass plate in the top-right corner (colours from `PostcardArtPlateStyle`): wordmark, the name in
/// tracked serif capitals, the type line, the location line and, when asked, the date; all right-aligned. The plate hugs its text
/// (widest line plus padding, 440 pt at most) and is never taller than 30% of the picture: a long name first shrinks via
/// `PostcardText.fitTitle`, then every size scales down together. The glass is a blurred copy of the picture itself (radius 18)
/// under a tint at 40 to 58%, drawn with plain views, so it renders the same offscreen with ImageRenderer. A soft shadow in the
/// plate tone lifts the letters.
private struct PanoramaPlate<Picture: View>: View {
    let content: PostcardArtContent
    let picture: Picture
    let cardSize: CGSize

    private var maxWidth: CGFloat { 600 }
    private var maxHeight: CGFloat { PostcardArtFront.panoramaHeight * 0.30 }
    private var inset: CGFloat { 28 }
    private var blurRadius: CGFloat { 18 }

    /// The name is always one line (it widens the plate; only if 600 pt is not enough does it shrink to 60% of its size, then truncate).
    /// The location line may wrap to two lines.
    private var locationLines: CGFloat { content.location.count > 33 ? 2 : 1 }

    /// Scale applied to every size so the plate stays within 30% of the picture height.
    private var k: CGFloat {
        let natural = 44 + 40 + 10 + 30 * 1.18 + (content.typeLine == nil ? 0 : 30) + 8 + locationLines * 24 + 28   // the date line is always counted, so the scale k (wordmark, title) never depends on the date
        return min(1, maxHeight / natural)
    }

    var body: some View {
        let style = content.plate
        let ink = style.ink, accent = style.accent
        let k = self.k
        let titleSize = 30 * k
        let shadow = style.lightInk ? Color.black.opacity(0.35) : Color.white.opacity(0.5)
        HuggingStack(maxWidth: maxWidth - 56 * k, leading: content.corner.isLeft) {
            wordmark(dark: !style.lightInk, width: 130 * k).padding(.bottom, 10 * k)
            Text(content.title.uppercased()).font(serif(titleSize)).tracking(titleSize * 0.14).foregroundStyle(ink)
                .lineLimit(1).minimumScaleFactor(0.6).truncationMode(.tail).frame(height: titleSize * 1.18)
                .padding(content.corner.isLeft ? .leading : .trailing, -titleSize * 0.14)
            if let type = content.typeLine {
                Text(type.uppercased()).font(serif(17 * k)).tracking(17 * k * 0.3).foregroundStyle(ink.opacity(0.92))
                    .lineLimit(1).minimumScaleFactor(0.5).frame(height: 22 * k).padding(.top, 8 * k).padding(content.corner.isLeft ? .leading : .trailing, -17 * k * 0.3)
            }
            Text(content.location.uppercased()).font(serif(17 * k, bold: true)).tracking(17 * k * 0.18).foregroundStyle(accent)
                .lineLimit(2).multilineTextAlignment(content.corner.isLeft ? .leading : .trailing).fixedSize(horizontal: false, vertical: true).padding(.top, 8 * k)
                .padding(content.corner.isLeft ? .leading : .trailing, -17 * k * 0.18)
            if let date = content.date {
                Text(date.uppercased()).font(serif(15 * k)).tracking(15 * k * 0.2).foregroundStyle(ink.opacity(0.75))
                    .lineLimit(1).frame(height: 22 * k).padding(.top, 6 * k).padding(content.corner.isLeft ? .leading : .trailing, -15 * k * 0.2)
            }
        }
        .shadow(color: shadow, radius: 3, y: 0.5)
        .padding(.horizontal, 28 * k).padding(.vertical, 22 * k)
        .background { glass(style: style) }
        .padding(inset)
    }

    /// Blurred copy of the picture, aligned to the card, clipped to the plate, tinted, with a hairline.
    private func glass(style: PostcardArtPlateStyle) -> some View {
        GeometryReader { g in
            let origin = g.frame(in: .named(PostcardArtFront.space)).origin
            ZStack {
                picture.frame(width: cardSize.width, height: cardSize.height).blur(radius: blurRadius)
                    .offset(x: -origin.x, y: -origin.y).frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
                style.fill.opacity(style.opacity)
            }
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(style.accent.opacity(0.35), lineWidth: 1))
        }
    }
}

/// A vertical stack that is as wide as its widest child (at most `maxWidth`) and right-aligns (or left-aligns) every child, so a plate hugs its text.
/// Children wider than the limit are proposed the limit (single-line texts then shrink).
private struct HuggingStack: Layout {
    var maxWidth: CGFloat
    /// Left-align the children (a plate in a left corner); default right-aligned.
    var leading = false

    private func width(_ subviews: Subviews) -> CGFloat {
        min(maxWidth, subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = width(subviews)
        let h = subviews.reduce(CGFloat(0)) { $0 + $1.sizeThatFits(ProposedViewSize(width: w, height: nil)).height }
        return CGSize(width: w, height: h)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let w = width(subviews)
        var y = bounds.minY
        for sub in subviews {
            let size = sub.sizeThatFits(ProposedViewSize(width: w, height: nil))
            sub.place(at: CGPoint(x: leading ? bounds.minX : bounds.maxX - size.width, y: y), anchor: .topLeading, proposal: ProposedViewSize(width: w, height: size.height))
            y += size.height
        }
    }
}

// MARK: Gallery

/// The quiet caption on the white mat under the picture: the name bottom-left, small, with the type line; the date (a slot that is always reserved) above the
/// location, right-aligned at the right. The wordmark lives on the picture as a watermark.
private struct GalleryCaption: View {
    let content: PostcardArtContent
    let fit: PostcardTitle

    var body: some View {
        let size = 32 * fit.sizeFactor
        HStack(alignment: .bottom, spacing: 24) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(fit.lines.enumerated()), id: \.offset) { _, line in
                    Text(line.uppercased()).font(sans(size, weight: "DemiBold")).tracking(size * 0.1)
                        .foregroundStyle(PostcardArtPalette.navy).lineLimit(1).minimumScaleFactor(0.5).frame(height: size * 1.22, alignment: .leading)
                }
                if let type = content.typeLine {
                    Text(type.uppercased()).font(sans(19)).tracking(19 * 0.16).foregroundStyle(PostcardArtPalette.muted)
                        .lineLimit(1).minimumScaleFactor(0.5).frame(height: 26, alignment: .leading).padding(.top, 12)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // Right block, bottom-aligned with the title block: the date slot ABOVE the location, always reserved (invisible when the date
            // is off), so toggling the date moves nothing.
            VStack(alignment: .trailing, spacing: 6) {
                Text(content.date ?? "Dec 00, 0000").textCase(.uppercase).font(sans(19)).tracking(19 * 0.16)
                    .foregroundStyle(PostcardArtPalette.muted.opacity(0.8)).lineLimit(1).opacity(content.date == nil ? 0 : 1)
                    .accessibilityHidden(content.date == nil)
                if !content.location.isEmpty {
                    Text(content.location.uppercased()).font(sans(19)).tracking(19 * 0.16).foregroundStyle(PostcardArtPalette.muted)
                        .lineLimit(2).multilineTextAlignment(.trailing).fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: 400, alignment: .trailing)
        }
        .padding(.leading, PostcardArtFront.matWidth + 4).padding(.trailing, PostcardArtFront.matWidth + 4)
        .padding(.top, 30).padding(.bottom, 30)
    }
}

#if DEBUG
#Preview("Postcards, Gallery and Panorama") {
    ScrollView {
        VStack(spacing: 20) {
            ForEach([PostcardArtStyle.gallery, .panorama], id: \.self) { style in
                let c = PostcardArtContent(style: style, title: "Uluru-Kata Tjuta", typeLine: "NATIONAL PARK", location: "Northern Territory, Australia",
                                           picture: nil, fallbackTint: Color(red: 0.6, green: 0.4, blue: 0.7), plate: .paperDefault, date: "Dec 14, 2026")
                PostcardArtFront(content: c).scaleEffect(0.36, anchor: .top).frame(width: 360, height: PostcardArtFront.size(for: c).height * 0.36)
            }
        }
    }
}
#endif
