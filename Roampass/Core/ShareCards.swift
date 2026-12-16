import Foundation

/// One interest group as the Interests share card needs it.
struct ShareRingInput: Equatable, Sendable {
    let id: String
    let title: String
    let visited: Int
    let total: Int
}

/// One earned award as the Medals share card needs it.
struct ShareMedalInput: Equatable, Sendable {
    let id: String
    let level: Int
    let isCompletion: Bool
    let earnedDate: Date?
}

struct ShareMedalSelection: Equatable, Sendable {
    let medals: [ShareMedalInput]
    /// All earned awards, not only the ones shown.
    let earnedCount: Int
}

/// The regions atlases of the Regions card.
enum ShareRegion: CaseIterable, Hashable, Sendable {
    case usStates, canada, australia, europe

    /// The single country of a subdivision atlas; "" for the Europe atlas (use `countryCodes` / `isContinentAtlas`).
    var countryCode: String {
        switch self {
        case .usStates: "US"
        case .canada: "CA"
        case .australia: "AU"
        case .europe: ""
        }
    }

    /// Every country whose visit makes the card available.
    var countryCodes: [String] {
        switch self {
        case .europe: Continent.europe.countryCodes
        default: [countryCode]
        }
    }

    /// Countries left off the share card only (every other screen still counts them).
    var excludedCountryCodes: [String] { self == .europe ? ["RU"] : [] }

    /// The countries the share card uses: `countryCodes` minus `excludedCountryCodes` (case-insensitive).
    var shareCountryCodes: [String] {
        let out = Set(excludedCountryCodes.map { $0.uppercased() })
        return countryCodes.filter { !out.contains($0.uppercased()) }
    }

    /// True when the tiles are countries (Europe), false for the subdivision atlases.
    var isContinentAtlas: Bool { self == .europe }
}

struct ShareAtlasTile: Equatable, Sendable {
    let code: String
    let visited: Bool
}

struct ShareContinentAtlas: Equatable, Sendable {
    let tiles: [ShareAtlasTile]
    let visited: Int
    let total: Int
}

enum ShareCardKind: Hashable, Sendable {
    case interests, medals, countries, regions(ShareRegion)
}

enum ShareCards {
    static let maxRings = 8
    /// The Story format has room for more rings than the Feed.
    static let maxStoryRings = 12
    static let maxMedals = 9

    /// Only groups with a visit, most visited first, then title (case-insensitive), then id; at most `limit` (default 8, never more
    /// than 12); nil when none or when `limit` is not positive.
    static func interestRings(_ groups: [ShareRingInput], limit: Int = ShareCards.maxRings) -> [ShareRingInput]? {
        guard limit > 0 else { return nil }
        let visited = groups.filter { $0.visited > 0 }.sorted {
            if $0.visited != $1.visited { return $0.visited > $1.visited }
            let a = $0.title.lowercased(), b = $1.title.lowercased()
            if a != b { return a < b }
            return $0.id < $1.id
        }
        return visited.isEmpty ? nil : Array(visited.prefix(min(limit, maxStoryRings)))
    }

    /// Completions first, then higher level, then newest (undated last), then id; at most 9; nil when nothing is earned.
    static func medals(_ earned: [ShareMedalInput]) -> ShareMedalSelection? {
        guard !earned.isEmpty else { return nil }
        let sorted = earned.sorted {
            if $0.isCompletion != $1.isCompletion { return $0.isCompletion }
            if $0.level != $1.level { return $0.level > $1.level }
            switch ($0.earnedDate, $1.earnedDate) {
            case let (a?, b?): if a != b { return a > b }
            case (_?, nil): return true
            case (nil, _?): return false
            case (nil, nil): break
            }
            return $0.id < $1.id
        }
        return ShareMedalSelection(medals: Array(sorted.prefix(maxMedals)), earnedCount: earned.count)
    }

    static func countriesAvailable(visitedCountries: Int) -> Bool { visitedCountries >= 1 }

