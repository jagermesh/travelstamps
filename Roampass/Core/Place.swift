import Foundation

/// Tier of a place, not a US term. Declaration order is the dashboard group order.
enum PlaceKind: String, Codable, CaseIterable, Sendable {
    case national, regional, protected, landmark
}

/// One attribute of a place: a category. Declaration order is the display order and the canonical order of `Place.categories`.
/// The first five are derived from `kind` / `subtype` (`Place.kindCategory`); the others are stored per place (JSON `interests`) and
/// are off by default except Iconic cities (`AppSettings.defaultCategories`). A place may belong to several categories. The raw values
/// are keys of the ratings, `enabledGroups`, `firsts.*`, `interest.*` ids, art and theme: never rename or reorder.
/// See docs/architecture.md, "Categories".
enum Category: String, CaseIterable, Codable, Sendable {
    case nationalParks, stateAndRegionalParks, natureReserves, historicSites, landmarks
    // Stored categories (the former interests).
    case lighthouses, castles, mountains, diveSites, caves, capitals, cities,
         beaches, skiResorts, sacredPlaces, airports, entertainmentParks, zoosAndGardens, museums, lakes, waterfalls, unesco, filmLocations
    /// Regional capitals and large cities: a browsing layer only (off by default, no awards, not part of Curiosity).
    case regionalCities

    /// The five categories derived from kind and subtype.
    static let kindDerived: [Category] = [.nationalParks, .stateAndRegionalParks, .natureReserves, .historicSites, .landmarks]

    /// The 23 categories with awards and Curiosity: every case but `regionalCities`.
    static let awarded: [Category] = allCases.filter { $0 != .regionalCities }

    /// The six fixed `firsts.*` medals in display order (`unesco` is the `firsts.worldHeritage` id).
    static let firstsOrder: [Category] = [.nationalParks, .stateAndRegionalParks, .natureReserves, .unesco, .historicSites, .landmarks]

    /// The enabled categories in canonical (`allCases`) order.
    static func ordered(_ enabled: Set<Category>) -> [Category] { allCases.filter(enabled.contains) }

    /// True for the five categories derived from kind and subtype.
    var isKindDerived: Bool { Category.kindDerived.contains(self) }

    /// The 18 categories with an award series (`interest.<raw>.N` / `.all`): the awarded ones that are stored per place.
    static let awardInterestCategories: [Category] = awarded.filter { !$0.isKindDerived }

    /// The stored categories (everything but the five kind-derived ones), in order.
    static let storedCategories: [Category] = allCases.filter { !$0.isKindDerived }
}

extension Place {
    /// The one former-name matching rule of every search: the folded former name starts with the folded query, so an old
    /// name typed from its beginning finds the place while its other words add nothing to unrelated searches.
    static func formerName(_ folded: [UInt8], startsWith needle: [UInt8]) -> Bool { folded.starts(with: needle) }

    /// Whether `needle` (already folded with `Catalog.fold`) finds this place by one of its former names.
    func matchesFormerName(_ needle: String) -> Bool {
        let bytes = Array(needle.utf8)
        return formerNames.contains { Place.formerName(Array(Catalog.fold($0).utf8), startsWith: bytes) }
    }

    /// The kind-derived category used for art and tint (a city or an airport has no kind-derived category in `categories`, but its
    /// tint and picture still follow its kind: landmarks). Never a label: a place without a category shows none.
    var group: Category { baseGroup }

    /// The stored categories of `list` in canonical order, without duplicates; the five kind-derived ones are never stored.
    static func canonical(_ list: [Category]) -> [Category] {
        Category.storedCategories.filter(list.contains)
    }

    /// The category derived from kind and subtype: national -> nationalParks, regional -> stateAndRegionalParks, protected ->
    /// natureReserves; landmarks by exact (case-sensitive) subtype: historic_town, archaeological_site, historical_park,
    /// historical_monument, castle, temple, mosque, cathedral, basilica, gate -> historicSites, anything else -> landmarks. Nil for a
    /// landmark with subtype exactly city, capital or airport (such a place is shown only through a stored category). UNESCO World
    /// Heritage is the stored `unesco` category. Nil too when the computed category is landmarks and the catalog excludes the
    /// place from it (`noLandmarks`); `group` (art and tint) does not change.
    var kindCategory: Category? {
        if kind == .landmark && (subtype == "city" || subtype == "capital" || subtype == "airport") { return nil }
        let computed = baseGroup
        return noLandmarks && computed == .landmarks ? nil : computed
    }

    /// Every category the place belongs to, in canonical order: the kind-derived one (if any), then the stored ones. No flags,
    /// no settings: whether the place is rated or shown is decided elsewhere.
    var categories: [Category] { (kindCategory.map { [$0] } ?? []) + interests }

