import Foundation
@testable import TrailstampCore

enum TestFixtures {
    static func place(_ id: String, _ name: String, _ codes: [String], _ kind: String,
                      lat: Double = 10, lon: Double = 20, retired: Bool? = nil) -> String {
        let r = retired.map { ",\"retired\":\($0)" } ?? ""
        return """
        {"id":"\(id)","name":"\(name)","countryCodes":[\(codes.map { "\"\($0)\"" }.joined(separator: ","))],\
        "kind":"\(kind)","subtype":"x","biome":"forest","latitude":\(lat),"longitude":\(lon)\(r)}
        """
    }

    static let usProfile = "{\"countryCode\":\"US\",\"name\":\"United States\",\"regionalLabel\":\"State Parks\",\"hasNationalParks\":true}"
    static let chProfile = "{\"countryCode\":\"CH\",\"name\":\"Switzerland\",\"regionalLabel\":\"Cantonal Parks\",\"hasNationalParks\":true}"
    static let frProfile = "{\"countryCode\":\"FR\",\"name\":\"France\",\"regionalLabel\":\"Regional Nature Parks\",\"hasNationalParks\":true}"
    static let aqProfile = "{\"countryCode\":\"AQ\",\"name\":\"Nowhere\",\"regionalLabel\":\"Zones\",\"hasNationalParks\":false}"

    static func json(places: [String], profiles: [String]) -> Data {
        Data("{\"places\":[\(places.joined(separator: ","))],\"countries\":[\(profiles.joined(separator: ","))]}".utf8)
    }

    static func catalog(places: [String], profiles: [String] = [usProfile, chProfile, frProfile, aqProfile]) throws -> Catalog {
        try Catalog.decode(from: json(places: places, profiles: profiles))
    }

    /// US: two national, one regional, one protected, one retired national. CH/FR: shared landmark.
    /// AQ: protected only. CH: Zürich landmark.
    static func standard() throws -> Catalog {
        try catalog(places: [
            place("wd:1", "Yosemite", ["US"], "national"),
            place("wd:2", "Arches", ["US"], "national"),
            place("wd:3", "Big Sur State Park", ["US"], "regional"),
            place("wd:4", "Tongass Forest", ["US"], "protected"),
            place("wd:5", "Old Gone Park", ["US"], "national", retired: true),
            place("wd:6", "Mont Blanc", ["CH", "FR"], "landmark"),
            place("wd:7", "Zürich Old Town", ["CH"], "landmark"),
            place("wd:8", "Ice Reserve", ["AQ"], "protected"),
        ])
    }
}
