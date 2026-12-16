import Foundation

/// One model's opinion of a place (catalog key `ai.<model>`, an array of five numbers in a fixed order:
/// featured 0/1, global rating, category rating, country rating, country-and-category rating; ratings 0...10).
/// Display / data only: no list, search, featured flag, scope or statistic uses it.
struct AIOpinion: Hashable, Sendable, Codable {
    let featured: Bool
    let globalRating: Double
    let categoryRating: Double
    let countryRating: Double
    let countryCategoryRating: Double

    init(featured: Bool, globalRating: Double, categoryRating: Double, countryRating: Double, countryCategoryRating: Double) {
        self.featured = featured
        self.globalRating = globalRating
        self.categoryRating = categoryRating
        self.countryRating = countryRating
        self.countryCategoryRating = countryCategoryRating
    }

    /// Nil for anything but exactly five finite numbers with `f` 0 or 1 and every rating in 0...10.
    init?(array values: [Double]) {
        guard values.count == 5, values[0] == 0 || values[0] == 1,
              values[1...].allSatisfy({ $0.isFinite && $0 >= 0 && $0 <= 10 }) else { return nil }
        self.init(featured: values[0] == 1, globalRating: values[1], categoryRating: values[2],
                  countryRating: values[3], countryCategoryRating: values[4])
    }

    var array: [Double] { [featured ? 1 : 0, globalRating, categoryRating, countryRating, countryCategoryRating] }

    init(from decoder: Decoder) throws {
        let values = try decoder.singleValueContainer().decode([Double].self)
        guard let value = AIOpinion(array: values) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Not a valid AI opinion"))
        }
        self = value
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(array)
    }
}

/// The opinions of the two models. Each is nil when absent or malformed; a malformed one never fails the place.
struct PlaceOpinions: Hashable, Sendable, Codable {
    var claude: AIOpinion?
    var gpt: AIOpinion?

    init(claude: AIOpinion? = nil, gpt: AIOpinion? = nil) {
        self.claude = claude
        self.gpt = gpt
    }

    private enum CodingKeys: String, CodingKey { case claude, gpt }

    /// Lenient: every problem (not an object, a wrong array) gives nil for that model only.
    init(from decoder: Decoder) throws {
        guard let c = try? decoder.container(keyedBy: CodingKeys.self) else { self.init(); return }
        self.init(claude: ((try? c.decodeIfPresent(AIOpinion.self, forKey: .claude)) ?? nil),
                  gpt: ((try? c.decodeIfPresent(AIOpinion.self, forKey: .gpt)) ?? nil))
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(claude, forKey: .claude)
        try c.encodeIfPresent(gpt, forKey: .gpt)
    }

    var isEmpty: Bool { claude == nil && gpt == nil }
}
