import SwiftUI

// MARK: Share cards
//
// Achievement images for the system share sheet. Each card is a pure view of plain values drawn on a fixed 1080 x 1080 x 1350
// canvas (4:5): render it with ImageRenderer at scale 1 (1080 x 1350 px). No personal data is ever drawn: only counts, symbols,
// colours and outlines. The footer carries only the Roampass wordmark (no tagline); the App Store link
// belongs in the share caption, never in the image (no URL, no QR code).
//
// Paper: `PassportPaper` (cream, or midnight blue for the optional dark style). Type: Palatino for headlines and numbers,
// Avenir Next for small labels, the same faces as the postcards (iOS system set, no bundled fonts).

enum ShareCardStyle: Sendable { case light, dark }

/// The image format. `feed4x5` (1080 x 1350, Instagram / Facebook feed) is the default everywhere; `story9x16` (1080 x 1920, Stories,
/// TikTok, Reels) keeps every label and number inside the Stories safe area (nothing important in the top 250 pt or the bottom 340 pt,
/// where the network's own bars sit): the header text moves just inside the safe area instead of sitting on the top band, and the
/// wordmark sits above the bottom 340 pt, and the bottom band carries nothing. The paper's bands stay as decoration.
enum ShareCardFormat: Sendable, CaseIterable {
    case feed4x5, story9x16

    var size: CGSize { self == .feed4x5 ? CGSize(width: 1080, height: 1350) : CGSize(width: 1080, height: 1920) }
    var isStory: Bool { self == .story9x16 }
    static let storySafeTop: CGFloat = 250
    static let storySafeBottom: CGFloat = 340
}

// MARK: Plain data

/// One interest ring: a group's symbol and colour (Theme), the places visited and the catalog total.
struct ShareCardInterestRing: Identifiable {
    var id: String
    var title: String
    var symbol: String          // SF Symbol, `PlaceGroup.symbol`
    var tint: Color             // `Theme.color(for: group)`
    var visited: Int
    var total: Int
}

/// Card 1. The view shows the first 8 rings with at least one visit, in the order given (most visited first).
struct ShareCardInterests {
    var places: Int
    var countries: Int
    var rings: [ShareCardInterestRing]
}

/// One medal as the Awards grid draws it, reduced to what the card needs. `outline` is set for collection (outline) medals.
struct ShareCardMedal: Identifiable {
    var id: String
    var title: String
    var symbol: String          // `Award.symbol`
    var tint: Color             // `Award.tint`
    var level: Int              // `Award.level`
    var isCompletion: Bool      // `Award.isCompletion`: drawn as the gold `CompletionSeal`
    var outline: OutlineShape?  // collection medals: drawn as an `OutlineMedal`
    /// The award itself, so an illustrated badge style draws the same face, rim and plaque as the Awards screen (nil: Classic drawing only).
    var award: Award? = nil
}

/// Card 2. Up to 9 earned medals (the view shows the first 9: completions first, then highest level, then newest).
struct ShareCardMedals {
    var earnedCount: Int
    var places: Int
    var countries: Int
    var medals: [ShareCardMedal]
}

struct ShareCardContinent: Identifiable {
    var id: String              // "europe", ...
    var title: String
    var outline: OutlineShape?
    var tint: Color             // `Theme.collection*`
    var visited: Bool
}

/// Card 3: world progress.
struct ShareCardCountries {
    var countries: Int
    var countriesTotal: Int     // 193
    var continents: [ShareCardContinent]   // the six, any order
}

struct ShareCardRegion: Identifiable {
    var id: String
    var outline: OutlineShape?
    var visited: Bool
    /// Display name (optional; accessibility only, never drawn).
    var name: String? = nil
}

/// Card 4 (and Canada / Australia the same way): a collection of regions as an atlas of outlines, visited ones filled.
struct ShareCardRegions {
    var title: String           // "United States"
    var unit: String            // "states"
    var tint: Color             // `Theme.collectionUS`
    var visited: Int
    var total: Int
    var regions: [ShareCardRegion]
}

// MARK: Shared pieces

private func headFont(_ size: CGFloat, bold: Bool = false) -> Font { .custom(bold ? "Palatino-Bold" : "Palatino-Roman", fixedSize: size) }
private func wordmark(cream: Bool) -> some View {
    Image(cream ? "WordmarkCream" : "WordmarkDark").resizable().scaledToFit()
}
private func labelFont(_ size: CGFloat, medium: Bool = false) -> Font { .custom(medium ? "AvenirNext-DemiBold" : "AvenirNext-Regular", fixedSize: size) }