    static func regionsAvailable(visitsByCountry: [String: Int]) -> [ShareRegion] {
        let upper = Dictionary(visitsByCountry.map { ($0.key.uppercased(), $0.value) }, uniquingKeysWith: +)
        return ShareRegion.allCases.filter { r in r.shareCountryCodes.contains { (upper[$0] ?? 0) >= 1 } }
    }

    /// The tiles of a continent atlas: the catalog's countries inside the region, by code; nil for a subdivision atlas and without a visited tile.
    static func continentAtlas(_ region: ShareRegion, catalogCountryCodes: [String], visitsByCountry: [String: Int]) -> ShareContinentAtlas? {
        guard region.isContinentAtlas else { return nil }
        let inRegion = Set(region.shareCountryCodes)
        let codes = Set(catalogCountryCodes.map { $0.uppercased() }).filter(inRegion.contains).sorted()
        let upper = Dictionary(visitsByCountry.map { ($0.key.uppercased(), $0.value) }, uniquingKeysWith: +)
        let tiles = codes.map { ShareAtlasTile(code: $0, visited: (upper[$0] ?? 0) >= 1) }
        let visited = tiles.filter(\.visited).count
        return visited == 0 ? nil : ShareContinentAtlas(tiles: tiles, visited: visited, total: tiles.count)
    }

    /// Interests, Medals, Countries, then the regions, each only when available; empty without any visit.
    static func available(interestGroups: [ShareRingInput], earnedAwards: [ShareMedalInput], visitedCountries: Int,
                          visitsByCountry: [String: Int], totalVisits: Int) -> [ShareCardKind] {
        guard totalVisits > 0 else { return [] }
        var out: [ShareCardKind] = []
        if interestRings(interestGroups) != nil { out.append(.interests) }
        if medals(earnedAwards) != nil { out.append(.medals) }
        if countriesAvailable(visitedCountries: visitedCountries) { out.append(.countries) }
        out += regionsAvailable(visitsByCountry: visitsByCountry).map { .regions($0) }
        return out
    }
}

struct ShareCaptionCounts: Equatable, Sendable {
    var places = 0, countries = 0, badges = 0, interests = 0, regionVisited = 0, regionTotal = 0
}

enum ShareCaption {
    /// "My travels so far: ... Roampass: Travel Passport", plus the App Store URL on its own line when there is one.
    static func text(kind: ShareCardKind, counts c: ShareCaptionCounts, appStoreURL: URL?) -> String {
        func n(_ v: Int) -> Int { max(0, v) }
        func plural(_ v: Int, _ one: String, _ many: String) -> String { "\(n(v)) \(n(v) == 1 ? one : many)" }
        let middle: String
        switch kind {
        case .countries: middle = "\(plural(c.places, "place", "places")) in \(plural(c.countries, "country", "countries"))"
        case .interests: middle = "\(plural(c.places, "place", "places")) across \(plural(c.interests, "interest", "interests"))"
        case .medals: middle = "\(plural(c.badges, "badge", "badges")) earned"
        case .regions(let r):
            let label: String
            switch r {
            case .usStates: label = "US states"
            case .canada: label = "Canadian provinces and territories"
            case .australia: label = "Australian states and territories"
            case .europe: label = "European countries"
            }
            middle = "\(n(c.regionVisited)) of \(n(c.regionTotal)) \(label)"
        }
        let body = "My travels so far: \(middle). Roampass: Travel Passport"
        return appStoreURL.map { body + "\n" + $0.absoluteString } ?? body
    }
}

/// Sharing one visited place: the caption, the short summary under the picture and the credit that must travel with that text.
enum PlaceShareText {
    private static let head = "I visited "
    private static let tail = ". Roampass: Travel Passport"

