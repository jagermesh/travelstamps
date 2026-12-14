import Foundation

/// The part of a visit that decides what Home and Passport list. Notes and inscriptions are not part of it,
/// so editing them does not retrigger a recomputation.
struct VisitKey: Hashable, Sendable {
    let placeID: String
    let visitedAt: Date?
    let createdAt: Date
}

extension Visit {
    var key: VisitKey { VisitKey(placeID: placeID, visitedAt: visitedAt, createdAt: createdAt) }
}

/// Everything the Home screen shows, computed once per input change off the main thread.
struct DashboardSnapshot: Sendable {
    struct Input: Hashable, Sendable {
        var scope: Scope
        var home: String
        var keys: Set<VisitKey>
    }

    /// What this snapshot was computed for.
    var input: Input
    /// The visits of the listed `visited` places, as they were when computed (never the live ones).
    var visitedVisits: [String: Visit]
    var inScopeIsEmpty: Bool
    var summary: ProgressSummary
    var countries: Int
    var thisYear: Int
    var visited: [Place]
    var suggestions: [Place]

    static func compute(_ input: Input, visits visitList: [Visit], catalog: Catalog, now: Date = Date()) -> DashboardSnapshot {
        let visits = Dictionary(uniqueKeysWithValues: visitList.map { ($0.placeID, $0) })
        let inScope = catalog.places(in: input.scope, homeCountry: input.home, kind: nil, query: "")
        let collected = inScope.filter { visits[$0.id] != nil }
        let visitedAll = collected.sorted {
            let lhs = visits[$0.id]?.visitedAt ?? visits[$0.id]?.createdAt ?? .distantPast
            let rhs = visits[$1.id]?.visitedAt ?? visits[$1.id]?.createdAt ?? .distantPast
            return lhs == rhs ? $0.id < $1.id : lhs > rhs
        }
        let summary = Progress.summary(catalog: catalog, visits: visitList, scope: input.scope, homeCountry: input.home)
        let year = Calendar.current.component(.year, from: now)
        let thisYear = collected.filter {
            visits[$0.id]?.visitedAt.map { Calendar.current.component(.year, from: $0) == year } ?? false
        }.count
        return DashboardSnapshot(
            input: input,
            visitedVisits: Dictionary(uniqueKeysWithValues: visitedAll.compactMap { p in visits[p.id].map { (p.id, $0) } }),
            inScopeIsEmpty: inScope.isEmpty,
            summary: summary,
            countries: Set(collected.flatMap(\.countryCodes)).count,
            thisYear: thisYear,
            visited: visitedAll,
            suggestions: suggested(catalog: catalog, visits: visits, scope: input.scope, home: input.home))
    }

    /// The six most popular unvisited places in scope.
    private static func suggested(catalog: Catalog, visits: [String: Visit], scope: Scope, home: String) -> [Place] {
        catalog.popular(in: scope, homeCountry: home, kind: nil, limit: 6, excluding: Set(visits.keys))
    }
}

/// Search results computed off the main thread; see `SearchView` and `GroupListView`.
struct PlaceQuery: Hashable, Sendable {
    var scope: Scope
    var home: String
    var kind: PlaceKind?
    var text: String
    /// Empty-query browsing lists only featured places; a typed query searches everything.
    var featuredOnly: Bool = false

    /// Waits 250 ms for typing to settle (not for an empty query), then filters off the main thread.
    /// Returns nil when cancelled while waiting.
    static func run(_ query: PlaceQuery, catalog: Catalog) async -> [Place]? {
        if !query.text.isEmpty {
            try? await Task.sleep(for: .milliseconds(250))
            if Task.isCancelled { return nil }
        }
        let result = await Task.detached(priority: .userInitiated) {
            catalog.places(in: query.scope, homeCountry: query.home, kind: query.kind, query: query.text,
                           featuredOnly: query.featuredOnly)
        }.value
        return Task.isCancelled ? nil : result
    }
}