enum ShareCardLayout {
    /// The feed size (default format); use `size(for:)` for the others.
    static let size = ShareCardFormat.feed4x5.size
    static func size(for format: ShareCardFormat) -> CGSize { format.size }
    static let margin: CGFloat = 80
}

private struct ShareCardFrame<Content: View>: View {
    let style: ShareCardStyle
    var format: ShareCardFormat = .feed4x5
    let eyebrow: String
    let headline: String
    let subline: String?
    var headlineSize: CGFloat = 84
    /// Optional second headline line in the same size (centred), for long titles such as "and territories".
    var headline2: String? = nil
    /// Story only: header moved up into the top 250 pt zone (eyebrow centre y = 170, headline from y = 210) to give the content more room.
    var compactHeader: Bool = false
    /// Feed badge card: the content is centred on the card itself (the paper's watermark globe and rosette are centred there), not in the free space between header and footer.
    var centreOnCard: Bool = false
    @ViewBuilder let content: Content

    private var tone: PassportPaperTone { style == .dark ? .midnightBlue : .cream }
    private var ink: Color { tone.ink }

    var body: some View {
        ZStack {
            PassportPaper(tone: tone)
            if centreOnCard { content }
            // Feed: ON the top band (mid-line y = 102.6). Story: inside the safe area, centre at y = 302 (the band stays empty).
            ShareCardBandText(text: eyebrow.uppercased(), dark: style == .dark, size: format.isStory ? 30 : 26, tracking: 0.3, demiBold: true)
                .frame(maxHeight: .infinity, alignment: .top).padding(.top, format.isStory ? (compactHeader ? 150 : 282) : ShareCardBandText.midInset - 20)
            VStack(spacing: 0) {
                VStack(spacing: 10) {
                    Text(headline).font(headFont(headlineSize)).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.5)
                    if let headline2 {
                        Text(headline2).font(headFont(headlineSize)).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.5).padding(.top, -8)
                    }
                    if let subline {
                        Text(subline).font(headFont(42)).foregroundStyle(ink.opacity(0.78)).lineLimit(1).minimumScaleFactor(0.5)
                    }
                }
                .padding(.top, format.isStory ? (compactHeader ? 210 : 352) : 140)
                Rectangle().fill(ink.opacity(0.25)).frame(width: 120, height: 2).padding(.top, 30)
                if centreOnCard { Color.clear.frame(maxWidth: .infinity, maxHeight: .infinity) } else { content.frame(maxWidth: .infinity, maxHeight: .infinity) }
                ShareCardFooter(dark: style == .dark, format: format)
            }
            .padding(.horizontal, format.isStory && compactHeader ? 90 : ShareCardLayout.margin)
            .padding(.bottom, format.isStory ? ShareCardFooter.storyBottomInset : 0)
        }
        .frame(width: format.size.width, height: format.size.height)
        .environment(\.colorScheme, style == .dark ? .dark : .light)
        .clipped()
    }
}

/// Text drawn ON one of the paper's ribbon bands (the header eyebrow on the top band), centred on the band's mid-line (y = 102.6 from the top, 102.6 from the bottom of the
/// 1350 pt canvas; the bands are the guilloche strips under the frame's top and bottom edges, about +-18 pt thick). To stay legible
/// over the guilloche it has no box: a very soft, feathered paper-coloured glow (a blurred strip at 45% opacity) and a faint halo in
/// the paper colour sit behind the letters.
struct ShareCardBandText: View {
    let text: String
    var dark: Bool = false
    var size: CGFloat = 23
    var tracking: CGFloat = 0.06
    var demiBold: Bool = false
    /// Distance from the canvas edge to the band's mid-line; callers position the 40 pt tall text with `midInset - 20` padding.
    static let midInset: CGFloat = 102.6

    var body: some View {
        let tone: PassportPaperTone = dark ? .midnightBlue : .cream
        let label = Text(text).font(.custom(demiBold ? "AvenirNext-DemiBold" : "AvenirNext-Regular", fixedSize: size)).tracking(size * tracking)
            .lineLimit(1).fixedSize()
        label
            .foregroundStyle(tone.ink.opacity(demiBold ? 0.8 : 0.85))
            .shadow(color: tone.paper.opacity(0.9), radius: 3).shadow(color: tone.paper.opacity(0.7), radius: 6)
            .background {
                Capsule().fill(tone.paper.opacity(0.45)).padding(.horizontal, -22).padding(.vertical, -6).blur(radius: 9)
            }
            .frame(height: 40)
            .allowsHitTesting(false)
    }
}