    /// "I visited <name>. Roampass: Travel Passport", plus the URL on its own line. The name is trimmed with its whitespace collapsed; a
    /// long name is cut at a word boundary (or hard) and ends with "…" so the caption stays under 200 characters.
    static func caption(placeName: String, appStoreURL: URL?) -> String {
        var name = placeName.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        if name.isEmpty { return head.dropLast() + " a place" + tail + urlLine(appStoreURL) }
        let urlLength = appStoreURL.map { 1 + $0.absoluteString.count } ?? 0
        let room = 199 - urlLength - head.count - tail.count
        if name.count > room {
            let chars = Array(name)
            let limit = max(1, room - 1)
            var cut = limit
            if chars.count > limit, !chars[limit].isWhitespace, let space = chars[..<limit].lastIndex(where: { $0.isWhitespace }) { cut = space }
            name = String(chars[..<cut]).trimmingCharacters(in: .whitespaces) + "…"
        }
        return head + name + tail + urlLine(appStoreURL)
    }

    private static func urlLine(_ url: URL?) -> String { url.map { "\n" + $0.absoluteString } ?? "" }

    private static let abbreviations: Set<String> = ["st", "mt", "ft", "dr", "mr", "mrs", "ms", "jr", "sr", "vs", "co", "inc", "ltd",
                                                     "prof", "gen", "capt", "col", "lt", "sgt", "rev", "hon"]
    private static let closers: Set<Character> = ["\"", "'", ")", "]", "”", "’", "»"]
    private static let openers: Set<Character> = ["\"", "'", "(", "[", "“", "‘", "«"]

    /// The summary cut at the last sentence end at or below `limit` characters; see the tests for the rules.
    static func summary(from raw: String?, limit: Int = 220) -> String? {
        guard let raw, limit >= 1 else { return nil }
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let chars = Array(text)
        if chars.count <= limit { return text }

        var best: Int?
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if c == "." || c == "!" || c == "?" {
                var end = i + 1
                while end < chars.count, closers.contains(chars[end]) { end += 1 }
                let atBoundary = end == chars.count || chars[end].isWhitespace
                if atBoundary, !(c == "." && isAbbreviation(chars, periodAt: i)) {
                    if end <= limit { best = end }
                }
                i = max(i + 1, end)
                if end > limit { break }
                continue
            }
            i += 1
        }
        if let best { return String(chars[..<best]).trimmingCharacters(in: .whitespacesAndNewlines) }

        let room = max(0, limit - 1)
        var cut = room
        if chars.count > room, room > 0, !chars[room].isWhitespace, let space = chars[..<room].lastIndex(where: { $0.isWhitespace }) { cut = space }
        return String(chars[..<cut]).trimmingCharacters(in: .whitespaces) + "…"
    }

    private static func isAbbreviation(_ chars: [Character], periodAt i: Int) -> Bool {
        var start = i
        while start > 0, !chars[start - 1].isWhitespace, !openers.contains(chars[start - 1]) { start -= 1 }
        let token = String(chars[start..<i])
        guard !token.isEmpty else { return false }
        if token.contains(".") { return true }                                        // dotted acronym: U.S., D.C.
        if token.count == 1, token.first!.isLetter { return true }                    // an initial: J.
        let lower = token.lowercased()
        if abbreviations.contains(lower) { return true }
        if lower == "no" {                                                            // "No. 8"
            var j = i + 1
            while j < chars.count, chars[j].isWhitespace { j += 1 }
            return j < chars.count && chars[j].isNumber
        }
        return false
    }

    /// Wikipedia -> "Text from Wikipedia, CC BY-SA 4.0"; otherwise National Park Service -> "National Park Service"; else nil.
    static func credit(forSources sources: [Attribution]) -> String? {
        let names = sources.map { $0.name.trimmingCharacters(in: .whitespaces).lowercased() }
        if names.contains("wikipedia") { return "Text from Wikipedia, CC BY-SA 4.0" }
        if names.contains("national park service") { return "National Park Service" }
        return nil
    }

    /// The summary and its credit; nil when either is missing (text is never shown without its attribution).
    static func summaryWithCredit(summary raw: String?, sources: [Attribution], limit: Int = 220) -> (summary: String, credit: String)? {
        guard let s = summary(from: raw, limit: limit), let c = credit(forSources: sources) else { return nil }
        return (s, c)
    }
}
