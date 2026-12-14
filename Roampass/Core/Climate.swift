import Foundation

/// Latitude band of a place, used to pick generic artwork.
enum Climate: String, CaseIterable, Sendable {
    case polar, boreal, temperate, subtropical, tropical

    /// Bands by absolute latitude: <23 tropical, <35 subtropical, <50 temperate, <66 boreal, else polar.
    /// Out-of-range values (including infinities) are polar; NaN is temperate.
    static func climate(latitude: Double) -> Climate {
        if latitude.isNaN { return .temperate }
        let a = abs(latitude)
        if a < 23 { return .tropical }
        if a < 35 { return .subtropical }
        if a < 50 { return .temperate }
        if a < 66 { return .boreal }
        return .polar
    }

    /// Position from cold to warm.
    fileprivate var order: Int { Climate.allCases.firstIndex(of: self) ?? 2 }
}

extension Place {
    var climate: Climate { Climate.climate(latitude: latitude) }
}

/// A generic artwork pick: art category, climate actually used, and the variant number from the file list.
struct GenericArtChoice: Equatable, Sendable {
    let biome: String
    let climate: Climate
    let variant: Int

    /// Catalog biome (or alias) to art category; nil when no generic art exists for it.
    private static let categories: [String: String] = [
        "forest": "forest", "mountain": "mountain", "desert": "desert", "glacier": "glacier",
        "volcano": "volcano", "city": "city", "cave": "cave", "historic": "historic", "monument": "monument", "lake": "lake", "wetland": "wetland",
        "canyon": "canyon", "river": "canyon", "waterfall": "canyon",
        "plains": "plains", "grassland": "plains", "savanna": "plains",
        "coast": "coast", "island": "coast", "beach": "coast",
    ]

    /// `available` maps `"<category>_<climate>"` to variant numbers. Uses the exact climate if present,
    /// else the nearest climate that has variants. Ties go to the climate nearer temperate; wanted
    /// temperate with only the two equidistant neighbours available picks the colder one.
    static func pick(biome: String, climate: Climate, placeID: String,
                     available: [String: [Int]]) -> GenericArtChoice? {
        guard let category = categories[biome] else { return nil }
        return pick(category: category, climate: climate, placeID: placeID, available: available)
    }

    /// Skyscrapers (subtype exactly "skyscraper") use the "skyscraper" art category with their own climate; when no
    /// skyscraper art exists at all they fall back to their biome's category. Every other place picks by biome.
    static func pick(for place: Place, available: [String: [Int]]) -> GenericArtChoice? {
        if place.subtype == "skyscraper",
           let choice = pick(category: "skyscraper", climate: place.climate, placeID: place.id, available: available) {
            return choice
        }
        return pick(biome: place.biome.rawValue, climate: place.climate, placeID: place.id, available: available)
    }

    private static func pick(category: String, climate: Climate, placeID: String,
                             available: [String: [Int]]) -> GenericArtChoice? {
        var best: (climate: Climate, dist: Int, temperateDist: Int)?
        for c in Climate.allCases {
            guard let list = available["\(category)_\(c.rawValue)"], !list.isEmpty else { continue }
            let cand = (climate: c, dist: abs(c.order - climate.order), temperateDist: abs(c.order - Climate.temperate.order))
            if let b = best {
                if cand.dist > b.dist { continue }
                if cand.dist == b.dist && cand.temperateDist >= b.temperateDist { continue }  // cold-to-warm scan keeps colder on full tie
            }
            best = cand
        }
        guard let chosen = best?.climate, let list = available["\(category)_\(chosen.rawValue)"] else { return nil }
        let index = Int(fnv1a(placeID) % UInt64(list.count))
        return GenericArtChoice(biome: category, climate: chosen, variant: list[index])
    }

    /// FNV-1a 64-bit over UTF-8 bytes. Stable across launches (never Swift's `Hasher`).
    static func fnv1a(_ s: String) -> UInt64 {
        var h: UInt64 = 14695981039346656037
        for b in s.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        return h
    }
}

/// Parses generic artwork file names `<biome>_<climate>_<NN>.png|heic` (variant 1...99, one or two digits).
struct GenericArtName: Equatable, Sendable {
    let biome: String
    let climate: Climate
    let variant: Int

    static func parse(_ name: String) -> GenericArtName? {
        guard let dot = name.lastIndex(of: ".") else { return nil }
        let ext = name[name.index(after: dot)...].lowercased()
        guard ext == "png" || ext == "heic" else { return nil }
        let parts = name[..<dot].split(separator: "_", omittingEmptySubsequences: false)
        guard parts.count == 3, !parts[0].isEmpty, let climate = Climate(rawValue: String(parts[1])) else { return nil }
        let digits = parts[2].utf8
        guard (1...2).contains(digits.count), digits.allSatisfy({ $0 >= 48 && $0 <= 57 }),
              let v = Int(parts[2]), v >= 1 else { return nil }
        return GenericArtName(biome: String(parts[0]), climate: climate, variant: v)
    }
}