/// The footer shared by every share card (Awards cards and the place card): only the Roampass wordmark, centred, pressed down just ABOVE the
/// paper's bottom ribbon band (the band stays empty decoration; no tagline, no glow). Size: 242 x 73.6 pt in the feed, 276 x 84 pt in the
/// story (the earlier 210 / 240 pt wordmarks plus 15%). Feed: its bottom edge is at y = 1218 of 1350 (band top about y = 1229). Story: it
/// ends at y = 1575 of 1920, just inside the edge of the Stories safe area (the bottom 340 pt are the network's), so the card column
/// is inset by `storyBottomInset` = 360 pt.
struct ShareCardFooter: View {
    var dark: Bool = false
    var format: ShareCardFormat = .feed4x5
    static func wordmarkWidth(_ format: ShareCardFormat) -> CGFloat { format.isStory ? 276 : 242 }
    /// The footer's own height: the wordmark plus its space above (feed: plus the 132 pt from its bottom edge to the canvas bottom).
    static func height(_ format: ShareCardFormat) -> CGFloat { format.isStory ? 100 : 215 }
    /// Story: the footer ends this far above the canvas bottom.
    static let storyBottomInset: CGFloat = ShareCardFormat.storySafeBottom + 5

    var body: some View {
        let w = Self.wordmarkWidth(format)
        Color.clear
            .frame(height: Self.height(format))
            .overlay(alignment: .bottom) {
                Image(dark ? "WordmarkCream" : "WordmarkDark").resizable().scaledToFit().frame(width: w, height: w * 365 / 1200)
                    .padding(.bottom, format.isStory ? 0 : 132)
            }
    }
}

/// A medal-style disc: tint disc, ring, and a symbol; the language of the Awards grid.
private struct ShareSymbolMedal: View {
    let symbol: String
    let tint: Color
    let level: Int
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle().fill(tint.opacity(0.16))
            if level >= 3 {
                Circle().strokeBorder(tint, lineWidth: max(3, size / 14))
                Circle().inset(by: size / 14 + max(1.5, size / 40)).strokeBorder(tint.opacity(0.7), lineWidth: max(1.5, size / 34))
            } else {
                Circle().strokeBorder(tint, lineWidth: max(2.5, size / 16))
            }
            SymbolIcon(symbol).font(.system(size: size * 0.38, weight: .semibold)).foregroundStyle(tint)
        }
        .frame(width: size, height: size)
    }
}

private struct ShareMedalView: View {
    let medal: ShareCardMedal
    let size: CGFloat
    @Environment(\.badgeStyle) private var badgeStyle
    var body: some View {
        if let award = medal.award, BadgeFaces.face(for: award, style: badgeStyle) != nil {
            if let outline = medal.outline {
                StyledOutlineMedal(shape: outline, earned: true, tint: medal.tint, size: size)
            } else {
                MedalArt(award: award, size: size)
            }
        } else if medal.isCompletion {
            CompletionSeal(earned: true, size: size)
        } else if let outline = medal.outline {
            OutlineMedal(shape: outline, earned: true, tint: medal.tint, size: size)
        } else {
            ShareSymbolMedal(symbol: medal.symbol, tint: medal.tint, level: medal.level, size: size)
        }
    }
}

// MARK: Card 1: interests

struct ShareCardInterestsView: View {
    /// Story: 4 columns x 3 rows (the feed shows up to 8 in 2 rows).
    static let storyCapacity = 12
    let data: ShareCardInterests
    var style: ShareCardStyle = .light
    var format: ShareCardFormat = .feed4x5

