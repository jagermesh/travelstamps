import Foundation

/// A season of a place's seasonal art (`<id>_<season>` files). Declared in calendar order, so `allCases` is the wrap-around order.
enum Season: String, CaseIterable, Sendable {
    case spring, summer, fall, winter

    /// The five file words, lowercase only; "autumn" is an alias of fall. Anything else is nil.
    init?(token: String) {
        switch token {
        case "spring": self = .spring
        case "summer": self = .summer
        case "fall", "autumn": self = .fall
        case "winter": self = .winter
        default: return nil
        }
    }

    /// Meteorological season of the calendar's local day: Dec-Feb winter, Mar-May spring, Jun-Aug summer, Sep-Nov fall, swapped
    /// south of the equator. Nil in the tropics (|latitude| < 15), for NaN and for |latitude| > 90.
    static func of(date: Date, latitude: Double, calendar: Calendar) -> Season? {
        guard !latitude.isNaN, abs(latitude) <= 90, abs(latitude) >= 15 else { return nil }
        let north: Season
        switch calendar.component(.month, from: date) {
        case 12, 1, 2: north = .winter
        case 3, 4, 5: north = .spring
        case 6, 7, 8: north = .summer
        default: north = .fall
        }
        guard latitude < 0 else { return north }
        switch north {
        case .winter: return .summer
        case .summer: return .winter
        case .spring: return .fall
        case .fall: return .spring
        }
    }
}

/// A place art file name split into the place key and its season.
struct PlaceArtName: Equatable {
    let placeKey: String
    let season: Season?

    /// Strips one known extension (png, heic, jpg, jpeg, any case); a trailing underscore token that is a season word, with
    /// something non-empty before it, is the season. Everything else is the key as it is.
    static func parse(fileName: String) -> PlaceArtName {
        var name = fileName
        if let dot = name.lastIndex(of: "."), ["png", "heic", "jpg", "jpeg"].contains(name[name.index(after: dot)...].lowercased()) {
            name = String(name[..<dot])
        }
        if let us = name.lastIndex(of: "_"), us != name.startIndex,
           let season = Season(token: String(name[name.index(after: us)...])) {
            return PlaceArtName(placeKey: String(name[..<us]), season: season)
        }
        return PlaceArtName(placeKey: name, season: nil)
    }
}

enum SeasonalArtChoice {
    enum Choice: Hashable { case season(Season), base }

    /// 64-bit FNV-1a over the UTF-8 bytes.
    static func fnv1a(_ s: String) -> UInt64 {
        var h: UInt64 = 0xcbf29ce484222325
        for b in s.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        return h
    }

    private static func ordered(_ available: Set<Season>) -> [Season] { Season.allCases.filter(available.contains) }

    /// The wanted season when available, else the base, else a stable pseudo-random available season, else nil.
    static func pick(available: Set<Season>, hasBase: Bool, wanted: Season?, seed: String) -> Choice? {
        if let wanted, available.contains(wanted) { return .season(wanted) }
        if hasBase { return .base }
        let list = ordered(available)
        guard !list.isEmpty else { return nil }
        return .season(list[Int(fnv1a(seed) % UInt64(list.count))])
    }

    /// Every picture of the place, the first one equal to `pick`.
    static func gallery(available: Set<Season>, hasBase: Bool, wanted: Season?, seed: String) -> [Choice] {
        let list = ordered(available)
        if list.isEmpty { return hasBase ? [.base] : [] }
        if let wanted, available.contains(wanted) {
            let i = list.firstIndex(of: wanted)!
            return (list[i...] + list[..<i]).map { .season($0) }
        }
        if hasBase { return [.base] + list.map { .season($0) } }
        let start = Int(fnv1a(seed) % UInt64(list.count))
        return (list[start...] + list[..<start]).map { .season($0) }
    }
}

enum SeasonalArtDate {
    /// The visit date when known, else today.
    static func resolve(visitDate: Date?, today: Date) -> Date { visitDate ?? today }
}
