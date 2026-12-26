import Foundation
@testable import RoampassCore

/// Shared fixture of the Category tests (design: support/categories-design.md, owner-approved 2026-12-23).
///
/// One catalog with a place for every interesting shape. The id is a lower-case letter and the name starts with the
/// same letter (Alpha, Bravo, ...), and no place has a rating, so every list that is ordered by rating falls back to
/// folded name, then id: the expected lists in the tests read in alphabetical order of the ids.
///
///   id  kind / subtype             countries  featured  interests              notes
///   a   national                   US         yes       -
///   b   national                   US         NO        -
///   c   regional                   US         yes       -
///   d   protected                  FR         yes       -
///   e   protected                  US         NO        caves
///   f   landmark castle            FR         yes       castles, unesco
///   g   landmark archaeological    US         NO        -
///   h   landmark tower             US         yes       -
///   i   landmark lighthouse        US         yes       lighthouses
///   j   landmark beach             CH         NO        beaches, lakes
///   k   landmark city              US         yes       cities
///   l   landmark city              US         yes       regionalCities
///   m   landmark city              US         yes       -                      untagged city
///   n   landmark capital           FR         yes       capitals, cities
///   o   landmark airport           US         yes       airports
///   p   landmark airport           CH         NO        -                      untagged airport
///   q   protected mountain         CH         yes       mountains
///   r   landmark castle            RU         yes       castles                Russian: hidden in Global
///   s   landmark tower             RU, US     yes       -                      Russian: hidden in Global
///   t   landmark temple            US         yes       sacredPlaces           countryOnly flag
///   u   national                   US         yes       -                      retired
///   v   landmark tower             US         yes       unesco                 series umbrella (hidden unless visited)
///   w   landmark tower             US         yes       unesco
///   x   landmark tower             US         NO        filmLocations
///   z   protected mountain         CH, FR     yes       mountains, lakes
/// Alias: `al_old` is a dropped duplicate of `a`.
enum CategoryFixtures {
    struct Row {
        let id: String
        let name: String
        let kind: String
        let subtype: String
        var codes: [String] = ["US"]
        var interests: [String] = []
        var featured = true
        var retired = false
        var umbrella = false
        var countryOnly = false
    }

    static let rows: [Row] = [
        Row(id: "a", name: "Alpha National", kind: "national", subtype: "national_park"),
        Row(id: "b", name: "Bravo National", kind: "national", subtype: "national_park", featured: false),
        Row(id: "c", name: "Charlie Regional", kind: "regional", subtype: "state_park"),
        Row(id: "d", name: "Delta Reserve", kind: "protected", subtype: "reserve", codes: ["FR"]),
        Row(id: "e", name: "Echo Reserve", kind: "protected", subtype: "reserve", interests: ["caves"], featured: false),
        Row(id: "f", name: "Foxtrot Castle", kind: "landmark", subtype: "castle", codes: ["FR"], interests: ["castles", "unesco"]),
        Row(id: "g", name: "Golf Ruins", kind: "landmark", subtype: "archaeological_site", featured: false),
        Row(id: "h", name: "Hotel Tower", kind: "landmark", subtype: "tower"),
        Row(id: "i", name: "India Lighthouse", kind: "landmark", subtype: "lighthouse", interests: ["lighthouses"]),
        Row(id: "j", name: "Juliet Beach", kind: "landmark", subtype: "beach", codes: ["CH"], interests: ["beaches", "lakes"], featured: false),
        Row(id: "k", name: "Kilo City", kind: "landmark", subtype: "city", interests: ["cities"]),
        Row(id: "l", name: "Lima Town", kind: "landmark", subtype: "city", interests: ["regionalCities"]),
        Row(id: "m", name: "Mike Untagged", kind: "landmark", subtype: "city"),
        Row(id: "n", name: "November Capital", kind: "landmark", subtype: "capital", codes: ["FR"], interests: ["capitals", "cities"]),
        Row(id: "o", name: "Oscar Airport", kind: "landmark", subtype: "airport", interests: ["airports"]),
        Row(id: "p", name: "Papa Airport", kind: "landmark", subtype: "airport", codes: ["CH"], featured: false),
        Row(id: "q", name: "Quebec Peak", kind: "protected", subtype: "mountain", codes: ["CH"], interests: ["mountains"]),
        Row(id: "r", name: "Romeo Kremlin", kind: "landmark", subtype: "castle", codes: ["RU"], interests: ["castles"]),
        Row(id: "s", name: "Sierra Walls", kind: "landmark", subtype: "tower", codes: ["RU", "US"]),
        Row(id: "t", name: "Tango Shrine", kind: "landmark", subtype: "temple", interests: ["sacredPlaces"], countryOnly: true),
        Row(id: "u", name: "Uniform Retired", kind: "national", subtype: "national_park", retired: true),
        Row(id: "v", name: "Victor Umbrella", kind: "landmark", subtype: "tower", interests: ["unesco"], umbrella: true),
        Row(id: "w", name: "Whiskey Part", kind: "landmark", subtype: "tower", interests: ["unesco"]),
        Row(id: "x", name: "Xray Studio", kind: "landmark", subtype: "tower", interests: ["filmLocations"], featured: false),
        Row(id: "z", name: "Zulu Pass", kind: "protected", subtype: "mountain", codes: ["CH", "FR"], interests: ["mountains", "lakes"]),
    ]