    var body: some View {
        let ink = style == .dark ? PassportPaperTone.midnightBlue.ink : PassportPaperTone.cream.ink
        let rings = Array(data.rings.filter { $0.visited > 0 }.prefix(format.isStory ? ShareCardInterestsView.storyCapacity : 8))
        let rows = stride(from: 0, to: rings.count, by: 4).map { Array(rings[$0..<min($0 + 4, rings.count)]) }
        ShareCardFrame(style: style, format: format, eyebrow: "My travel passport", headline: "\(data.places) \(data.places == 1 ? "place" : "places")",
                       subline: "in \(data.countries) \(data.countries == 1 ? "country" : "countries")") {
            VStack(spacing: format.isStory ? 28 : 52) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(row) { ring in cell(ring, ink: ink).frame(width: format.isStory ? 240 : 230) }
                    }
                }
            }
        }
    }

    private func cell(_ r: ShareCardInterestRing, ink: Color) -> some View {
        let ring: CGFloat = format.isStory ? 184 : 192
        let progress = r.total > 0 ? min(1, Double(r.visited) / Double(r.total)) : 0
        return VStack(spacing: 12) {
            ZStack {
                Circle().fill(r.tint.opacity(0.14))
                Circle().strokeBorder(r.tint.opacity(0.22), lineWidth: 5)
                Circle().inset(by: 2.5).trim(from: 0, to: max(progress, 0.012)).stroke(r.tint, style: StrokeStyle(lineWidth: 5, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
                SymbolIcon(r.symbol).font(.system(size: ring * 0.365, weight: .semibold)).foregroundStyle(r.tint)
            }
            .frame(width: ring, height: ring)
            Text("\(r.visited) of \(r.total)").font(headFont(34, bold: true)).foregroundStyle(ink).monospacedDigit()
            Text(r.title).font(labelFont(23)).foregroundStyle(ink.opacity(0.7)).lineLimit(2).multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
        }
    }
}

// MARK: Card 2: medals

struct ShareCardMedalsView: View {
    let data: ShareCardMedals
    var style: ShareCardStyle = .light
    var format: ShareCardFormat = .feed4x5

    var body: some View {
        let ink = style == .dark ? PassportPaperTone.midnightBlue.ink : PassportPaperTone.cream.ink
        let medals = Array(data.medals.prefix(9))
        let rows = stride(from: 0, to: medals.count, by: 3).map { Array(medals[$0..<min($0 + 3, medals.count)]) }
        ShareCardFrame(style: style, format: format, eyebrow: "My travel passport", headline: "\(data.earnedCount) \(data.earnedCount == 1 ? "badge" : "badges")",
                       subline: "\(data.places) places · \(data.countries) \(data.countries == 1 ? "country" : "countries")") {
            VStack(spacing: format.isStory ? 26 : 22) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(row) { m in
                            VStack(spacing: 12) {
                                ShareMedalView(medal: m, size: format.isStory ? 196 : 166)
                                Text(m.title).font(labelFont(24, medium: true)).foregroundStyle(ink.opacity(0.85)).lineLimit(2)
                                    .multilineTextAlignment(.center).minimumScaleFactor(0.8).frame(height: 58, alignment: .top)
                            }
                            .frame(width: 300)
                        }
                    }
                }
            }
        }
    }
}

// MARK: Card 3: world

struct ShareCardCountriesView: View {
    let data: ShareCardCountries
    var style: ShareCardStyle = .light
    var format: ShareCardFormat = .feed4x5

    var body: some View {
        let ink = style == .dark ? PassportPaperTone.midnightBlue.ink : PassportPaperTone.cream.ink
        let continents = data.continents
        let rows = stride(from: 0, to: continents.count, by: 3).map { Array(continents[$0..<min($0 + 3, continents.count)]) }
        let seen = data.continents.filter(\.visited).count
        ShareCardFrame(style: style, format: format, eyebrow: "My travel passport", headline: "\(data.countries) \(data.countries == 1 ? "country" : "countries")",
                       subline: "\(seen) of \(data.continents.count) continents") {
            VStack(spacing: format.isStory ? 44 : 34) {
                VStack(spacing: format.isStory ? 36 : 30) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        HStack(alignment: .top, spacing: 0) {
                            ForEach(row) { c in
                                VStack(spacing: 10) {
                                    OutlineMedal(shape: c.outline, earned: c.visited, tint: c.tint, size: format.isStory ? 286 : 244)
                                    Text(c.title).font(labelFont(26, medium: true)).foregroundStyle(ink.opacity(c.visited ? 0.9 : 0.5))
                                }
                                .frame(width: 306)
                            }
                        }
                    }
                }
                // World progress: a thin bar, "N of 193 countries".
                VStack(spacing: 12) {
                    GeometryReader { g in
                        let f = data.countriesTotal > 0 ? min(1, Double(data.countries) / Double(data.countriesTotal)) : 0
                        ZStack(alignment: .leading) {
                            Capsule().fill(ink.opacity(0.15))
                            Capsule().fill(Theme.collectionNorthAmerica).frame(width: max(10, g.size.width * f))
                        }
                    }
                    .frame(width: 640, height: 12)
                    Text("\(data.countries) of \(data.countriesTotal) countries").font(labelFont(26)).foregroundStyle(ink.opacity(0.7))
                }
            }
        }
    }
}

// MARK: Card 4: regions (US states, Canada, Australia)

struct ShareCardRegionsView: View {
    let data: ShareCardRegions
    var style: ShareCardStyle = .light
    var format: ShareCardFormat = .feed4x5

