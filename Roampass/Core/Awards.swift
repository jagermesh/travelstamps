import Foundation

/// One medal. Never stored: computed from the visits (see `Awards.compute`).
struct Award: Hashable, Identifiable, Sendable {
    struct Progress: Hashable, Sendable { let current: Int; let target: Int }
    /// "places.25", "checkins.10", "countries.5", "countries.all", "continents.europe", "continents.all", "firsts.nationalParks",
    /// "curiosity.all", "interest.castles.10", "interest.castles.all"; "continents.next" is the locked continent medal and
    /// "curiosity.next" the locked Curiosity medal.
    let id: String
    let series: AwardSeries
    /// Nil for a locked (next) medal.
    let earnedAt: Date?
    let progress: Progress
    /// True for the "all of it" medals: countries.all, continents.all, curiosity.all / curiosity.next and interest.*.all
    /// (earned or locked).
    var isCompletion: Bool = false
}

enum AwardSeries: String, CaseIterable, Sendable {
    case places
    /// Distinct places with a check-in (see `Visit.checkedInAt`), dated by the check-in times.
    case checkIns
    case countries, continents
    case firsts
    /// One visit in every one of the 21 place groups (5 base groups and the 16 award interests).
    case curiosity
    /// One series per `Interest` (see `AwardSeriesResult.interest`).
    case interest
    /// The per-item collection medals (see `AwardCollection`); never returned by `Awards.compute`, never archived.
    case collection
    /// The single "Trail Companion" badge for leaving a tip; listed only once earned.
    case supporter
}

/// The medals of one series: the earned ones (oldest first) and the one locked medal to go for, if any.
struct AwardSeriesResult: Hashable, Sendable {
    let series: AwardSeries
    let earned: [Award]
    let next: Award?
    /// The interest of an `.interest` series; nil for the others.
    var interest: Interest? = nil

    /// Earned medals that stay in the main Awards area: the highest tier of a tiered series, everything of the others.
    var current: [Award] { split.current }
    /// Earned medals superseded by a higher medal of the same series (shown under "Archived"), in `earned` order.
    var archived: [Award] { split.archived }

    /// A view only: `earned` and `next` are untouched. Tiered series (places, check-ins, countries, each interest):
    /// the highest earned medal (a completion medal is above every threshold) stays, the lower ones are archived. Continents
    /// are equal tiers and are archived only once "continents.all" is earned. Firsts, Curiosity and the supporter badge are
    /// never split.
    private var split: (current: [Award], archived: [Award]) {
        switch series {
        case .places, .checkIns, .countries, .interest:
            guard earned.count > 1, let top = earned.max(by: { Self.rank($0) < Self.rank($1) }) else { return (earned, []) }
            return (earned.filter { $0.id == top.id }, earned.filter { $0.id != top.id })
        case .continents:
            guard let all = earned.first(where: { $0.isCompletion }) else { return (earned, []) }
            return ([all], earned.filter { $0.id != all.id })
        case .firsts, .curiosity, .collection, .supporter:
            return (earned, [])
        }
    }

    private static func rank(_ a: Award) -> (Int, Int) { (a.isCompletion ? 1 : 0, a.progress.target) }
}

extension Awards {
    /// Every archived medal of the results, newest first; the same day by series order, then by id.
    static func archived(in results: [AwardSeriesResult]) -> [Award] {
        let order = Dictionary(uniqueKeysWithValues: AwardSeries.allCases.enumerated().map { ($1, $0) })
        return results.flatMap(\.archived).sorted { a, b in
            let (x, y) = (a.earnedAt ?? .distantPast, b.earnedAt ?? .distantPast)
            if x != y { return x > y }
            if a.series != b.series { return order[a.series]! < order[b.series]! }
            return a.id < b.id
        }
    }
}

