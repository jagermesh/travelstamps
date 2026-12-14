import Foundation

/// One medal. Never stored: computed from the visits (see `Awards.compute`).
struct Award: Hashable, Identifiable, Sendable {
    struct Progress: Hashable, Sendable { let current: Int; let target: Int }
    /// "places.25", "countries.5", "continents.europe", "firsts.nationalParks"; "continents.next" is the locked continent medal.
    let id: String
    let series: AwardSeries
    /// Nil for a locked (next) medal.
    let earnedAt: Date?
    let progress: Progress
}

enum AwardSeries: String, CaseIterable, Sendable {
    case places, countries, continents, firsts
    /// One series per enabled `Interest` (see `AwardSeriesResult.interest`).
    case interest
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
}

enum Awards {
    static let placeThresholds = [1, 5, 10, 25, 50, 100, 250, 500, 1000]
    static let countryThresholds = [3, 5, 10, 25, 50]
    static let interestThresholds = [1, 5, 10, 25, 50, 100]

    /// Distinct, non-retired, known places with their date (`visitedAt ?? createdAt`, earliest over duplicate visits),
    /// sorted by date then place id. One pass over the visits plus one sort.
    static func datedVisits(_ visits: [Visit], catalog: Catalog, homeCountry: String) -> [DatedVisit] {
        var earliest: [String: Date] = [:]
        for v in visits {
            let d = v.visitedAt ?? v.createdAt
            if let e = earliest[v.placeID], e <= d { continue }
            earliest[v.placeID] = d
        }
        var result: [DatedVisit] = []
        result.reserveCapacity(earliest.count)
        for (id, date) in earliest {
            guard let p = catalog.place(id: id), !p.retired else { continue }
            result.append(DatedVisit(place: p, date: date, country: p.primaryCountry(home: homeCountry)))
        }
        result.sort { $0.date == $1.date ? $0.place.id < $1.place.id : $0.date < $1.date }
        return result
    }

    /// Medals earned by `visits`, worldwide (scope and featured flags do not matter). Series order is `AwardSeries.allCases`.
    static func compute(visits: [Visit], catalog: Catalog, homeCountry: String,
                        interests _: Set<Interest> = [], hiddenBase _: Set<PlaceGroup> = []) -> [AwardSeriesResult] {
        compute(dated: datedVisits(visits, catalog: catalog, homeCountry: homeCountry))
    }

    /// Independent of the enabled groups: `interests` and `hiddenBase` are accepted for source compatibility and ignored.
    /// One series per interest follows the four base series, in `Interest` order (places of that interest, any
    /// featured flag; thresholds 1, 5, 10, 25, 50, 100).
    static func compute(dated: [DatedVisit], interests _: Set<Interest> = [],
                        hiddenBase _: Set<PlaceGroup> = []) -> [AwardSeriesResult] {
        let interests = Set(Interest.allCases)
        // Single pass over the date-sorted places.
        var placeDates: [Date] = []
        var countryFirst: [String: Date] = [:]
        var countryDates: [Date] = []
        var continentFirst: [Continent: Date] = [:]
        var groupFirst: [PlaceGroup: Date] = [:]
        var interestDates: [Interest: [Date]] = [:]
        for v in dated {
            for i in v.place.interests where interests.contains(i) { interestDates[i, default: []].append(v.date) }
            placeDates.append(v.date)
            if let code = v.country {
                if countryFirst[code] == nil { countryFirst[code] = v.date; countryDates.append(v.date) }
                if let c = Continent.of(countryCode: code), continentFirst[c] == nil { continentFirst[c] = v.date }
            }
            let g = v.place.group
            if groupFirst[g] == nil { groupFirst[g] = v.date }
        }
        var result = [
            thresholdSeries(.places, thresholds: placeThresholds, dates: placeDates),
            thresholdSeries(.countries, thresholds: countryThresholds, dates: countryDates),
            continents(continentFirst),
            firsts(groupFirst, hiddenBase: []),
        ]
        for i in Interest.allCases where interests.contains(i) {
            var r = thresholdSeries(.interest, thresholds: interestThresholds, dates: interestDates[i] ?? [], idPrefix: "interest.\(i.rawValue)")
            r.interest = i
            result.append(r)
        }
        return result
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
