import Foundation

/// Tier of a place, not a US term. Declaration order is the dashboard group order.
enum PlaceKind: String, Codable, CaseIterable, Sendable {
    case national, regional, protected, landmark
}

/// Presentation group of a place: a finer split than `PlaceKind` (landmarks are divided) used for the Journey rings and
/// Explore. Declaration order is the display order. Derived from kind and subtype only; see `Place.group`.
enum PlaceGroup: String, CaseIterable, Codable, Sendable {
    case nationalParks, stateAndRegionalParks, natureReserves, historicSites, landmarks
    // Interest groups: only present while the matching `Interest` is enabled.
    case lighthouses, castles, mountains, diveSites, caves, capitals, cities,
         beaches, skiResorts, sacredPlaces, airports, entertainmentParks, zoosAndGardens, museums, lakes, waterfalls, unesco, filmLocations
    /// Regional capitals and large cities: a browsing layer only (off by default, no awards, not part of Curiosity).
    case regionalCities

    /// The interest behind an interest group; nil for the five base groups.
    var interest: Interest? { Interest(rawValue: rawValue) }

    /// The 23 groups Curiosity asks for: the five base groups and the groups of the 18 award interests (not `regionalCities`).
    static let curiosityGroups: [PlaceGroup] = baseGroups + Interest.awardInterests.compactMap { PlaceGroup(rawValue: $0.rawValue) }

    static let baseGroups: [PlaceGroup] = [.nationalParks, .stateAndRegionalParks, .natureReserves,
                                           .historicSites, .landmarks]

    /// The base groups, then the enabled interests' groups in `Interest` order.
    static func groups(enabling interests: Set<Interest>) -> [PlaceGroup] {
        groups(enabling: interests, hiddenBase: [])
    }

    /// Same, without the base groups in `hiddenBase` (interest groups listed there are ignored).
    static func groups(enabling interests: Set<Interest>, hiddenBase: Set<PlaceGroup>) -> [PlaceGroup] {
        baseGroups.filter { !hiddenBase.contains($0) }
            + Interest.allCases.filter { interests.contains($0) }.compactMap { PlaceGroup(rawValue: $0.rawValue) }
    }
}

/// An optional topic (JSON `interest`) whose places are shown only when the user turns it on. Every interest is off by
/// default except Iconic cities (`AppSettings.defaultGroups`). A place with an interest is still listed in its base group while the interest is off, if it is featured.
enum Interest: String, CaseIterable, Codable, Sendable {
    case lighthouses, castles, mountains, diveSites, caves, capitals, cities,
         beaches, skiResorts, sacredPlaces, airports, entertainmentParks, zoosAndGardens, museums, lakes, waterfalls, unesco, filmLocations
    /// UI title "Cities": regional capitals and large cities. Default off; no award series.
    case regionalCities

    /// The 18 interests with award series (every case but `regionalCities`).
    static let awardInterests: [Interest] = allCases.filter { $0 != .regionalCities }
}

extension Place {
    /// national -> nationalParks, regional -> stateAndRegionalParks, protected -> natureReserves. Landmarks by exact
    /// (case-sensitive) subtype: historic_town, archaeological_site, historical_park, historical_monument, castle, temple, mosque,
    /// cathedral, basilica, gate -> historicSites; anything else (incl. a leftover world_heritage, cultural_landscape,
    /// industrial_heritage) -> landmarks. UNESCO World Heritage is the `unesco` interest, not a base group.
    var group: PlaceGroup {
        baseGroup
    }

    /// Single-valued group for labels: the group of the first enabled interest the place carries, else the base group.
    func group(enabled: Set<Interest>) -> PlaceGroup {
        if let i = interests.first(where: enabled.contains), let g = PlaceGroup(rawValue: i.rawValue) { return g }
        return baseGroup
    }

    /// False for a city, a capital or an airport (kind landmark, subtype exactly "city", "capital" or "airport"): such a place belongs to no base
    /// group (it is not a Landmark) and is shown only through an enabled interest.
    var hasBaseGroup: Bool { !(kind == .landmark && (subtype == "city" || subtype == "capital" || subtype == "airport")) }

