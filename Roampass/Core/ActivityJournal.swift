import Foundation

/// A tip the user left (tip jar). Only the transaction id, the date and the product id: no price, name or account.
struct TipRecord: Hashable, Sendable {
    let id: String
    let date: Date
    let tierID: String

    init(id: String, date: Date, tierID: String) {
        self.id = id
        self.date = date
        self.tierID = tierID
    }
}

/// One line of the activity journal. Never stored: derived from the visits.
struct ActivityEvent: Hashable, Identifiable, Sendable {
    enum Kind: Hashable, Sendable {
        case visited(placeID: String)
        case newCountry(code: String)
        case award(id: String)
        case checkedIn(placeID: String)
        case tip(id: String)

        fileprivate var rank: Int {
            switch self { case .award: return 0; case .newCountry: return 1; case .visited: return 2; case .checkedIn: return 3; case .tip: return 4 }
        }
    }
    /// Unique and stable: "visited:<place>", "checkin:<place>", "country:<code>", "award:<award id>", "tip:<transaction id>".
    let id: String
    let date: Date
    let kind: Kind
    /// The tip product id; set on tip events only.
    var tierID: String? = nil
}

enum ActivityJournal {
    /// Visited places, first visit to each primary country and earned medals, newest first; on one day:
    /// awards (by id), then new country, then visited, then checked in, then by id. A place with a check-in also gets a
    /// `checkin:<place>` event dated by its earliest `checkedInAt` (known, non-retired places only).
    static func build(visits: [Visit], catalog: Catalog, homeCountry: String,
                      interests _: Set<Interest> = [], hiddenBase _: Set<PlaceGroup> = [],
                      tips: [TipRecord] = [], remembered: [RememberedCompletion] = []) -> [ActivityEvent] {
        let dated = Awards.datedVisits(visits, catalog: catalog, homeCountry: homeCountry)
        var events: [ActivityEvent] = []
        var seenCountries = Set<String>()
        var checkedInAt: [String: Date] = [:]
        for v in visits {
            if let d = v.checkedInAt {
                let key = catalog.canonicalID(v.placeID)
                checkedInAt[key] = min(checkedInAt[key] ?? d, d)
            }
        }
        for v in dated {
            events.append(ActivityEvent(id: "visited:\(v.place.id)", date: v.date, kind: .visited(placeID: v.place.id)))
            if let d = checkedInAt[v.place.id] {
                events.append(ActivityEvent(id: "checkin:\(v.place.id)", date: d, kind: .checkedIn(placeID: v.place.id)))
            }
            if let code = v.country, seenCountries.insert(code).inserted {
                events.append(ActivityEvent(id: "country:\(code)", date: v.date, kind: .newCountry(code: code)))
            }
        }
        let earned = Awards.compute(dated: dated, catalog: catalog, homeCountry: homeCountry, tips: tips, remembered: remembered)
            .flatMap(\.earned) + Awards.collections(dated: dated, remembered: remembered).flatMap(\.earned)
        for a in earned {
            guard let date = a.earnedAt else { continue }
            events.append(ActivityEvent(id: "award:\(a.id)", date: date, kind: .award(id: a.id)))
        }
        // Tips: one event per distinct transaction id (the first given wins), independent of scope and Settings.
        var seenTips = Set<String>()
        for t in tips where seenTips.insert(t.id).inserted {
            events.append(ActivityEvent(id: "tip:\(t.id)", date: t.date, kind: .tip(id: t.id), tierID: t.tierID))
        }
        events.sort { a, b in
            if a.date != b.date { return a.date > b.date }
            if a.kind.rank != b.kind.rank { return a.kind.rank < b.kind.rank }
            return a.id < b.id
        }
        return events
    }

    /// True once the user has left at least one tip.
    static func isSupporter(_ tips: [TipRecord]) -> Bool { !tips.isEmpty }
}