    private static func json(_ r: Row, allFeatured: Bool) -> String {
        let cc = r.codes.map { "\"\($0)\"" }.joined(separator: ",")
        let iv = r.interests.isEmpty ? "" : ",\"interests\":[\(r.interests.map { "\"\($0)\"" }.joined(separator: ","))]"
        return "{\"id\":\"\(r.id)\",\"name\":\"\(r.name)\",\"countryCodes\":[\(cc)],\"kind\":\"\(r.kind)\",\"subtype\":\"\(r.subtype)\","
            + "\"biome\":\"forest\",\"latitude\":10,\"longitude\":20"
            + (r.featured || allFeatured ? "" : ",\"rps_featured\":false")
            + (r.retired ? ",\"retired\":true" : "") + (r.umbrella ? ",\"umbrella\":true" : "")
            + (r.countryOnly ? ",\"countryOnly\":true" : "") + iv + "}"
    }

    /// The catalog of the table above. `allFeatured` drops every non-featured flag (for the featured-gated queries, where the
    /// old and the new rule only agree when every place is featured).
    static func catalog(allFeatured: Bool = false) throws -> Catalog {
        let places = rows.map { json($0, allFeatured: allFeatured) }.joined(separator: ",")
        let profiles = [TestFixtures.usProfile, TestFixtures.chProfile, TestFixtures.frProfile, TestFixtures.aqProfile].joined(separator: ",")
        return try Catalog.decode(from: Data("{\"places\":[\(places)],\"countries\":[\(profiles)],\"aliases\":{\"al_old\":\"a\"}}".utf8))
    }

    /// The scopes the tests walk: Global, and Home in a country that has places (US), only Russian ones (RU) and a small one (CH).
    static let scopes: [(scope: Scope, home: String)] = [(.global, "US"), (.home, "US"), (.home, "RU"), (.home, "CH")]

    static func visit(_ place: String, day: Double? = nil, created: Double = 1_000) -> Visit {
        Visit(id: UUID(), placeID: place, visitedAt: day.map { Date(timeIntervalSince1970: $0 * 86_400) }, note: "", inscription: "",
              stampSeed: 0, createdAt: Date(timeIntervalSince1970: created * 86_400), updatedAt: Date(timeIntervalSince1970: created * 86_400))
    }

    static func ids(_ places: [Place]) -> [String] { places.map(\.id) }
}

/// How the pre-Category tests spelled their sets, now without the old API: the old pair (interests, hiddenBase) is
/// `enabled = interests ∪ (kindDerived − hiddenBase)`.
enum Enabled {
    static func of(_ interests: Set<Category> = [], hidden: Set<Category> = []) -> Set<Category> {
        interests.union(Set(Category.kindDerived).subtracting(hidden))
    }
}

/// Literal category lists (independent of the production statics): the 19 stored categories and the 18 with an `interest.<raw>.N` ladder.
enum CategorySets {
    static let stored: [Category] = [
        .lighthouses, .castles, .mountains, .diveSites, .caves, .capitals, .cities, .beaches, .skiResorts, .sacredPlaces, .airports,
        .entertainmentParks, .zoosAndGardens, .museums, .lakes, .waterfalls, .unesco, .filmLocations, .regionalCities,
    ]
    static let award18: [Category] = Array(stored.dropLast())
}

extension Place {
    /// True when the place has a kind-derived category (false for a city, a capital and an airport).
    var hasKindCategory: Bool { kindCategory != nil }
}