/// The 50 states of the United States (English names as in the catalog `region`). No District of Columbia or territories.
enum USStates {
    static let names: [String] = ["Alabama", "Alaska", "Arizona", "Arkansas", "California", "Colorado", "Connecticut", "Delaware",
        "Florida", "Georgia", "Hawaii", "Idaho", "Illinois", "Indiana", "Iowa", "Kansas", "Kentucky", "Louisiana", "Maine",
        "Maryland", "Massachusetts", "Michigan", "Minnesota", "Mississippi", "Missouri", "Montana", "Nebraska", "Nevada",
        "New Hampshire", "New Jersey", "New Mexico", "New York", "North Carolina", "North Dakota", "Ohio", "Oklahoma", "Oregon",
        "Pennsylvania", "Rhode Island", "South Carolina", "South Dakota", "Tennessee", "Texas", "Utah", "Vermont", "Virginia",
        "Washington", "West Virginia", "Wisconsin", "Wyoming"]
    static let set = Set(names)
}

/// One visited place with its date; the common input of awards and the journal.
struct DatedVisit: Sendable {
    let place: Place
    let date: Date
    /// `Place.primaryCountry(home:)`.
    let country: String?
    /// The earliest check-in of the place over its visits, if any.
    var checkedInAt: Date? = nil
}

/// A completion medal the user has earned once, kept so it never disappears when the catalog grows (the Store persists it).
struct RememberedCompletion: Hashable, Sendable {
    let id: String
    let date: Date

    /// Union by id, the earliest date wins, sorted by id: idempotent, commutative and associative (iCloud sync merge).
    static func merged(_ a: [RememberedCompletion], _ b: [RememberedCompletion]) -> [RememberedCompletion] {
        var best: [String: Date] = [:]
        for r in a + b { best[r.id] = min(best[r.id] ?? r.date, r.date) }
        return best.map { RememberedCompletion(id: $0.key, date: $0.value) }.sorted { $0.id < $1.id }
    }
}

enum Awards {
    static let placeThresholds = [1, 5, 10, 25, 50, 100, 250, 500, 1000]
    static let checkInThresholds = [1, 5, 10, 25, 50, 100]
    /// Offered only while strictly below the number of countries in the catalog; "all" closes the series.
    static let countryThresholds = [3, 5, 10, 25, 50, 100, 200]
    /// Offered only while strictly below the number of places of the interest; "all" closes the series.
    static let interestThresholds = [1, 5, 10, 25, 50, 100, 200]
    static let supporterID = "supporter.trailCompanion"

    /// Distinct, non-retired, known places with their date (`visitedAt ?? createdAt`, earliest over duplicate visits),
    /// sorted by date then place id. One pass over the visits plus one sort.
    static func datedVisits(_ visits: [Visit], catalog: Catalog, homeCountry: String) -> [DatedVisit] {
        var earliest: [String: Date] = [:]
        var checkIn: [String: Date] = [:]
        for v in visits {
            let key = catalog.canonicalID(v.placeID)
            if let c = v.checkedInAt, c < (checkIn[key] ?? .distantFuture) { checkIn[key] = c }
            let d = v.visitedAt ?? v.createdAt
            if let e = earliest[key], e <= d { continue }
            earliest[key] = d
        }
        var result: [DatedVisit] = []
        result.reserveCapacity(earliest.count)
        for (id, date) in earliest {
            guard let p = catalog.place(id: id), !p.retired else { continue }
            result.append(DatedVisit(place: p, date: date, country: p.primaryCountry(home: homeCountry), checkedInAt: checkIn[id]))
        }
        result.sort { $0.date == $1.date ? $0.place.id < $1.place.id : $0.date < $1.date }
        return result
    }

    /// Medals earned by `visits`, worldwide (scope and featured flags do not matter). Series order is `AwardSeries.allCases`.
    static func compute(visits: [Visit], catalog: Catalog, homeCountry: String,
                        interests _: Set<Interest> = [], hiddenBase _: Set<PlaceGroup> = [],
                        tips: [TipRecord] = [], remembered: [RememberedCompletion] = []) -> [AwardSeriesResult] {
        compute(dated: datedVisits(visits, catalog: catalog, homeCountry: homeCountry), catalog: catalog,
                homeCountry: homeCountry, tips: tips, remembered: remembered)
    }

