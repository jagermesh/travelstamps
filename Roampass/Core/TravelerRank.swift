import Foundation

/// The seven traveler levels, derived from points. UI picks the emblem by `index`.
enum TravelerLevel: Int, CaseIterable, Sendable {
    case beginner = 1, wanderer, explorer, traveler, pathfinder, globetrotter, legend

    var index: Int { rawValue }

    /// Stable lowercase identifier ("beginner" ... "legend").
    var id: String {
        switch self {
        case .beginner: return "beginner"
        case .wanderer: return "wanderer"
        case .explorer: return "explorer"
        case .traveler: return "traveler"
        case .pathfinder: return "pathfinder"
        case .globetrotter: return "globetrotter"
        case .legend: return "legend"
        }
    }

    /// Display name (English).
    var name: String {
        switch self {
        case .beginner: return "Beginner"
        case .wanderer: return "Wanderer"
        case .explorer: return "Explorer"
        case .traveler: return "Traveler"
        case .pathfinder: return "Pathfinder"
        case .globetrotter: return "Globetrotter"
        case .legend: return "Legend"
        }
    }

    var minimumPoints: Int {
        switch self {
        case .beginner: return 0
        case .wanderer: return 10
        case .explorer: return 40
        case .traveler: return 120
        case .pathfinder: return 300
        case .globetrotter: return 700
        case .legend: return 1500
        }
    }

    var next: TravelerLevel? { TravelerLevel(rawValue: rawValue + 1) }

    /// The highest level whose minimum is at most `points` (negative points: Beginner).
    static func level(forPoints points: Int) -> TravelerLevel {
        allCases.last { $0.minimumPoints <= points } ?? .beginner
    }
}

/// The traveler rank: a pure value derived from the visits (nothing is stored). Points = places + verified places (a place with a
/// check-in, counted once) + 5 per country + 15 per continent (the six medal continents, same definitions as the Journey and the badges).
struct TravelerRank: Equatable, Sendable {
    let places: Int
    let verifiedPlaces: Int
    let countries: Int
    let continents: Int
    let points: Int

    var level: TravelerLevel { TravelerLevel.level(forPoints: points) }
    var nextLevel: TravelerLevel? { level.next }
    /// Points still missing for the next level; nil at the top level.
    var pointsToNext: Int? { nextLevel.map { $0.minimumPoints - points } }
    /// Share of the way from this level's minimum to the next level's, 0...1; 1 at the top level.
    var progress: Double {
        guard let next = nextLevel else { return 1 }
        let span = Double(next.minimumPoints - level.minimumPoints)
        return min(1, max(0, Double(points - level.minimumPoints) / span))
    }

    init(places: Int, verifiedPlaces: Int, countries: Int, continents: Int) {
        self.places = max(0, places); self.verifiedPlaces = max(0, verifiedPlaces)
        self.countries = max(0, countries); self.continents = max(0, continents)
        points = Self.points(places: places, verifiedPlaces: verifiedPlaces, countries: countries, continents: continents)
    }

    /// A rank from the points alone (the four counts are 0).
    init(points: Int) {
        places = 0; verifiedPlaces = 0; countries = 0; continents = 0
        self.points = points
    }

    static func points(places: Int, verifiedPlaces: Int, countries: Int, continents: Int) -> Int {
        max(0, places) + max(0, verifiedPlaces) + 5 * max(0, countries) + 15 * max(0, continents)
    }

    static func compute(visits: [Visit], catalog: Catalog, homeCountry: String) -> TravelerRank {
        let dated = Awards.datedVisits(visits, catalog: catalog, homeCountry: homeCountry)
        var countries = Set<String>()
        var continents = Set<Continent>()
        var verified = 0
        for d in dated {
            if d.checkedInAt != nil { verified += 1 }
            if let c = d.country {
                countries.insert(c)
                if let continent = Continent.of(countryCode: c), Awards.medalContinents.contains(continent) { continents.insert(continent) }
            }
        }
        return TravelerRank(places: dated.count, verifiedPlaces: verified, countries: countries.count, continents: continents.count)
    }

    /// The new level when `after` is in a higher level than `before`, else nil.
    static func levelUp(fromPoints before: Int, toPoints after: Int) -> TravelerLevel? {
        let new = TravelerLevel.level(forPoints: after)
        return new.index > TravelerLevel.level(forPoints: before).index ? new : nil
    }
}
