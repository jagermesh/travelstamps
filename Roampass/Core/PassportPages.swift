import Foundation

/// One page of the passport booklet: up to `PassportPages.stampsPerPage` stamps of one country.
struct PassportPage: Equatable, Hashable, Identifiable, Sendable {
    let countryCode: String
    /// 1-based position among this country's pages.
    let indexInCountry: Int
    let countInCountry: Int
    let placeIDs: [String]

    var id: String { "\(countryCode)#\(indexInCountry)" }
}

struct PassportBook: Equatable, Sendable {
    let isUnlocked: Bool
    let visitedCount: Int
    let remainingToUnlock: Int
    let pages: [PassportPage]
}

enum PassportPages {
    static let stampsPerPage = 6
    static let unlockThreshold = 1

    /// Distinct visited non-retired catalog places; locked below the threshold (no pages).
    /// A place sits on the page group of its first country code. Countries are ordered by their earliest
    /// dated visit (countries with only undated visits last, then by code); within a country stamps are
    /// ordered by visit date (undated last), then folded name, then id. Duplicate visits use the earliest dated one.
    static func build(visits: [Visit], catalog: Catalog, homeCountry: String) -> PassportBook {
        var dateByPlace: [String: Date?] = [:]
        for v in visits {
            guard let p = catalog.place(id: v.placeID), !p.retired else { continue }
            let key = p.id
            if let existing = dateByPlace[key] {
                if let d = v.visitedAt {
                    if let e = existing { if d < e { dateByPlace[key] = .some(d) } }
                    else { dateByPlace[key] = .some(d) }
                }
            } else {
                dateByPlace[key] = .some(v.visitedAt)
            }
        }
        let count = dateByPlace.count
        let unlocked = count >= unlockThreshold
        guard unlocked else {
            return PassportBook(isUnlocked: false, visitedCount: count,
                                remainingToUnlock: max(0, unlockThreshold - count), pages: [])
        }

        struct Stamp { let place: Place; let key: String; let date: Date? }
        var byCountry: [String: [Stamp]] = [:]
        for (id, date) in dateByPlace {
            guard let p = catalog.place(id: id), let code = p.primaryCountry(home: homeCountry) else { continue }
            byCountry[code, default: []].append(Stamp(place: p, key: Catalog.fold(p.name), date: date))
        }
        func before(_ a: Stamp, _ b: Stamp) -> Bool {
            switch (a.date, b.date) {
            case let (x?, y?) where x != y: return x < y
            case (.some, nil): return true
            case (nil, .some): return false
            default: break
            }
            if a.key != b.key { return a.key < b.key }
            return a.place.id < b.place.id
        }
        let ordered = byCountry.map { (code: $0.key, stamps: $0.value.sorted(by: before)) }
            .sorted { a, b in
                let da = a.stamps.compactMap(\.date).min(), db = b.stamps.compactMap(\.date).min()
                switch (da, db) {
                case let (x?, y?) where x != y: return x < y
                case (.some, nil): return true
                case (nil, .some): return false
                default: return a.code < b.code
                }
            }
        var pages: [PassportPage] = []
        for entry in ordered {
            let ids = entry.stamps.map(\.place.id)
            let chunks = stride(from: 0, to: ids.count, by: stampsPerPage).map { Array(ids[$0..<min($0 + stampsPerPage, ids.count)]) }
            for (i, chunk) in chunks.enumerated() {
                pages.append(PassportPage(countryCode: entry.code, indexInCountry: i + 1,
                                          countInCountry: chunks.count, placeIDs: chunk))
            }
        }
        return PassportBook(isUnlocked: true, visitedCount: count, remainingToUnlock: 0, pages: pages)
    }
}
