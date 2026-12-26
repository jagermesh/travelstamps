import Foundation

/// The part of a visit that decides what Home and Passport list. Notes and inscriptions are not part of it,
/// so editing them does not retrigger a recomputation.
struct VisitKey: Hashable, Sendable {
    let placeID: String
    let visitedAt: Date?
    let createdAt: Date
    /// A check-in changes what the cards show, so it must retrigger the snapshots too.
    var checkedInAt: Date? = nil
}

extension Visit {
    var key: VisitKey { VisitKey(placeID: placeID, visitedAt: visitedAt, createdAt: createdAt, checkedInAt: checkedInAt) }
}

/// A month of the Journey timeline (or the final "Date unknown" group). `places` are newest visit first.
struct JourneyMonth: Identifiable, Sendable {
    let id: String
    let title: String
    let places: [Place]
}

/// Everything the Journey screen shows, computed once per input change off the main thread.
struct DashboardSnapshot: Sendable {
    struct Input: Hashable, Sendable {
        var scope: Scope
        var home: String
        var keys: Set<VisitKey>
    }

    /// What this snapshot was computed for.
    var input: Input
    /// The visits of the listed places, as they were when computed (never the live ones).
    var visitedVisits: [String: Visit]
    /// Visited places in scope.
    var places: Int
    var countries: Int
    /// Distinct continents of the visited places' primary countries (Continent.of).
    var continents: Int
    /// The "N of M places explored" figures behind the single bar (visited / total listed places of the scope).
    var summary: ProgressSummary
    /// Groups in which at least one visited place of the scope lies, all groups counted (Settings' switches ignored).
    var groupsPresent: [Category]
    /// Newest month first, then "Date unknown". Months come from `visitedAt` only, never from the creation date.
    var months: [JourneyMonth]
    /// The four most recently earned medals (series and collection medals, worldwide), newest first; behind the summary card's third page.
    var latestAwards: [Award] = []

    static func compute(_ input: Input, visits visitList: [Visit], catalog: Catalog, calendar: Calendar = .current) -> DashboardSnapshot {
        let visits = Dictionary(visitList.map { ($0.placeID, $0) }, uniquingKeysWith: { a, _ in a })
        let collected = catalog.places(in: input.scope, homeCountry: input.home, kind: nil, query: "", enabled: [], includingCountryOnly: true,
                                    visitedIDs: Set(visitList.map(\.placeID)))
            .filter { visits[$0.id] != nil }
        let continents = Set(collected.compactMap { p in
            p.primaryCountry(home: input.home).flatMap { Continent.of(countryCode: $0) }
        }).count

        // Dated places by visit date (newest first), grouped by calendar month; undated ones last, newest created first.
        let dated = collected.filter { visits[$0.id]?.visitedAt != nil }.sorted {
            let l = visits[$0.id]!.visitedAt!, r = visits[$1.id]!.visitedAt!
            return l == r ? $0.id < $1.id : l > r
        }
        var months: [JourneyMonth] = []
        var currentKey = "", bucket: [Place] = [], currentTitle = ""
        func flush() { if !bucket.isEmpty { months.append(JourneyMonth(id: currentKey, title: currentTitle, places: bucket)) } }
        for p in dated {
            let date = visits[p.id]!.visitedAt!
            let c = calendar.dateComponents([.year, .month], from: date)
            let key = "\(c.year ?? 0)-\(c.month ?? 0)"
            if key != currentKey {
                flush()
                currentKey = key; bucket = []
                currentTitle = date.formatted(Date.FormatStyle(calendar: calendar).month(.wide).year())
            }
            bucket.append(p)
        }
        flush()
        let undated = collected.filter { visits[$0.id]?.visitedAt == nil }.sorted {
            let l = visits[$0.id]!.createdAt, r = visits[$1.id]!.createdAt
            return l == r ? $0.id < $1.id : l > r
        }
        if !undated.isEmpty { months.append(JourneyMonth(id: "unknown", title: "Date unknown", places: undated)) }

        // A visited place shows every category it belongs to, rated or not.
        var present = Set<Category>()
        for p in collected { present.formUnion(p.categories) }
        // The "N of M places explored" figures never include the Cities layer (the summary is computed without the enabled set), so no
        // Settings toggle is part of the input and none recomputes the Journey.
        let summary = Progress.summary(catalog: catalog, visits: visitList, scope: input.scope, homeCountry: input.home)
        return DashboardSnapshot(
            input: input,
            visitedVisits: Dictionary(uniqueKeysWithValues: collected.compactMap { p in visits[p.id].map { (p.id, $0) } }),
            places: collected.count,
            countries: Set(collected.compactMap { $0.primaryCountry(home: input.home) }).count,
            continents: continents,
            summary: summary,
            groupsPresent: Category.allCases.filter(present.contains),
            months: months,
            latestAwards: latestAwards(visits: visitList, catalog: catalog, home: input.home))
    }

    private static func latestAwards(visits: [Visit], catalog: Catalog, home: String) -> [Award] {
        var earned = Awards.compute(visits: visits, catalog: catalog, homeCountry: home).flatMap(\.earned)
        earned += Awards.collections(visits: visits, catalog: catalog, homeCountry: home).flatMap(\.earned)
        return Array(earned.filter { $0.earnedAt != nil }
            .sorted { ($0.earnedAt ?? .distantPast, $1.id) > ($1.earnedAt ?? .distantPast, $0.id) }.prefix(4))
    }
}

/// Search results computed off the main thread; see `SearchView`.
struct PlaceQuery: Hashable, Sendable {
    var scope: Scope
    var home: String
    var group: Category?
    /// The categories the user turned on: the one visibility rule of every list.
    var enabled: Set<Category> = []
    var text: String
    /// Ids of the series umbrellas the user has visited (`Catalog.visitedUmbrellaIDs`): they are listed like any place.
    var visitedUmbrellas: Set<String> = []
    /// `true` (the map) lists only featured places; Explore passes `false` and lists every place by rating.
    var featuredOnly: Bool = false

    /// Waits 250 ms for typing to settle (not for an empty query), then filters off the main thread.
    /// Returns nil when cancelled while waiting.
    static func run(_ query: PlaceQuery, catalog: Catalog) async -> [Place]? {
        if !query.text.isEmpty {
            try? await Task.sleep(for: .milliseconds(250))
            if Task.isCancelled { return nil }
        }
        let result = await Task.detached(priority: .userInitiated) {
            if let group = query.group {
                return catalog.places(in: query.scope, homeCountry: query.home, group: group, query: query.text,
                                      featuredOnly: query.featuredOnly, enabled: query.enabled,
                                      visitedIDs: query.visitedUmbrellas)
            }
            return catalog.places(in: query.scope, homeCountry: query.home, kind: nil, query: query.text,
                                  featuredOnly: query.featuredOnly, enabled: query.enabled,
                                  visitedIDs: query.visitedUmbrellas)
        }.value
        return Task.isCancelled ? nil : result
    }
}