    /// The completion medals earned by computation whose id is not in `remembered`, with the computed date, sorted by id:
    /// what the Store should remember.
    static func newlyCompleted(visits: [Visit], catalog: Catalog, homeCountry: String,
                               remembered: [RememberedCompletion]) -> [RememberedCompletion] {
        let known = Set(remembered.map(\.id))
        var out: [RememberedCompletion] = []
        let dated = datedVisits(visits, catalog: catalog, homeCountry: homeCountry)
        let earned = compute(dated: dated, catalog: catalog, homeCountry: homeCountry).flatMap(\.earned)
            + collections(dated: dated).flatMap(\.earned)
        for a in earned where a.isCompletion && !known.contains(a.id) {
            if let date = a.earnedAt { out.append(RememberedCompletion(id: a.id, date: date)) }
        }
        return out.sorted { $0.id < $1.id }
    }

    /// Independent of the enabled groups: `interests` and `hiddenBase` are accepted for source compatibility and ignored.
    /// Every series except `.supporter` is always present: places, check-ins, countries, continents, firsts, curiosity,
    /// then one series per interest in `Interest` order. The completion totals (countries, places per interest) come from
    /// `catalog`: non-retired places only, any featured flag; countries are the distinct `primaryCountry(home:)` codes.
    static func compute(dated: [DatedVisit], catalog: Catalog, homeCountry: String,
                        interests _: Set<Interest> = [], hiddenBase _: Set<PlaceGroup> = [],
                        tips: [TipRecord] = [], remembered: [RememberedCompletion] = []) -> [AwardSeriesResult] {
        // Single pass over the date-sorted places.
        var placeDates: [Date] = []
        var checkInDates: [Date] = []
        var countryFirst: [String: Date] = [:]
        var countryDates: [Date] = []
        var continentFirst: [Continent: Date] = [:]
        var groupFirst: [PlaceGroup: Date] = [:]
        var unescoFirst: Date?
        var curiosityFirst: [PlaceGroup: Date] = [:]
        var interestDates: [Interest: [Date]] = [:]
        for v in dated {
            for i in v.place.interests { interestDates[i, default: []].append(v.date) }
            placeDates.append(v.date)
            if let c = v.checkedInAt { checkInDates.append(c) }
            if let code = v.country {
                if countryFirst[code] == nil { countryFirst[code] = v.date; countryDates.append(v.date) }
                if let c = Continent.of(countryCode: code), continentFirst[c] == nil { continentFirst[c] = v.date }
            }
            // A city or capital has no base group: it covers neither firsts nor the Curiosity base group.
            if v.place.hasBaseGroup {
                let g = v.place.group
                if groupFirst[g] == nil { groupFirst[g] = v.date }
                if curiosityFirst[g] == nil { curiosityFirst[g] = v.date }
            }
            if unescoFirst == nil, v.place.interests.contains(.unesco) { unescoFirst = v.date }
            for i in v.place.interests {
                if let ig = PlaceGroup(rawValue: i.rawValue), curiosityFirst[ig] == nil { curiosityFirst[ig] = v.date }
            }
        }
        checkInDates.sort()

        // An umbrella counts only when visited (countries) and an unvisited non-featured place never counts: the visits are the input.
        let seenUmbrellas = Set(dated.filter(\.place.umbrella).map(\.place.id))
        // Every visited place goes in: a visited non-featured place joins the denominators of its interests (a visit never drops out).
        let interestTotals = catalog.interestTotals(visitedIDs: Set(dated.map(\.place.id)))
        let countryTotal = catalog.countryTotal(home: homeCountry, visitedIDs: seenUmbrellas)

        let memory = remembered.isEmpty ? [:] : RememberedCompletion.merged(remembered, []).reduce(into: [String: Date]()) { $0[$1.id] = $1.date }
        var result = [
            thresholdSeries(.places, thresholds: placeThresholds, dates: placeDates),
            thresholdSeries(.checkIns, thresholds: checkInThresholds, dates: checkInDates, idPrefix: "checkins"),
            remember(completionSeries(.countries, thresholds: countryThresholds, dates: countryDates, total: countryTotal,
                                      idPrefix: "countries", allID: "countries.all"), "countries.all", total: countryTotal, memory),
            remember(continents(continentFirst), "continents.all", total: medalContinents.count, memory),
            firsts(groupFirst, unescoFirst: unescoFirst, hiddenBase: []),
            remember(curiosity(curiosityFirst), "curiosity.all", total: PlaceGroup.curiosityGroups.count, memory),
        ]
        for i in Interest.awardInterests {
            var r = completionSeries(.interest, thresholds: interestThresholds, dates: interestDates[i] ?? [],
                                     total: interestTotals[i] ?? 0, idPrefix: "interest.\(i.rawValue)",
                                     allID: "interest.\(i.rawValue).all")
            r = remember(r, "interest.\(i.rawValue).all", total: interestTotals[i] ?? 0, memory)
            r.interest = i
            result.append(r)
        }
        // One supporter badge once there is any tip, dated by the earliest; no count, tier or amount, never listed locked.
        if let first = tips.map(\.date).min() {
            result.append(AwardSeriesResult(series: .supporter, earned: [
                Award(id: supporterID, series: .supporter, earnedAt: first, progress: .init(current: 1, target: 1))], next: nil))
        }
        return result
    }

