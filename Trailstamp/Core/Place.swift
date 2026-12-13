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

    init(id: String, name: String, countryCodes: [String], kind: PlaceKind, subtype: String,
         biome: Biome, latitude: Double, longitude: Double, retired: Bool = false) {
        self.id = id
        self.name = name
        self.countryCodes = countryCodes
        self.kind = kind
        self.subtype = subtype
        self.biome = biome
        self.latitude = latitude
        self.longitude = longitude
        self.retired = retired
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, countryCodes, kind, subtype, biome, latitude, longitude, retired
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
    }
}

/// Per-country labels from the catalog.
struct CountryProfile: Codable, Hashable, Sendable {
    let countryCode: String
    let name: String
    let regionalLabel: String
    let hasNationalParks: Bool
}