    /// Feed: space between the header and the footer that the grid may use, the widest area and the largest circle.
    private static func feedAvailable(twoLines: Bool) -> (height: CGFloat, width: CGFloat, maxCell: CGFloat) {
        (twoLines ? 760 : 818, 1080 - 2 * 80, 190)
    }

    /// Feed: the column count giving the largest circles in a plain grid that still fit the available height (ties go to fewer columns).
    static func layout(count: Int, format: ShareCardFormat = .feed4x5, twoLines: Bool = false) -> (columns: Int, cell: CGFloat) {
        if format.isStory { let l = storyLayout(count: count, twoLines: twoLines); return (l.rows.map(\.self).max() ?? 3, l.cell) }
        let a = feedAvailable(twoLines: twoLines)
        var best = (columns: 3, cell: CGFloat(0))
        for c in 3...12 {
            let rows = Int(ceil(Double(max(count, 1)) / Double(c)))
            let cell = min(a.maxCell, floor(a.width / CGFloat(c)), floor(a.height / CGFloat(rows)))
            if cell > best.cell { best = (c, cell) }
        }
        return best
    }

    /// Story: the grid area is 900 pt wide (90 pt side margins, a visible gap to the inner frame) and runs from the compact header (about y = 340,
    /// 400 under a two-line headline) down to the wordmark (y = 1475). The tiles are laid out in rows of nearly equal length (sizes differ by at
    /// most one, the longer rows first and interleaved), each row centred, so the last row is never a lone tile; rows that differ by one tile
    /// are staggered by half a cell and sit 0.9 cell apart (hex packing), equal rows 1.0 apart. Returns the row sizes, the cell size and
    /// the row pitches (in cells) that give the largest circles.
    static func storyLayout(count: Int, twoLines: Bool) -> (rows: [Int], cell: CGFloat, pitches: [CGFloat]) {
        let width: CGFloat = 900, height: CGFloat = twoLines ? 1009 : 1064, maxCell: CGFloat = 260
        var best: (rows: [Int], cell: CGFloat, pitches: [CGFloat])?
        for r in 1...max(1, min(count, 14)) {
            let base = count / r, extra = count % r
            // r rows of base or base + 1 tiles: the longer rows are spread evenly over the rows, first and last included
            // (50 tiles in 9 rows: 6, 5, 6, 5, 6, 5, 6, 5, 6)
            var sizes = [Int](repeating: base, count: r)
            if extra > 0 {
                for k in 0..<extra { sizes[extra == 1 ? 0 : Int((Double(k) * Double(r - 1) / Double(extra - 1)).rounded())] = base + 1 }
            }
            guard let maxLen = sizes.max(), maxLen > 0 else { continue }
            var pitches: [CGFloat] = []
            for k in 0..<(r - 1) { pitches.append(sizes[k] != sizes[k + 1] ? 0.9 : 1.0) }
            let total = 1 + pitches.reduce(0, +)
            let cell = floor(min(maxCell, width / CGFloat(maxLen), height / total))
            if best == nil || cell > best!.cell { best = (sizes, cell, pitches) }
        }
        return best ?? ([count], 100, [])
    }

    /// "N of M <unit>": a unit with " and " breaks after the first part ("Canadian provinces" / "and territories"), both lines centred;
    /// "states" and "countries" stay on one line.
    static func headlines(visited: Int, total: Int, unit: String) -> (String, String?) {
        if let range = unit.range(of: " and ") {
            return ("\(visited) of \(total) \(unit[..<range.lowerBound])", "and " + unit[range.upperBound...])
        }
        return ("\(visited) of \(total) \(unit)", nil)
    }

    var body: some View {
        let (line1, line2) = Self.headlines(visited: data.visited, total: data.total, unit: data.unit)
        let size: CGFloat = line2 == nil ? (format.isStory ? 80 : 72) : (format.isStory ? 66 : 58)
        ShareCardFrame(style: style, format: format, eyebrow: data.title, headline: line1, subline: nil, headlineSize: size,
                       headline2: line2, compactHeader: true) {
            if format.isStory { storyGrid(twoLines: line2 != nil) } else { feedGrid(twoLines: line2 != nil) }
        }
    }

