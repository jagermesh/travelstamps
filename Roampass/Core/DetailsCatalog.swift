import Foundation

/// A details record that breaks a data rule; the whole catalog is rejected.
public enum DetailsError: Error, Equatable {
    case invalid(id: String, reason: String)
}

/// Bundled, read-only details keyed by place ID.
public struct DetailsCatalog: Sendable {
    private let records: [String: PlaceDetails]

    private struct Root: Decodable {
        let details: [String: PlaceDetails]
    }

    public init(records: [String: PlaceDetails] = [:]) {
        self.records = records
    }

    public func details(for placeID: String) -> PlaceDetails? {
        records[placeID]
    }

    /// Decodes and validates. Malformed JSON throws `DecodingError`; a rule violation throws `DetailsError`.
    public static func decode(from data: Data) throws -> DetailsCatalog {
        let root = try JSONDecoder().decode(Root.self, from: data)
        for (id, d) in root.details.sorted(by: { $0.key < $1.key }) {
            if let reason = violation(in: d) { throw DetailsError.invalid(id: id, reason: reason) }
        }
        return DetailsCatalog(records: root.details)
    }

    private static func isWebURL(_ s: String) -> Bool {
        guard !s.contains(where: \.isWhitespace),
              let c = URLComponents(string: s),
              let scheme = c.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = c.host, !host.isEmpty else { return false }
        return true
    }

    private static func isEmail(_ s: String) -> Bool {
        guard !s.contains(where: \.isWhitespace) else { return false }
        let parts = s.split(separator: "@", omittingEmptySubsequences: false)
        return parts.count == 2 && !parts[0].isEmpty && !parts[1].isEmpty
    }

    private static func violation(in d: PlaceDetails) -> String? {
        if let w = d.website, !isWebURL(w) { return "website" }
        if let w = d.wikipediaURL, !isWebURL(w) { return "wikipediaURL" }
        if let e = d.email, !isEmail(e) { return "email" }
        for (key, year) in [("inceptionYear", d.inceptionYear), ("unescoYear", d.unescoYear)] {
            if let y = year, !(1000...2100).contains(y) { return key }
        }
        if let a = d.areaSquareKm, !(a >= 0) { return "areaSquareKm" }
        if let v = d.annualVisitors, v < 0 { return "annualVisitors" }
        if let e = d.elevationMeters, !(e >= -500 && e <= 9000) { return "elevationMeters" }
        let hasSummary = !(d.summary ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if hasSummary {
            let licensed = d.sources.contains { !$0.license.trimmingCharacters(in: .whitespaces).isEmpty }
            if !licensed { return "summary needs a source with a license" }
        }
        if !d.hasContent && d.sources.isEmpty { return "empty record" }
        return nil
    }
}