    /// A remembered completion medal is earned with the remembered date (the earlier of it and the computed date) even when the
    /// grown catalog no longer satisfies it, always as the last medal of its series; its locked form goes away. Nothing is added
    /// for a series that cannot have the medal (no places or countries at all).
    private static func remember(_ series: AwardSeriesResult, _ id: String, total: Int, _ memory: [String: Date]) -> AwardSeriesResult {
        guard let date = memory[id], total > 0 else { return series }
        var earned = series.earned
        var next = series.next
        if let i = earned.firstIndex(where: { $0.id == id }) {
            let old = earned.remove(at: i)
            earned.append(Award(id: id, series: old.series, earnedAt: min(date, old.earnedAt ?? date), progress: old.progress, isCompletion: true))
        } else {
            earned.append(Award(id: id, series: series.series, earnedAt: date, progress: .init(current: total, target: total), isCompletion: true))
        }
        if let n = next, n.id == id || n.id == "continents.next" || n.id == "curiosity.next" { next = nil }
        var out = AwardSeriesResult(series: series.series, earned: earned, next: next)
        out.interest = series.interest
        return out
    }

    /// Thresholds strictly below `total`, then the completion medal "all" for `total` (dated by the visit that reached it).
    /// No medals at all when `total` is 0. `dates` are ascending.
    private static func completionSeries(_ series: AwardSeries, thresholds: [Int], dates: [Date], total: Int,
                                         idPrefix: String, allID: String) -> AwardSeriesResult {
        guard total > 0 else { return AwardSeriesResult(series: series, earned: [], next: nil) }
        let count = min(dates.count, total)
        var earned: [Award] = []
        var next: Award?
        for t in thresholds where t < total {
            if count >= t {
                earned.append(Award(id: "\(idPrefix).\(t)", series: series, earnedAt: dates[t - 1], progress: .init(current: t, target: t)))
            } else {
                next = Award(id: "\(idPrefix).\(t)", series: series, earnedAt: nil, progress: .init(current: count, target: t))
                break
            }
        }
        if next == nil {
            if count >= total {
                earned.append(Award(id: allID, series: series, earnedAt: dates[total - 1],
                                    progress: .init(current: total, target: total), isCompletion: true))
            } else {
                next = Award(id: allID, series: series, earnedAt: nil, progress: .init(current: count, target: total), isCompletion: true)
            }
        }
        return AwardSeriesResult(series: series, earned: earned, next: next)
    }