    private func feedGrid(twoLines: Bool) -> some View {
        let (columns, cell) = Self.layout(count: data.regions.count, format: .feed4x5, twoLines: twoLines)
        let rows = stride(from: 0, to: data.regions.count, by: columns).map { Array(data.regions[$0..<min($0 + columns, data.regions.count)]) }
        return VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 0) {
                    ForEach(row) { r in
                        OutlineMedal(shape: r.outline, earned: r.visited, tint: data.tint, size: cell * 0.97).frame(width: cell, height: cell)
                    }
                }
            }
        }
    }

    private func storyGrid(twoLines: Bool) -> some View {
        // 45 to 50 tiles (US states 50, Europe 48) share ONE grid, the one computed for 50: the same rows, tile size and margins; with fewer
        // tiles the last row is simply shorter and centred.
        let n = data.regions.count
        let l = Self.storyLayout(count: (45...50).contains(n) ? 50 : n, twoLines: twoLines)
        var rows: [[ShareCardRegion]] = [], start = 0
        for n in l.rows { rows.append(Array(data.regions[start..<min(start + n, data.regions.count)])); start += n }
        return VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                HStack(spacing: 0) {
                    ForEach(row) { r in
                        OutlineMedal(shape: r.outline, earned: r.visited, tint: data.tint, size: l.cell * 0.97).frame(width: l.cell, height: l.cell)
                    }
                }
                .frame(height: l.cell * (i < l.pitches.count ? l.pitches[i] : 1), alignment: .top)
            }
        }
        .padding(.vertical, 28)   // a little air under the header rule and above the wordmark
    }
}

// MARK: Europe (countries as tiles)

/// One country tile for `ShareCardRegions.europe`: ISO 3166-1 alpha-2 code (as in `Continent`), display name (not drawn, kept for
/// VoiceOver / sorting) and whether the user has visited it.
struct ShareCardCountryTile: Identifiable {
    var code: String
    var name: String
    var visited: Bool
    var id: String { code }
}

extension ShareCardRegions {
    /// The Europe card: the same atlas of outline medals as the US states card, with countries as the units. Pass the countries to show in
    /// the order to draw them (the caller sorts, for example by name; 48 entries today: the catalog's European countries minus Russia). Outlines come from the
    /// same data as the Countries card (`OutlineGeometry.country`); a country without an outline draws the small-country dot. No flags.
    /// Eyebrow "European countries", headline "N of M countries".
    static func europe(countries: [ShareCardCountryTile], geometry: OutlineGeometry? = OutlineGeometry.shared) -> ShareCardRegions {
        ShareCardRegions(title: "European countries", unit: "countries", tint: Theme.collectionEurope,
                         visited: countries.filter(\.visited).count, total: countries.count,
                         regions: countries.map { ShareCardRegion(id: $0.code, outline: geometry?.country($0.code), visited: $0.visited, name: $0.name) })
    }
}

// MARK: Card 5: traveler rank

/// Card 5 data: the traveler rank reduced to plain values (no name, no dates). `nextName` / `pointsToNext` are nil at the top level (Legend).
struct ShareCardRank {
    var level: Int              // 1...7, `TravelerLevel.index`
    var name: String            // `TravelerLevel.name`
    var points: Int
    var progress: Double        // 0...1 towards the next level, 1 at the top level
    var nextName: String?       // `TravelerRank.nextLevel?.name`
    var pointsToNext: Int?      // `TravelerRank.pointsToNext`
    var places: Int
    var countries: Int
    var continents: Int

    init(level: Int, name: String, points: Int, progress: Double, nextName: String?, pointsToNext: Int?, places: Int, countries: Int, continents: Int) {
        self.level = level; self.name = name; self.points = points; self.progress = progress; self.nextName = nextName
        self.pointsToNext = pointsToNext; self.places = places; self.countries = countries; self.continents = continents
    }

    init(_ rank: TravelerRank) {
        self.init(level: rank.level.index, name: rank.level.name, points: rank.points, progress: rank.progress, nextName: rank.nextLevel?.name,
                  pointsToNext: rank.pointsToNext, places: rank.places, countries: rank.countries, continents: rank.continents)
    }
}

/// The rank card: the level name as the headline (no subtitle), the large `RankEmblem`, "N points", a progress bar to the next level with
/// "N points to <Next>" (Legend: a full gold bar and "Top level"), a compact "places · countries · continents" line, the shared wordmark footer.
struct ShareCardRankView: View {
    let data: ShareCardRank
    var style: ShareCardStyle = .light
    var format: ShareCardFormat = .feed4x5

