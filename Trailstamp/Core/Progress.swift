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
}

enum Progress {
    /// Visited / total in scope. Retired, unknown and out-of-scope places are not counted; each place once.
    static func summary(catalog: Catalog, visits: [Visit], scope: Scope, homeCountry: String) -> ProgressSummary {
        let inScope = catalog.places(in: scope, homeCountry: homeCountry, kind: nil, query: "")
        let visitedIDs = Set(visits.map(\.placeID))
        let kinds = PlaceKind.allCases.compactMap { kind -> KindProgress? in
            let ofKind = inScope.filter { $0.kind == kind }
            guard !ofKind.isEmpty else { return nil }
            return KindProgress(kind: kind, visited: ofKind.filter { visitedIDs.contains($0.id) }.count, total: ofKind.count)
        }
        return ProgressSummary(visited: kinds.reduce(0) { $0 + $1.visited },
                               total: kinds.reduce(0) { $0 + $1.total }, kinds: kinds)
    }
}