    /// The categories of the place that are in `enabled`, canonical order.
    func categories(in enabled: Set<Category>) -> [Category] { categories.filter(enabled.contains) }

    /// The one visibility rule: the place belongs to at least one enabled category (the featured flag plays no part).
    func isShown(in enabled: Set<Category>) -> Bool {
        if let k = kindCategory, enabled.contains(k) { return true }
        return interests.contains(where: enabled.contains)
    }

    /// Single-valued category for labels: the first enabled stored category, else the kind-derived one, else nil.
    func primaryCategory(enabled: Set<Category>) -> Category? {
        interests.first(where: enabled.contains) ?? kindCategory
    }

    private var baseGroup: Category {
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
    /// Optional catalog flag `noLandmarks` (absent or malformed = false): the place does not belong to the computed Landmarks
    /// category (owner decision 2026-12-25, Scripts/landmarks_exclusions.json).
    let noLandmarks: Bool
    /// Titles of well-known films and series shot here (JSON `films`, popularity order, up to 6); blank titles are dropped.
    let films: [String]
    /// Release years aligned with `films` (same length; 0 = unknown). Display data only: search and ranking never see them.
    let filmYears: [Int]
    /// Earlier names of the place (JSON `formerNames`): search only, never shown; the id does not change with a rename.
    let formerNames: [String]
    /// Optional topics of the place (JSON `interests` array; the legacy single `interest` key is accepted when `interests`
    /// is missing): canonical `Category` order, no duplicates, unknown or malformed values dropped.
    let interests: [Category]
    /// What the two AI models think of the place (JSON `ai`); both nil when absent or malformed. Data only.
    let opinions: PlaceOpinions
    /// Contextual ratings (RPS); nil when the place has none. Not a JSON key: storage moves to SQLite later.
    let rps: PlaceRatings?

    init(id: String, name: String, countryCodes: [String], kind: PlaceKind, subtype: String,
         biome: Biome, latitude: Double, longitude: Double, retired: Bool = false,
         region: String? = nil, popularity: Int = 0,
         regions: [String] = [], isFeatured: Bool = true, interests: [Category] = [],
         regionCountries: [String: String] = [:], opinions: PlaceOpinions = PlaceOpinions(),
         aiFeatured: Bool? = nil, aiRating: Double? = nil, aiConfidence: Double? = nil, needsReview: Bool = false,
         countryOnly: Bool = false, umbrella: Bool = false, films: [String] = [], filmYears: [Int] = [], city: String? = nil,
         rps: PlaceRatings? = nil, formerNames: [String] = [], noLandmarks: Bool = false) {
        self.noLandmarks = noLandmarks
        self.formerNames = formerNames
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
        self.interests = Place.canonical(interests)
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, countryCodes, kind, subtype, biome, latitude, longitude, retired, region, regions, regionCountries, city
        case isFeatured = "rps_featured"
        case aiFeatured = "ai_featured", aiRating = "ai_rating", aiConfidence = "ai_confidence", needsReview = "ai_review"
        case interest, interests, countryOnly, umbrella, films, filmYears, formerNames, noLandmarks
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
        noLandmarks = ((try? c.decodeIfPresent(Bool.self, forKey: .noLandmarks)) ?? nil) ?? false
        let rawFilms = ((try? c.decode([LenientString].self, forKey: .films)) ?? []).map(\.value)
        let rawYears = (try? c.decode([LenientInt].self, forKey: .filmYears)) ?? []
        let cleaned = Place.cleanFilms(rawFilms, years: rawYears.count == rawFilms.count ? rawYears.map(\.value) : [])
        films = cleaned.titles
        filmYears = cleaned.years
        formerNames = ((try? c.decode([LenientString].self, forKey: .formerNames)) ?? []).compactMap(\.value)
        opinions = c.contains(.opinions) ? ((try? c.decode(PlaceOpinions.self, forKey: .opinions)) ?? PlaceOpinions()) : PlaceOpinions()
        if c.contains(.interests) {
            let raw = (try? c.decode([String].self, forKey: .interests)) ?? []
            interests = Place.canonical(raw.compactMap(Category.init(rawValue:)))
        } else {
            let legacy = ((try? c.decodeIfPresent(String.self, forKey: .interest)) ?? nil).flatMap(Category.init(rawValue:))
            interests = Place.canonical(legacy.map { [$0] } ?? [])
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
        if !formerNames.isEmpty { try c.encode(formerNames, forKey: .formerNames) }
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
        if noLandmarks { try c.encode(true, forKey: .noLandmarks) }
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