    /// Every group the place belongs to: its base group when featured and not hidden, then the group of each enabled
    /// interest it carries (canonical order).
    func groups(enabled: Set<Interest>, hiddenBase: Set<PlaceGroup>) -> [PlaceGroup] {
        var out: [PlaceGroup] = []
        if isFeatured && hasBaseGroup && !hiddenBase.contains(baseGroup) { out.append(baseGroup) }
        for i in interests where enabled.contains(i) { if let g = PlaceGroup(rawValue: i.rawValue) { out.append(g) } }
        return out
    }

    static func canonical(_ list: [Interest]) -> [Interest] {
        Interest.allCases.filter(list.contains)
    }

    /// Featured, or belonging to an enabled interest.
    func isShown(enabled: Set<Interest>) -> Bool {
        (isFeatured && hasBaseGroup) || interests.contains(where: enabled.contains)
    }

    /// Shown when its interest is enabled (whatever happens to its base group), else when featured and its base group is
    /// not in `hiddenBase`. Interest groups listed in `hiddenBase` have no effect.
    func isShown(enabled: Set<Interest>, hiddenBase: Set<PlaceGroup>) -> Bool {
        if interests.contains(where: enabled.contains) { return true }
        return isFeatured && hasBaseGroup && !hiddenBase.contains(baseGroup)
    }

    private var baseGroup: PlaceGroup {
        switch kind {
        case .national: return .nationalParks
        case .regional: return .stateAndRegionalParks
        case .protected: return .natureReserves
        case .landmark:
            switch subtype {
            case "historic_town", "archaeological_site", "historical_park", "historical_monument", "castle", "temple", "mosque", "cathedral", "basilica", "gate": return .historicSites
            default: return .landmarks
            }
        }
    }
}

enum Biome: String, Codable, CaseIterable, Sendable {
    case mountain, forest, desert, canyon, coast, lake, glacier, volcano
    case wetland, plains, cave, historic, city, monument
}

enum Scope: String, Codable, CaseIterable, Sendable {
    case home, global
}

/// One catalog entry. `id` is a stable string (`wd:Q...` or `tsp:<slug>`).
struct Place: Codable, Hashable, Sendable, Identifiable {
    let id: String
    let name: String
    let countryCodes: [String]
    let kind: PlaceKind
    let subtype: String
    let biome: Biome
    let latitude: Double
    let longitude: Double
    let retired: Bool
    /// Admin region (state, province, canton); nil when the catalog has none.
    let region: String?
    /// All first-level regions of a place spanning several; empty when absent (JSON key `regions`).
    let regions: [String]
    /// The city the place lies in (JSON key `city`, trimmed; nil when absent, null, blank or not a string).
    let city: String?
    /// Region name -> uppercased ISO country code (JSON `regionCountries`); empty when absent, partial or malformed.
    let regionCountries: [String: String]
    /// The AI featured flag (JSON `ai_featured`) when the catalog has a valid one.
    let aiFeatured: Bool?
    /// The AI rating (`ai_rating`), nil when absent or not a number.
    let aiRating: Double?
    /// The AI confidence (`ai_confidence`), nil when absent, not a number or outside 0...1.
    let aiConfidence: Double?
    /// The AI asks for a human review (`ai_review` is true); false when absent or malformed.
    let needsReview: Bool
    /// The single flag every screen uses: shown in browse lists and counted in progress totals. It is exactly `rps_featured`
    /// (database column / JSON key; absent = true for legacy fixtures): the build sets it when the place's best RPS over the four
    /// contexts is >= `RPS_PROGRESS_THRESHOLD` (7.0, `Scripts/catalog_db.py`). The AI fields never decide it. Visits never depend on it.
    let isFeatured: Bool
    /// Popularity score from the catalog (`pop`); 0 when absent.
    let popularity: Int
    /// Optional catalog flag `countryOnly` (absent or malformed = false): the place is listed only in its own country's scope.
    let countryOnly: Bool
    /// Optional catalog flag `umbrella` (absent or malformed = false): the one item of a UNESCO serial nomination whose parts are
    /// their own places. Hidden everywhere unless the user has a visit on it (see `Catalog.visibleUmbrellas`).
    let umbrella: Bool
    /// Titles of well-known films and series shot here (JSON `films`, popularity order, up to 6); blank titles are dropped.
    let films: [String]
    /// Release years aligned with `films` (same length; 0 = unknown). Display data only: search and ranking never see them.
    let filmYears: [Int]
    /// Optional topics of the place (JSON `interests` array; the legacy single `interest` key is accepted when `interests`
    /// is missing): canonical `Interest` order, no duplicates, unknown or malformed values dropped.
    let interests: [Interest]
    /// What the two AI models think of the place (JSON `ai`); both nil when absent or malformed. Data only.
    let opinions: PlaceOpinions
    /// Contextual ratings (RPS); nil when the place has none. Not a JSON key: storage moves to SQLite later.
    let rps: PlaceRatings?
    /// The first interest, for callers that only need one.
    var interest: Interest? { interests.first }

