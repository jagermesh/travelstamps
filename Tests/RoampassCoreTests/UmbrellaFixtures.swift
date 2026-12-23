import Foundation
@testable import RoampassCore

/// Shared builders for the series-umbrella tests (owner decision 2026-12-20): a UNESCO serial nomination whose parts are
/// separate places; the umbrella keeps its id so old visits resolve, but it is hidden everywhere unless the user visited it.
enum UmbrellaFixture {
    typealias F = TestFixtures

    /// `umbrella` nil = the key is absent from the JSON.
    static func row(_ id: String, _ name: String, _ codes: [String], pop: Int, kind: String = "landmark",
                    umbrella: String? = nil, interests: [String] = ["unesco"], featured: Bool = true, retired: Bool = false,
                    countryOnly: Bool = false) -> String {
        let cc = codes.map { "\"\($0)\"" }.joined(separator: ",")
        let u = umbrella.map { ",\"umbrella\":\($0)" } ?? ""
        let x = (retired ? ",\"retired\":true" : "") + (countryOnly ? ",\"countryOnly\":true" : "")
        let i = interests.isEmpty ? "" : ",\"interests\":[\(interests.map { "\"\($0)\"" }.joined(separator: ","))]"
        return """
        {"id":"\(id)","name":"\(name)","countryCodes":[\(cc)],"kind":"\(kind)","subtype":"x","biome":"forest",\
        "latitude":10,"longitude":20,"pop":\(pop),"rps_featured":\(featured)\(i)\(u)\(x)}
        """
    }

    static func profile(_ code: String) -> String {
        "{\"countryCode\":\"\(code)\",\"name\":\"\(code)\",\"regionalLabel\":\"Parks\",\"hasNationalParks\":true}"
    }

    /// The umbrella (DE, FR, IT; the loudest by popularity), two parts (DE, FR), one ordinary national park (DE).
    static func rows(umbrellaValue: String? = "true") -> [String] {
        [
            row("wd:um", "Alpha Series Umbrella", ["DE", "FR", "IT"], pop: 100, umbrella: umbrellaValue),
            row("wd:part1", "Alpha Part German", ["DE"], pop: 50),
            row("wd:part2", "Alpha Part French", ["FR"], pop: 40),
            row("wd:norm", "Alpha Normal Park", ["DE"], pop: 30, kind: "national", interests: []),
        ]
    }

    /// `aliases`: e.g. `{"wd:umold":"wd:um"}`.
    static func catalog(_ rows: [String], aliases: String? = nil) throws -> Catalog {
        let profiles = ["DE", "FR", "IT", "US"].map(profile).joined(separator: ",")
        let a = aliases.map { ",\"aliases\":\($0)" } ?? ""
        let json = "{\"places\":[\(rows.joined(separator: ","))],\"countries\":[\(profiles)]\(a)}"
        return try Catalog.decode(from: Data(json.utf8))
    }

    static func visit(_ place: String, day: Int = 1) -> Visit {
        let d = Date(timeIntervalSince1970: 1_600_000_000 + Double(day) * 86_400)
        return Visit(id: UUID(), placeID: place, visitedAt: d, note: "", inscription: "", stampSeed: 0, createdAt: d, updatedAt: d)
    }

    static func ids(_ ps: [Place]) -> [String] { ps.map(\.id) }
}
