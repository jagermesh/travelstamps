import Foundation

/// Tier of a place, not a US term. Declaration order is the dashboard group order.
enum PlaceKind: String, Codable, CaseIterable, Sendable {
    case national, regional, protected, landmark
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
    /// Shown in browse lists and counted in progress totals (JSON `feat`; absent = true).
    let isFeatured: Bool
    /// Popularity score from the catalog (`pop`); 0 when absent.
    let popularity: Int

    init(id: String, name: String, countryCodes: [String], kind: PlaceKind, subtype: String,
         biome: Biome, latitude: Double, longitude: Double, retired: Bool = false,
         region: String? = nil, popularity: Int = 0,
         regions: [String] = [], isFeatured: Bool = true) {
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
        self.isFeatured = isFeatured
        self.popularity = popularity
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, countryCodes, kind, subtype, biome, latitude, longitude, retired, region, regions
        case isFeatured = "feat"
        case popularity = "pop"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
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
        isFeatured = try c.decodeIfPresent(Bool.self, forKey: .isFeatured) ?? true
        popularity = try c.decodeIfPresent(Int.self, forKey: .popularity) ?? 0
    }

    /// `regions` if non-empty, else the single `region` if present, else empty.
    var allRegions: [String] {
        if !regions.isEmpty { return regions }
        return region.map { [$0] } ?? []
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
        try c.encode(popularity, forKey: .popularity)
        if !isFeatured { try c.encode(false, forKey: .isFeatured) }
    }
}

/// Per-country labels from the catalog.
struct CountryProfile: Codable, Hashable, Sendable {
    let countryCode: String
    let name: String
    let regionalLabel: String
    let hasNationalParks: Bool
}