    init(id: String, name: String, countryCodes: [String], kind: PlaceKind, subtype: String,
         biome: Biome, latitude: Double, longitude: Double, retired: Bool = false,
         region: String? = nil, popularity: Int = 0,
         regions: [String] = [], isFeatured: Bool = true, interest: Interest? = nil, interests: [Interest] = [],
         regionCountries: [String: String] = [:], opinions: PlaceOpinions = PlaceOpinions(),
         aiFeatured: Bool? = nil, aiRating: Double? = nil, aiConfidence: Double? = nil, needsReview: Bool = false,
         countryOnly: Bool = false, umbrella: Bool = false, films: [String] = [], filmYears: [Int] = [], city: String? = nil,
         rps: PlaceRatings? = nil) {
        self.rps = rps
        self.city = Place.cleanCity(city)
        self.countryOnly = countryOnly
        self.umbrella = umbrella
        let cleaned = Place.cleanFilms(films.map { Optional($0) }, years: filmYears)
        self.films = cleaned.titles
        self.filmYears = cleaned.years
        self.aiFeatured = aiFeatured
        self.aiRating = aiRating
        self.aiConfidence = aiConfidence.flatMap { (0...1).contains($0) ? $0 : nil }
        self.needsReview = needsReview
        self.opinions = opinions
        self.id = id
        self.name = name
        self.countryCodes = countryCodes
        self.kind = kind
        self.subtype = subtype
        self.biome = biome
        self.latitude = latitude
        self.longitude = longitude
        self.retired = retired
        self.region = region
        self.regions = regions
        self.regionCountries = regionCountries.mapValues { $0.uppercased() }
        self.isFeatured = isFeatured
        self.popularity = popularity
        self.interests = Place.canonical(interests + (interest.map { [$0] } ?? []))
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, countryCodes, kind, subtype, biome, latitude, longitude, retired, region, regions, regionCountries, city
        case isFeatured = "rps_featured"
        case aiFeatured = "ai_featured", aiRating = "ai_rating", aiConfidence = "ai_confidence", needsReview = "ai_review"
        case interest, interests, countryOnly, umbrella, films, filmYears
        case opinions = "ai"
        case popularity = "pop"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        rps = nil
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        countryCodes = try c.decode([String].self, forKey: .countryCodes)
        kind = try c.decode(PlaceKind.self, forKey: .kind)
        subtype = try c.decodeIfPresent(String.self, forKey: .subtype) ?? ""
        biome = try c.decode(Biome.self, forKey: .biome)
        latitude = try c.decode(Double.self, forKey: .latitude)
        longitude = try c.decode(Double.self, forKey: .longitude)
        retired = try c.decodeIfPresent(Bool.self, forKey: .retired) ?? false
        region = try c.decodeIfPresent(String.self, forKey: .region)
        regions = try c.decodeIfPresent([String].self, forKey: .regions) ?? []
        city = Place.cleanCity((try? c.decodeIfPresent(String.self, forKey: .city)) ?? nil)
        regionCountries = (((try? c.decodeIfPresent([String: String].self, forKey: .regionCountries)) ?? nil) ?? [:])
            .mapValues { $0.uppercased() }
        isFeatured = ((try? c.decodeIfPresent(Bool.self, forKey: .isFeatured)) ?? nil) ?? true
        aiFeatured = ((try? c.decodeIfPresent(Bool.self, forKey: .aiFeatured)) ?? nil)
        aiRating = ((try? c.decodeIfPresent(Double.self, forKey: .aiRating)) ?? nil)
        aiConfidence = ((try? c.decodeIfPresent(Double.self, forKey: .aiConfidence)) ?? nil).flatMap { (0...1).contains($0) ? $0 : nil }
        needsReview = ((try? c.decodeIfPresent(Bool.self, forKey: .needsReview)) ?? nil) ?? false
        popularity = try c.decodeIfPresent(Int.self, forKey: .popularity) ?? 0
        countryOnly = ((try? c.decodeIfPresent(Bool.self, forKey: .countryOnly)) ?? nil) ?? false
        umbrella = ((try? c.decodeIfPresent(Bool.self, forKey: .umbrella)) ?? nil) ?? false
        let rawFilms = ((try? c.decode([LenientString].self, forKey: .films)) ?? []).map(\.value)
        let rawYears = (try? c.decode([LenientInt].self, forKey: .filmYears)) ?? []
        let cleaned = Place.cleanFilms(rawFilms, years: rawYears.count == rawFilms.count ? rawYears.map(\.value) : [])
        films = cleaned.titles
        filmYears = cleaned.years
        opinions = c.contains(.opinions) ? ((try? c.decode(PlaceOpinions.self, forKey: .opinions)) ?? PlaceOpinions()) : PlaceOpinions()
        if c.contains(.interests) {
            let raw = (try? c.decode([String].self, forKey: .interests)) ?? []
            interests = Place.canonical(raw.compactMap(Interest.init(rawValue:)))
        } else {
            let legacy = ((try? c.decodeIfPresent(String.self, forKey: .interest)) ?? nil).flatMap(Interest.init(rawValue:))
            interests = legacy.map { [$0] } ?? []
        }
    }

