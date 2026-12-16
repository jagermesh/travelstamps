import Foundation

/// The pure parts of "Send a Postcard": style, ink choice, title fitting, message limit, dates and country names.
/// Plain Swift (no SwiftUI / UIKit); the screen that draws the postcard comes later.
enum PostcardStyle: String, CaseIterable, Codable, Sendable {
    case gallery, panorama
    static let `default`: PostcardStyle = .gallery

    /// Restores a saved style: the old names migrate ("minimal" is gallery, "vintage" is panorama); nil, "passport" and anything
    /// unknown fall back to the default.
    init(storedValue: String?) {
        switch storedValue {
        case "minimal": self = .gallery
        case "vintage": self = .panorama
        default: self = storedValue.flatMap(PostcardStyle.init(rawValue:)) ?? .default
        }
    }
}

/// Ink for the text over the image area: cream on dark pictures, navy on light ones.
enum PostcardInk: Equatable, Sendable {
    case cream, navy

    /// Luminance is clamped to 0...1. Below 0.45 is cream, above 0.55 navy; inside the band 0.45...0.55 the previous
    /// ink is kept (no flicker); with no previous ink the midpoint decides (< 0.5 cream, >= 0.5 navy).
    static func choose(luminance: Double, previous: PostcardInk? = nil) -> PostcardInk {
        let l = min(1, max(0, luminance))
        if l < 0.45 { return .cream }
        if l > 0.55 { return .navy }
        if let previous { return previous }
        return l < 0.5 ? .cream : .navy
    }
}

struct PostcardTitle: Equatable, Sendable {
    /// One to three non-empty, trimmed lines holding the whole name.
    let lines: [String]
    /// 1.0 down to 0.6: the text size relative to the full size.
    let sizeFactor: Double
}

struct PostcardMessage: Equatable, Sendable {
    let text: String
    let wasTruncated: Bool
}

enum PostcardText {
    static let maxMessageLength = 140

    // MARK: Type line

    /// Case, diacritics, hyphens and dashes are ignored; runs of spaces collapse.
    private static func fold(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).uppercased()
            .map { "-–—".contains($0) ? " " : $0 }.map(String.init).joined()
            .split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    /// The upper-cased type ("NATIONAL PARK") shown under the title, or nil when the name already says it (or it is empty).
    static func typeLine(placeName: String, typeName: String) -> String? {
        let type = typeName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !type.isEmpty else { return nil }
        let folded = fold(type)
        if !folded.isEmpty, fold(placeName).contains(folded) { return nil }
        return type.uppercased()
    }

    // MARK: Title

    private struct Token { var text: String; var spaceBefore: Bool }

    /// Words, with a break opportunity after a space and after a hyphen or dash (which stays at the end of its line).
    private static func tokens(_ name: String) -> [Token] {
        var out: [Token] = []
        var current = ""
        var space = false
        func flush() { if !current.isEmpty { out.append(Token(text: current, spaceBefore: space)); current = ""; space = false } }
        for ch in name {
            if ch.isWhitespace { flush(); space = true }
            else {
                current.append(ch)
                if "-–—".contains(ch) { flush() }
            }
        }
        flush()
        return out
    }

    private static func render(_ ts: ArraySlice<Token>) -> String {
        var s = ""
        for (i, t) in ts.enumerated() { s += (i > 0 && t.spaceBefore ? " " : "") + t.text }
        return s
    }

    /// Splits `ts` into at most `maxLines` lines at token boundaries. With `limit`, every line must fit it; without, the
    /// split just minimises the longest line. Fewest lines first, then the shortest longest line, then the most even lines.
    private static func bestSplit(_ ts: [Token], maxLines: Int, limit: Int?, exactLines: Int? = nil) -> [String]? {
        let n = ts.count
        var best: (lines: [String], key: (Int, Int, Int))?
        func consider(_ cuts: [Int]) {
            var lines: [String] = []
            var start = 0
            for c in cuts + [n] { lines.append(render(ts[start..<c])); start = c }
            let lengths = lines.map(\.count)
            let longest = lengths.max() ?? 0
            if let limit, longest > limit { return }
            let key = (lines.count, longest, longest - (lengths.min() ?? 0))
            if best == nil || key < best!.key { best = (lines, key) }
        }
        let counts = exactLines.map { [$0] } ?? Array(1...maxLines)
        for lines in counts where lines <= n || lines == 1 {
            switch lines {
            case 1: consider([])
            case 2: if n >= 2 { for a in 1..<n { consider([a]) } }
            default: if n >= 3 { for a in 1..<(n - 1) { for b in (a + 1)..<n { consider([a, b]) } } }
            }
            if exactLines == nil, best != nil { break }   // the fewest lines that fit
        }
        return best?.lines
    }

