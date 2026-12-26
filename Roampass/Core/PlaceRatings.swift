import Foundation

/// Which rating axis applies: worldwide or one country, with or without one group (any category).
struct RatingContext: Hashable, Sendable {
    var country: String?
    var group: Category?
    init(country: String? = nil, group: Category? = nil) {
        self.country = country
        self.group = group
    }
}

/// The four contextual ratings of a place (scale 0-10). An unknown key is nil, never 0 and never another axis.
struct PlaceRatings: Hashable, Sendable {
    var global: Double?
    var country: [String: Double]
    var interest: [Category: Double]
    var countryInterest: [String: [Category: Double]]

    init(global: Double? = nil, country: [String: Double] = [:], interest: [Category: Double] = [:],
         countryInterest: [String: [Category: Double]] = [:]) {
        self.global = global
        self.country = country
        self.interest = interest
        self.countryInterest = countryInterest
    }

    /// The score for exactly this context; nil when unknown (no fallback to another axis). A stored 0 is a score.
    /// The highest score over ALL the rows (global, every country, every category, every country + category); a stored 0 is a score;
    /// nil when there is no row at all.
    var best: Double? {
        var top = global
        func take(_ v: Double) { top = top.map { max($0, v) } ?? v }
        country.values.forEach(take)
        interest.values.forEach(take)
        for byGroup in countryInterest.values { byGroup.values.forEach(take) }
        return top
    }

    func score(for context: RatingContext) -> Double? {
        switch (context.country, context.group) {
        case (nil, nil): return global
        case let (c?, nil): return country[c]
        case let (nil, g?): return interest[g]
        case let (c?, g?): return countryInterest[c]?[g]
        }
    }
}

/// "3/10": the 1-based position of a place in an ordered list and the list size.
struct RatingRank: Hashable, Sendable {
    let position: Int
    let total: Int
    var label: String { "\(position)/\(total)" }
}

enum RatingOrder {
    /// Score descending, unknown last; ties by folded name, then id. Each place once; nothing is filtered.
    static func ordered(_ places: [Place], context: RatingContext) -> [Place] {
        var seen = Set<String>()
        var items: [(place: Place, score: Double?, name: String)] = []
        for p in places where seen.insert(p.id).inserted {
            items.append((p, p.rps?.score(for: context), Catalog.fold(p.name)))
        }
        items.sort { a, b in
            switch (a.score, b.score) {
            case let (x?, y?): if x != y { return x > y }
            case (.some, nil): return true
            case (nil, .some): return false
            case (nil, nil): break
            }
            if a.name != b.name { return a.name < b.name }
            return a.place.id < b.place.id
        }
        return items.map(\.place)
    }

    /// The place's position in `ordered`; nil when it is not in the list.
    static func rank(of place: Place, in ordered: [Place]) -> RatingRank? {
        guard let i = ordered.firstIndex(where: { $0.id == place.id }) else { return nil }
        return RatingRank(position: i + 1, total: ordered.count)
    }
}