    /// The country a place belongs to for passport, milestones and grouping: `home` when the place lists it
    /// (case-insensitive, returned in the catalog's own spelling), otherwise the first code in the data. Nil only
    /// when `countryCodes` is empty.
    func primaryCountry(home: String) -> String? {
        if !home.isEmpty, let match = countryCodes.first(where: { $0.caseInsensitiveCompare(home) == .orderedSame }) {
            return match
        }
        return countryCodes.first
    }

    /// `countryCodes` with the primary country first and the rest in data order.
    func countryCodesOrdered(home: String) -> [String] {
        guard let primary = primaryCountry(home: home), let i = countryCodes.firstIndex(of: primary) else { return countryCodes }
        var rest = countryCodes
        rest.remove(at: i)
        return [primary] + rest
    }

    /// `regions` if non-empty, else the single `region` if present, else empty.
    var allRegions: [String] {
        if !regions.isEmpty { return regions }
        return region.map { [$0] } ?? []
    }

    /// The one region shown for the primary country (`primaryCountry(home:)`): the first of `region`, then `regions`,
    /// that `regionCountries` assigns to it. With no such entry, `region` (else the first region) only when the primary
    /// country is the first country code, the one the catalog built `region` for; otherwise nil.
    func primaryRegion(home: String) -> String? {
        guard let primary = primaryCountry(home: home) else { return nil }
        let wanted = primary.uppercased()
        var candidates = allRegions
        if let region, !candidates.contains(region) { candidates.insert(region, at: 0) }
        else if let region, let i = candidates.firstIndex(of: region), i != 0 { candidates.remove(at: i); candidates.insert(region, at: 0) }
        if let match = candidates.first(where: { regionCountries[$0] == wanted }) { return match }
        guard primary == countryCodes.first else { return nil }
        return region ?? regions.first
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(countryCodes, forKey: .countryCodes)
        try c.encode(kind, forKey: .kind)
        try c.encode(subtype, forKey: .subtype)
        try c.encode(biome, forKey: .biome)
        try c.encode(latitude, forKey: .latitude)
        try c.encode(longitude, forKey: .longitude)
        try c.encode(retired, forKey: .retired)
        try c.encodeIfPresent(region, forKey: .region)
        if !regions.isEmpty { try c.encode(regions, forKey: .regions) }
        try c.encodeIfPresent(city, forKey: .city)
        if !regionCountries.isEmpty { try c.encode(regionCountries, forKey: .regionCountries) }
        try c.encode(popularity, forKey: .popularity)
        if !isFeatured { try c.encode(false, forKey: .isFeatured) }
        try c.encodeIfPresent(aiFeatured, forKey: .aiFeatured)
        try c.encodeIfPresent(aiRating, forKey: .aiRating)
        try c.encodeIfPresent(aiConfidence, forKey: .aiConfidence)
        if needsReview { try c.encode(true, forKey: .needsReview) }
        if !interests.isEmpty { try c.encode(interests.map(\.rawValue), forKey: .interests) }
        if !opinions.isEmpty { try c.encode(opinions, forKey: .opinions) }
        if countryOnly { try c.encode(true, forKey: .countryOnly) }
        if umbrella { try c.encode(true, forKey: .umbrella) }
        if !films.isEmpty { try c.encode(films, forKey: .films) }
        if filmYears.contains(where: { $0 > 0 }) { try c.encode(filmYears, forKey: .filmYears) }
    }