    private static let factors: [Double] = [1.0, 0.95, 0.9, 0.85, 0.8, 0.75, 0.7, 0.65, 0.6]

    /// Fits a name into one to three lines of at most `maxCharsPerLine` characters at full size, breaking only at spaces and
    /// after hyphens or dashes, shrinking the text down to 0.6 when needed. Nothing is dropped: a name that does not fit even
    /// then goes on three lines at 0.6, and a single word longer than a line is split into pieces.
    static func fitTitle(_ name: String, maxCharsPerLine: Int) -> PostcardTitle {
        let ts = tokens(name)
        guard !ts.isEmpty else { return PostcardTitle(lines: [name.trimmingCharacters(in: .whitespacesAndNewlines)], sizeFactor: 1.0) }
        let maxChars = max(1, maxCharsPerLine)
        for factor in factors {
            let budget = Int((Double(maxChars) / factor + 1e-9).rounded(.down))
            if let lines = bestSplit(ts, maxLines: 3, limit: budget) { return PostcardTitle(lines: lines, sizeFactor: factor) }
        }
        // Nothing fits at any size: 0.6, long words cut into even pieces, then the three most even lines.
        let budget = Int((Double(maxChars) / 0.6 + 1e-9).rounded(.down))
        var pieces: [Token] = []
        for t in ts {
            if t.text.count <= budget { pieces.append(t); continue }
            let chars = Array(t.text)
            let parts = Int((Double(chars.count) / Double(budget)).rounded(.up))
            let size = Int((Double(chars.count) / Double(parts)).rounded(.up))
            for (i, start) in stride(from: 0, to: chars.count, by: size).enumerated() {
                pieces.append(Token(text: String(chars[start..<min(start + size, chars.count)]), spaceBefore: i == 0 ? t.spaceBefore : false))
            }
        }
        if let lines = bestSplit(pieces, maxLines: 3, limit: budget) { return PostcardTitle(lines: lines, sizeFactor: 0.6) }
        let lines = bestSplit(pieces, maxLines: 3, limit: nil, exactLines: min(3, pieces.count))
            ?? [render(pieces[...])]
        return PostcardTitle(lines: lines, sizeFactor: 0.6)
    }

    // MARK: Date, message, countries

    /// The visit date in the locale's medium style (no time) in the given time zone.
    static func visitDate(_ date: Date, locale: Locale, timeZone: TimeZone) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.timeZone = timeZone
        f.dateStyle = .medium
        f.timeStyle = .none
        return f.string(from: date)
    }

    /// Trimmed, kept whole up to 140 characters (grapheme clusters), else cut there and reported as truncated.
    static func message(_ raw: String) -> PostcardMessage {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.count <= maxMessageLength { return PostcardMessage(text: text, wasTruncated: false) }
        return PostcardMessage(text: String(text.prefix(maxMessageLength)), wasTruncated: true)
    }

    /// The postcard date line: the visit date in the calendar's time zone, nil when the visit date is unknown.
    static func dateLine(visitDate date: Date?, locale: Locale, calendar: Calendar) -> String? {
        date.map { visitDate($0, locale: locale, timeZone: calendar.timeZone) }
    }

    /// "Region, Country · Country": the trimmed region before the countries. A region equal to one of the shown country names
    /// (case and diacritics ignored) or blank is left out; with no countries the region stands alone.
    static func locationLine(region: String?, codes: [String], locale: Locale) -> String {
        let countries = countryLine(codes: codes, locale: locale)
        let r = (region ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !r.isEmpty else { return countries }
        func fold(_ s: String) -> String { s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil) }
        let names = countries.components(separatedBy: " · ").map(fold)
        if names.contains(fold(r)) { return countries }
        return countries.isEmpty ? r : "\(r), \(countries)"
    }

    /// Every country in order, localized, duplicates dropped, joined with " · "; an unknown code is shown as it is.
    static func countryLine(codes: [String], locale: Locale) -> String {
        var seen = Set<String>()
        var names: [String] = []
        for code in codes {
            let upper = code.trimmingCharacters(in: .whitespaces).uppercased()
            guard !upper.isEmpty, seen.insert(upper).inserted else { continue }
            names.append(locale.localizedString(forRegionCode: upper) ?? upper)
        }
        return names.joined(separator: " · ")
    }
}
