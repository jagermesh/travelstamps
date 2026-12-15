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
    case countries, continents, firsts
    /// One visit in every one of the 19 place groups (6 base groups and 13 interests).
    case curiosity
    /// One series per `Interest` (see `AwardSeriesResult.interest`).
    case interest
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
                        tips: [TipRecord] = []) -> [AwardSeriesResult] {
        compute(dated: datedVisits(visits, catalog: catalog, homeCountry: homeCountry), catalog: catalog,
                homeCountry: homeCountry, tips: tips)
    }

    /// Independent of the enabled groups: `interests` and `hiddenBase` are accepted for source compatibility and ignored.
    /// Every series except `.supporter` is always present: places, check-ins, countries, continents, firsts, curiosity,
    /// then one series per interest in `Interest` order. The completion totals (countries, places per interest) come from
    /// `catalog`: non-retired places only, any featured flag; countries are the distinct `primaryCountry(home:)` codes.
    static func compute(dated: [DatedVisit], catalog: Catalog, homeCountry: String,
                        interests _: Set<Interest> = [], hiddenBase _: Set<PlaceGroup> = [],
                        tips: [TipRecord] = []) -> [AwardSeriesResult] {
        // Single pass over the date-sorted places.
        var placeDates: [Date] = []
        var checkInDates: [Date] = []
        var countryFirst: [String: Date] = [:]
        var countryDates: [Date] = []
        var continentFirst: [Continent: Date] = [:]
        var groupFirst: [PlaceGroup: Date] = [:]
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
            let g = v.place.group
            if groupFirst[g] == nil { groupFirst[g] = v.date }
            if curiosityFirst[g] == nil { curiosityFirst[g] = v.date }
            for i in v.place.interests {
                if let ig = PlaceGroup(rawValue: i.rawValue), curiosityFirst[ig] == nil { curiosityFirst[ig] = v.date }
            }
        }
        checkInDates.sort()

        let interestTotals = catalog.interestTotals()
        let countryTotal = catalog.countryTotal(home: homeCountry)

        var result = [
            thresholdSeries(.places, thresholds: placeThresholds, dates: placeDates),
            thresholdSeries(.checkIns, thresholds: checkInThresholds, dates: checkInDates, idPrefix: "checkins"),
            completionSeries(.countries, thresholds: countryThresholds, dates: countryDates, total: countryTotal,
                             idPrefix: "countries", allID: "countries.all"),
            continents(continentFirst),
            firsts(groupFirst, hiddenBase: []),
            curiosity(curiosityFirst),
        ]
        for i in Interest.allCases {
            var r = completionSeries(.interest, thresholds: interestThresholds, dates: interestDates[i] ?? [],
                                     total: interestTotals[i] ?? 0, idPrefix: "interest.\(i.rawValue)",
                                     allID: "interest.\(i.rawValue).all")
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

    /// One visit in each of the 19 groups: "curiosity.all" dated by the last group to be covered, else the locked
    /// "curiosity.next".
    private static func curiosity(_ first: [PlaceGroup: Date]) -> AwardSeriesResult {
        let total = PlaceGroup.allCases.count
        let covered = PlaceGroup.allCases.compactMap { first[$0] }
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

    private static func firsts(_ first: [PlaceGroup: Date], hiddenBase: Set<PlaceGroup>) -> AwardSeriesResult {
        let earned = first.filter { !hiddenBase.contains($0.key) }.map { Award(id: "firsts.\($0.key.rawValue)", series: .firsts, earnedAt: $0.value,
                                       progress: .init(current: 1, target: 1)) }
            .sorted(by: ordered)
        let missing = PlaceGroup.baseGroups.first { !hiddenBase.contains($0) && first[$0] == nil }
        let next = missing.map { Award(id: "firsts.\($0.rawValue)", series: .firsts, earnedAt: nil, progress: .init(current: 0, target: 1)) }
        return AwardSeriesResult(series: .firsts, earned: earned, next: next)
    }

    private static func ordered(_ a: Award, _ b: Award) -> Bool {
        let (x, y) = (a.earnedAt ?? .distantFuture, b.earnedAt ?? .distantFuture)
        return x == y ? a.id < b.id : x < y
    }
}