    private static func cleanCity(_ raw: String?) -> String? {
        guard let t = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
        return t
    }

    /// A string array element that decodes to nil for anything that is not a string.
    private struct LenientString: Decodable {
        let value: String?
        init(from decoder: Decoder) throws { value = try? decoder.singleValueContainer().decode(String.self) }
    }

    /// An integer array element that decodes to 0 for anything that is not a non-negative integer.
    private struct LenientInt: Decodable {
        let value: Int
        init(from decoder: Decoder) throws {
            let v = (try? decoder.singleValueContainer().decode(Int.self)) ?? 0
            value = max(0, v)
        }
    }

    /// Trimmed titles, blanks (and missing titles) dropped together with their years. `years` of the wrong length means all unknown.
    private static func cleanFilms(_ raw: [String?], years: [Int]) -> (titles: [String], years: [Int]) {
        let aligned = years.count == raw.count ? years : Array(repeating: 0, count: raw.count)
        var titles: [String] = [], out: [Int] = []
        for (t, y) in zip(raw, aligned) {
            guard let t = t?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { continue }
            titles.append(t)
            out.append(max(0, y))
        }
        return (titles, out)
    }

    /// The film titles with their release year ("Title (2011)") where known, in order.
    func filmLabels(currentYear: Int = FilmLabel.currentYear) -> [String] {
        zip(films, filmYears).map { FilmLabel.text(title: $0, year: $1, currentYear: currentYear) }
    }

    /// Countries whose places never appear in Global browse surfaces (listed normally in their own country's scope).
    static let globallyHiddenCountries: Set<String> = ["RU"]

    /// The catalog flag, or any country code in `globallyHiddenCountries`.
    var isCountryOnly: Bool { countryOnly || !Set(countryCodes).isDisjoint(with: Place.globallyHiddenCountries) }

    /// The one scope rule: a country-only place is hidden in Global and shown in Home when it lists the home country.
    func isHidden(in scope: Scope) -> Bool { scope == .global && isCountryOnly }
}

/// Per-country labels from the catalog.
struct CountryProfile: Codable, Hashable, Sendable {
    let countryCode: String
    let name: String
    let regionalLabel: String
    let hasNationalParks: Bool
}