    /// One visit in each of the 21 groups: "curiosity.all" dated by the last group to be covered, else the locked
    /// "curiosity.next".
    private static func curiosity(_ first: [PlaceGroup: Date]) -> AwardSeriesResult {
        let total = PlaceGroup.curiosityGroups.count
        let covered = PlaceGroup.curiosityGroups.compactMap { first[$0] }
        if covered.count == total, let last = covered.max() {
            return AwardSeriesResult(series: .curiosity, earned: [
                Award(id: "curiosity.all", series: .curiosity, earnedAt: last, progress: .init(current: total, target: total), isCompletion: true)],
                                     next: nil)
        }
        return AwardSeriesResult(series: .curiosity, earned: [], next: Award(
            id: "curiosity.next", series: .curiosity, earnedAt: nil, progress: .init(current: covered.count, target: total), isCompletion: true))
    }

    /// `dates` are ascending: the medal for threshold n is earned on `dates[n - 1]`.
    private static func thresholdSeries(_ series: AwardSeries, thresholds: [Int], dates: [Date],
                                        idPrefix: String? = nil) -> AwardSeriesResult {
        var earned: [Award] = []
        var next: Award?
        for t in thresholds {
            let id = "\(idPrefix ?? series.rawValue).\(t)"
            if dates.count >= t {
                earned.append(Award(id: id, series: series, earnedAt: dates[t - 1], progress: .init(current: t, target: t)))
            } else {
                next = Award(id: id, series: series, earnedAt: nil, progress: .init(current: dates.count, target: t))
                break
            }
        }
        return AwardSeriesResult(series: series, earned: earned, next: next)
    }

    /// Continents with a medal. Antarctica is left out until the catalog has Antarctic places: add it to the series then.
    static let medalContinents: [Continent] = Continent.allCases.filter { $0 != .antarctica }

    private static func continents(_ first: [Continent: Date]) -> AwardSeriesResult {
        let earned = first.filter { medalContinents.contains($0.key) }.map { Award(id: "continents.\($0.key.rawValue)", series: .continents, earnedAt: $0.value,
                                       progress: .init(current: 1, target: 1)) }
            .sorted(by: ordered)
        let total = medalContinents.count
        if earned.count == total, let last = earned.last?.earnedAt {
            return AwardSeriesResult(series: .continents, earned: earned + [
                Award(id: "continents.all", series: .continents, earnedAt: last, progress: .init(current: total, target: total), isCompletion: true)],
                                     next: nil)
        }
        let next = earned.count < total
            ? Award(id: "continents.next", series: .continents, earnedAt: nil, progress: .init(current: earned.count, target: total))
            : nil
        return AwardSeriesResult(series: .continents, earned: earned, next: next)
    }

    /// The medal ids in display order: the five base groups with "worldHeritage" (kept id) between natureReserves and
    /// historicSites. That one is earned by a visit to a place carrying the `unesco` tag, not by a group.
    private static let firstsOrder = ["nationalParks", "stateAndRegionalParks", "natureReserves", "worldHeritage", "historicSites", "landmarks"]

    private static func firsts(_ first: [PlaceGroup: Date], unescoFirst: Date?, hiddenBase: Set<PlaceGroup>) -> AwardSeriesResult {
        var dates: [String: Date] = [:]
        for (g, d) in first where !hiddenBase.contains(g) { dates[g.rawValue] = d }
        if let unescoFirst { dates["worldHeritage"] = unescoFirst }
        let earned = dates.map { Award(id: "firsts.\($0.key)", series: .firsts, earnedAt: $0.value, progress: .init(current: 1, target: 1)) }
            .sorted(by: ordered)
        let missing = firstsOrder.first { dates[$0] == nil && !(PlaceGroup(rawValue: $0).map(hiddenBase.contains) ?? false) }
        let next = missing.map { Award(id: "firsts.\($0)", series: .firsts, earnedAt: nil, progress: .init(current: 0, target: 1)) }
        return AwardSeriesResult(series: .firsts, earned: earned, next: next)
    }

    private static func ordered(_ a: Award, _ b: Award) -> Bool {
        let (x, y) = (a.earnedAt ?? .distantFuture, b.earnedAt ?? .distantFuture)
        return x == y ? a.id < b.id : x < y
    }
}