    var body: some View {
        let ink = style == .dark ? PassportPaperTone.midnightBlue.ink : PassportPaperTone.cream.ink
        let top = data.nextName == nil
        ShareCardFrame(style: style, format: format, eyebrow: "My travel passport", headline: data.name, subline: nil, headlineSize: 96) {
            VStack(spacing: format.isStory ? 40 : 28) {
                RankEmblem(level: data.level, size: format.isStory ? 500 : 400)
                Text("\(data.points) \(data.points == 1 ? "point" : "points")").font(headFont(format.isStory ? 64 : 56)).foregroundStyle(ink).monospacedDigit()
                VStack(spacing: 14) {
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(ink.opacity(0.15))
                            Capsule().fill(top ? AnyShapeStyle(LinearGradient(colors: [Theme.passportFoilLight, Theme.passportFoil, Theme.passportFoilShade], startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(Theme.ocean))
                                .frame(width: max(14, g.size.width * min(1, max(0, data.progress))))
                        }
                    }
                    .frame(width: 640, height: 14)
                    Text(top ? "Top level" : "\(data.pointsToNext ?? 0) \(data.pointsToNext == 1 ? "point" : "points") to \(data.nextName ?? "")")
                        .font(labelFont(28)).foregroundStyle(ink.opacity(0.7))
                }
                Text(statsLine).font(labelFont(30, medium: true)).foregroundStyle(ink.opacity(0.85)).lineLimit(1).minimumScaleFactor(0.6)
            }
        }
    }

    private var statsLine: String {
        "\(data.places) \(data.places == 1 ? "place" : "places")  \u{00B7}  \(data.countries) \(data.countries == 1 ? "country" : "countries")  \u{00B7}  \(data.continents) \(data.continents == 1 ? "continent" : "continents")"
    }
}

/// The badge card: the badge medal large on the passport paper, the badge title as the headline and the earned date. Only our own art; no
/// place names, counts or personal data. Feed format.
struct ShareCardBadgeView<Art: View>: View {
    let title: String
    let status: String
    @ViewBuilder let art: (CGFloat) -> Art
    var format: ShareCardFormat = .feed4x5

    var body: some View {
        ShareCardFrame(style: .light, format: format, eyebrow: "I earned a badge", headline: title, subline: status, centreOnCard: !format.isStory) {
            art(format.isStory ? 720 : 640)
        }
    }
}

#if DEBUG
/// Sample data: made-up counts, no real user.
enum ShareCardSamples {
    static func geometry() -> OutlineGeometry? { OutlineGeometry.shared }

    static var interests: ShareCardInterests {
        func ring(_ g: PlaceGroup, _ v: Int, _ t: Int) -> ShareCardInterestRing {
            ShareCardInterestRing(id: g.rawValue, title: g.title, symbol: g.symbol, tint: Theme.color(for: g), visited: v, total: t)
        }
        return ShareCardInterests(places: 128, countries: 23, rings: [
            ring(.nationalParks, 41, 63), ring(.unesco, 17, 1200), ring(.mountains, 12, 180), ring(.lakes, 9, 80),
            ring(.castles, 8, 150), ring(.museums, 6, 100), ring(.lighthouses, 4, 60), ring(.waterfalls, 3, 70),
            ring(.beaches, 3, 40), ring(.airports, 2, 30), ring(.caves, 2, 25), ring(.zoosAndGardens, 1, 50),
        ])
    }

    /// A rank card sample for a level (1...7): points at the middle of the level's span, Legend at 1500.
    static func rank(level: Int) -> ShareCardRank {
        let lv = TravelerLevel(rawValue: min(7, max(1, level))) ?? .beginner
        let points = lv.next.map { (lv.minimumPoints + $0.minimumPoints) / 2 } ?? 1642
        let r = TravelerRank(points: points)
        return ShareCardRank(level: lv.index, name: lv.name, points: points, progress: r.progress, nextName: lv.next?.name, pointsToNext: r.pointsToNext,
                             places: 128, countries: 23, continents: 4)
    }

