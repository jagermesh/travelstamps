import Foundation

struct KindProgress: Hashable, Sendable {
    let kind: PlaceKind
    let visited: Int
    let total: Int
}

struct ProgressSummary: Hashable, Sendable {
    let visited: Int
    let total: Int
    let kinds: [KindProgress]
    /// Distinct visited non-featured places in scope; not part of `visited` / `total`.
    let extraVisited: Int

    init(visited: Int, total: Int, kinds: [KindProgress], extraVisited: Int = 0) {
        self.visited = visited
        self.total = total
        self.kinds = kinds
        self.extraVisited = extraVisited
    }
}

enum Progress {
    /// Visited / total in scope. Only featured places count toward visited / total; visits to non-featured places go to `extraVisited`. Retired, unknown and out-of-scope places are not counted; each place once.
    static func summary(catalog: Catalog, visits: [Visit], scope: Scope, homeCountry: String) -> ProgressSummary {
        var visitedByKind: [PlaceKind: Int] = [:]
        var extra = 0
        var seen = Set<String>()
        for v in visits where seen.insert(v.placeID).inserted {
            if let kind = catalog.activeKind(ofID: v.placeID, in: scope, homeCountry: homeCountry) {
                if catalog.place(id: v.placeID)?.isFeatured == true { visitedByKind[kind, default: 0] += 1 } else { extra += 1 }
            }
        }
        let kinds = PlaceKind.allCases.compactMap { kind -> KindProgress? in
            let total = catalog.featuredCount(in: scope, homeCountry: homeCountry, kind: kind)
            guard total > 0 else { return nil }
            return KindProgress(kind: kind, visited: visitedByKind[kind] ?? 0, total: total)
        }
        return ProgressSummary(visited: kinds.reduce(0) { $0 + $1.visited },
                               total: kinds.reduce(0) { $0 + $1.total }, kinds: kinds, extraVisited: extra)
    }
}
