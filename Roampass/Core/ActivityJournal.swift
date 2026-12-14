import Foundation

/// One line of the activity journal. Never stored: derived from the visits.
struct ActivityEvent: Hashable, Identifiable, Sendable {
    enum Kind: Hashable, Sendable {
        case visited(placeID: String)
        case newCountry(code: String)
        case award(id: String)

        fileprivate var rank: Int {
            switch self { case .award: return 0; case .newCountry: return 1; case .visited: return 2 }
        }
    }
    /// Unique and stable: "visited:<place>", "country:<code>", "award:<award id>".
    let id: String
    let date: Date
    let kind: Kind
    /// True only on `.visited` events whose (merged) visit was created by an on-site check-in; never changes counts.
    let checkedIn: Bool

    init(id: String, date: Date, kind: Kind, checkedIn: Bool = false) {
        self.id = id
        self.date = date
        self.kind = kind
        self.checkedIn = checkedIn
    }
}

enum ActivityJournal {
    /// Visited places, first visit to each primary country and earned medals, newest first; on one day:
    /// awards (by id), then new country, then visited, then by id.
    static func build(visits: [Visit], catalog: Catalog, homeCountry: String,
                      interests _: Set<Interest> = [], hiddenBase _: Set<PlaceGroup> = []) -> [ActivityEvent] {
        let dated = Awards.datedVisits(visits, catalog: catalog, homeCountry: homeCountry)
        var events: [ActivityEvent] = []
        var seenCountries = Set<String>()
        let checkedIn = Set(visits.filter { $0.checkedInAt != nil }.map(\.placeID))
        for v in dated {
            events.append(ActivityEvent(id: "visited:\(v.place.id)", date: v.date, kind: .visited(placeID: v.place.id),
                                        checkedIn: checkedIn.contains(v.place.id)))
            if let code = v.country, seenCountries.insert(code).inserted {
                events.append(ActivityEvent(id: "country:\(code)", date: v.date, kind: .newCountry(code: code)))
            }
        }
        for series in Awards.compute(dated: dated) {
            for a in series.earned {
                guard let date = a.earnedAt else { continue }
                events.append(ActivityEvent(id: "award:\(a.id)", date: date, kind: .award(id: a.id)))
            }
        }
        events.sort { a, b in
            if a.date != b.date { return a.date > b.date }
            if a.kind.rank != b.kind.rank { return a.kind.rank < b.kind.rank }
            return a.id < b.id
        }
        return events
    }
}