    static var medals: ShareCardMedals {
        let g = geometry()
        return ShareCardMedals(earnedCount: 14, places: 128, countries: 23, medals: [
            ShareCardMedal(id: "a", title: "All Europe countries", symbol: "", tint: Theme.collectionEurope, level: 1, isCompletion: true, outline: nil),
            ShareCardMedal(id: "b", title: "50 places", symbol: "star.fill", tint: Theme.awardPlaces, level: 5, isCompletion: false, outline: nil),
            ShareCardMedal(id: "c", title: "20 countries", symbol: "flag.fill", tint: Theme.awardCountries, level: 4, isCompletion: false, outline: nil),
            ShareCardMedal(id: "d", title: "Texas", symbol: "", tint: Theme.collectionUS, level: 1, isCompletion: false, outline: g?.subdivision(country: "US", region: "Texas")),
            ShareCardMedal(id: "e", title: "5 continents", symbol: "globe.europe.africa", tint: Theme.awardContinents, level: 1, isCompletion: false, outline: nil),
            ShareCardMedal(id: "f", title: "10 national parks", symbol: "tree", tint: Theme.color(for: .nationalParks), level: 3, isCompletion: false, outline: nil),
            ShareCardMedal(id: "g", title: "First castle", symbol: "shield", tint: Theme.color(for: .castles), level: 1, isCompletion: false, outline: nil),
            ShareCardMedal(id: "h", title: "France", symbol: "", tint: Theme.collectionEurope, level: 1, isCompletion: false, outline: g?.country("FR")),
            ShareCardMedal(id: "i", title: "5 mountains", symbol: "mountain.2", tint: Theme.color(for: .mountains), level: 2, isCompletion: false, outline: nil),
        ])
    }

    static var countries: ShareCardCountries {
        let g = geometry()
        let all: [(String, String, Color, Bool)] = [
            ("europe", "Europe", Theme.collectionEurope, true), ("northAmerica", "North America", Theme.collectionNorthAmerica, true),
            ("asia", "Asia", Theme.collectionAsia, true), ("africa", "Africa", Theme.collectionAfrica, false),
            ("southAmerica", "South America", Theme.collectionSouthAmerica, false), ("oceania", "Oceania", Theme.collectionOceania, true),
        ]
        return ShareCardCountries(countries: 23, countriesTotal: 193, continents: all.map {
            ShareCardContinent(id: $0.0, title: $0.1, outline: g?.continent($0.0), tint: $0.2, visited: $0.3)
        })
    }

    static var states: ShareCardRegions {
        let g = geometry()
        let names = g?.subdivisions["US"]?.keys.sorted() ?? []
        return ShareCardRegions(title: "United States", unit: "states", tint: Theme.collectionUS, visited: 17, total: 50,
                                regions: names.enumerated().map { ShareCardRegion(id: $1, outline: g?.subdivision(country: "US", region: $1), visited: $0 % 3 == 0) })
    }

    static var europe: ShareCardRegions {
        let g = geometry()
        let codes = "AL AD AT BY BE BA BG HR CY CZ DK EE FI FR DE GR HU IS IE IT LV LI LT LU MT MD MC ME NL MK NO PL PT RO RU SM RS SK SI ES SE CH UA GB VA FO GI IM XK".split(separator: " ").map(String.init)
        let visited: Set<String> = ["FR", "UA", "VA"]
        return ShareCardRegions.europe(countries: codes.filter { g?.country($0) != nil || ["VA", "FO", "GI", "IM", "XK"].contains($0) }.map { ShareCardCountryTile(code: $0, name: $0, visited: visited.contains($0)) }, geometry: g)
    }

    static var canada: ShareCardRegions {
        let g = geometry()
        let names = g?.subdivisions["CA"]?.keys.sorted() ?? []
        return ShareCardRegions(title: "Canada", unit: "Canadian provinces and territories", tint: Theme.collectionCanada, visited: 5, total: 13,
                                regions: names.enumerated().map { ShareCardRegion(id: $1, outline: g?.subdivision(country: "CA", region: $1), visited: $0 % 3 == 0) })
    }

    static var australia: ShareCardRegions {
        let g = geometry()
        let names = g?.subdivisions["AU"]?.keys.sorted() ?? []
        return ShareCardRegions(title: "Australia", unit: "Australian states and territories", tint: Theme.collectionAustralia, visited: 3, total: 8,
                                regions: names.enumerated().map { ShareCardRegion(id: $1, outline: g?.subdivision(country: "AU", region: $1), visited: $0 % 3 == 0) })
    }
}

#Preview("Interests") { ShareCardInterestsView(data: ShareCardSamples.interests) }
#Preview("Medals") { ShareCardMedalsView(data: ShareCardSamples.medals) }
#Preview("Countries") { ShareCardCountriesView(data: ShareCardSamples.countries) }
#Preview("US states") { ShareCardRegionsView(data: ShareCardSamples.states) }
#Preview("Interests story") { ShareCardInterestsView(data: ShareCardSamples.interests, format: .story9x16) }
#Preview("Rank") { ShareCardRankView(data: ShareCardSamples.rank(level: 4)) }
#Preview("Rank story") { ShareCardRankView(data: ShareCardSamples.rank(level: 7), format: .story9x16) }
#Preview("Interests dark") { ShareCardInterestsView(data: ShareCardSamples.interests, style: .dark) }
#endif
