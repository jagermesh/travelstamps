import Foundation

/// Everything the Awards screen shows, computed once per input change off the main thread.
struct AwardsSnapshot: Sendable {
    struct Input: Hashable, Sendable {
        var scope: Scope
        /// The real Home country (primary-country rule for medals and the journal).
        var home: String
        /// The country the Progress rings are scoped to (Home, or the chosen country).
        var progressHome: String
        var keys: Set<VisitKey>
        /// Whether the Cities layer (`regionalCities`) is switched on: the only Settings choice that reaches the rings, so the only one
        /// that recomputes the snapshot.
        var citiesLayer = false
        var tips: [TipRecord] = []
        /// Completion medals remembered by the `CompletionLedger`.
        var remembered: [RememberedCompletion] = []
    }
    struct Month: Identifiable, Sendable {
        let id: String      // "2026-11"
        let title: String   // "November 2026"
        let events: [ActivityEvent]
    }

    var input: Input
    var awards: [AwardSeriesResult]
    /// The nine collections (always present, in `CollectionID` order).
    var collections: [AwardCollection]
    var groups: [GroupProgress]
    var months: [Month]
    var hasVisits: Bool
    /// Places per category, with the series umbrellas the visits reveal (the denominators of the category sections).
    var interestTotals: [Category: Int]

    static func compute(_ input: Input, visits: [Visit], catalog: Catalog) -> AwardsSnapshot {
        let awards = Awards.compute(visits: visits, catalog: catalog, homeCountry: input.home,
                                     tips: input.tips, remembered: input.remembered)
        let collections = Awards.collections(visits: visits, catalog: catalog, homeCountry: input.home, remembered: input.remembered)
        let events = ActivityJournal.build(visits: visits, catalog: catalog, homeCountry: input.home,
                                         tips: input.tips, remembered: input.remembered)
        let summary = Progress.summary(catalog: catalog, visits: visits, scope: input.scope, homeCountry: input.progressHome,
                                       enabled: input.citiesLayer ? [.regionalCities] : [])
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("MMMM yyyy")
        var months: [Month] = []
        var current: (key: String, title: String, events: [ActivityEvent])?
        for e in events {
            let c = calendar.dateComponents([.year, .month], from: e.date)
            let key = "\(c.year ?? 0)-\(c.month ?? 0)"
            if current?.key != key {
                if let done = current { months.append(Month(id: done.key, title: done.title, events: done.events)) }
                current = (key, formatter.string(from: e.date), [])
            }
            current?.events.append(e)
        }
        if let done = current { months.append(Month(id: done.key, title: done.title, events: done.events)) }
        return AwardsSnapshot(input: input, awards: awards, collections: collections, groups: summary.groups, months: months, hasVisits: !events.isEmpty,
                              interestTotals: catalog.interestTotals(visitedIDs: Set(visits.map(\.placeID))))
    }
}
