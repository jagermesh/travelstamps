import Foundation

/// Unit system used when formatting area and elevation.
public enum MeasurementSystem: Sendable {
    case metric
    case imperial
}

/// A label/value pair ready for display.
public struct Fact: Equatable, Sendable {
    public let label: String
    public let value: String

    public init(label: String, value: String) {
        self.label = label
        self.value = value
    }
}

/// Where a piece of details data comes from (shown next to the data in the UI).
public struct Attribution: Codable, Hashable, Sendable {
    public let name: String
    public let license: String
    public let url: String

    public init(name: String, license: String, url: String) {
        self.name = name
        self.license = license
        self.url = url
    }
}

public struct DetailEntry: Codable, Equatable, Sendable {
    public let title: String
    public let text: String

    public init(title: String, text: String) {
        self.title = title
        self.text = text
    }
}

public struct FeeEntry: Codable, Equatable, Sendable {
    public let title: String
    public let cost: String
    public let text: String

    public init(title: String, cost: String, text: String) {
        self.title = title
        self.cost = cost
        self.text = text
    }
}

/// A film or series shot at a place: the title, its Wikidata item and, when known, its IMDb id (`tt` plus 7 to 9 digits).
public struct FilmTitle: Codable, Equatable, Sendable {
    public let title: String
    public let qid: String?
    public let imdb: String?
    /// The release year when known (missing, null, non-integer, negative or 0 decode to nil).
    public let year: Int?

    public init(title: String, qid: String? = nil, imdb: String? = nil, year: Int? = nil) {
        self.title = title
        self.qid = qid
        self.imdb = imdb
        self.year = year
    }

    private enum CodingKeys: String, CodingKey { case title, qid, imdb, year }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = try c.decode(String.self, forKey: .title)
        qid = try c.decodeIfPresent(String.self, forKey: .qid)
        imdb = try c.decodeIfPresent(String.self, forKey: .imdb)
        let y = ((try? c.decodeIfPresent(Int.self, forKey: .year)) ?? nil)
        year = y.flatMap { $0 > 0 ? $0 : nil }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(title, forKey: .title)
        try c.encodeIfPresent(qid, forKey: .qid)
        try c.encodeIfPresent(imdb, forKey: .imdb)
        try c.encodeIfPresent(year, forKey: .year)
    }

    /// "Title (2011)" when the year is known and plausible, otherwise the title (see `FilmLabel`).
    public func displayText(currentYear: Int = FilmLabel.currentYear) -> String {
        FilmLabel.text(title: title, year: year, currentYear: currentYear)
    }

    /// The IMDb page of the title; nil without a well-formed id (`^tt\d{7,9}$`).
    public var imdbURL: URL? {
        guard let imdb, imdb.hasPrefix("tt"), (9...11).contains(imdb.count), imdb.dropFirst(2).allSatisfy({ $0.isASCII && $0.isNumber })
        else { return nil }
        return URL(string: "https://www.imdb.com/title/\(imdb)/")
    }
}

/// Extra, optional information about one place. Read-only, bundled.
public struct PlaceDetails: Codable, Equatable, Sendable {
    public var summary: String?
    public var shortDescription: String?
    public var inceptionYear: Int?
    public var website: String?
    public var wikipediaURL: String?
    public var areaSquareKm: Double?
    public var elevationMeters: Double?
    public var managedBy: String?
    public var annualVisitors: Int?
    public var unescoYear: Int?
    public var phone: String?
    public var email: String?
    public var address: String?
    public var hours: [DetailEntry]?
    public var fees: [FeeEntry]?
    /// Films and series shot here (catalog agent's `filmTitles`), popularity order; the app shows at most 6.
    public var filmTitles: [FilmTitle]?
    public var sources: [Attribution]

    private static func present(_ s: String?) -> Bool {
        guard let s else { return false }
        return !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// True when at least one displayable field (anything but `sources`) has a value.
    public var hasContent: Bool {
        if Self.present(summary) || Self.present(shortDescription) || Self.present(website)
            || Self.present(wikipediaURL) || Self.present(managedBy) || Self.present(phone)
            || Self.present(email) || Self.present(address) { return true }
        if inceptionYear != nil || areaSquareKm != nil || elevationMeters != nil
            || annualVisitors != nil || unescoYear != nil { return true }
        if let hours, !hours.isEmpty { return true }
        if let fees, !fees.isEmpty { return true }
        if let filmTitles, !filmTitles.isEmpty { return true }
        return false
    }

    /// Sources to show, in order, without exact duplicates.
    public func requiredAttributions() -> [Attribution] {
        var seen = Set<Attribution>()
        return sources.filter { seen.insert($0).inserted }
    }

    /// Label/value rows in a fixed order; only fields that are present.
    public func facts(unit: MeasurementSystem, locale: Locale = Locale(identifier: "en_US")) -> [Fact] {
        var out: [Fact] = []
        func text(_ s: String?) -> String? {
            guard let s else { return nil }
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? nil : t
        }
        func number(_ v: Double, fractionDigits: Int) -> String {
            let f = NumberFormatter()
            f.locale = locale
            f.numberStyle = .decimal
            f.usesGroupingSeparator = true
            f.minimumFractionDigits = 0
            f.maximumFractionDigits = fractionDigits
            return f.string(from: NSNumber(value: v)) ?? String(v)
        }

        if let y = inceptionYear { out.append(Fact(label: "Established", value: String(y))) }
        if let m = text(managedBy) { out.append(Fact(label: "Managed by", value: m)) }
        if let km2 = areaSquareKm {
            let value = unit == .metric ? km2 : km2 * 0.386102
            let s = number(value, fractionDigits: value < 10 ? 1 : 0)
            out.append(Fact(label: "Area", value: s + (unit == .metric ? " km²" : " mi²")))
        }
        if let m = elevationMeters {
            let value = unit == .metric ? m : m * 3.28084
            out.append(Fact(label: "Elevation", value: number(value, fractionDigits: 0) + (unit == .metric ? " m" : " ft")))
        }
        if let v = annualVisitors { out.append(Fact(label: "Annual visitors", value: number(Double(v), fractionDigits: 0))) }
        if let y = unescoYear { out.append(Fact(label: "UNESCO World Heritage", value: String(y))) }
        if let a = text(address) { out.append(Fact(label: "Address", value: a)) }
        if let p = text(phone) { out.append(Fact(label: "Phone", value: p)) }
        if let e = text(email) { out.append(Fact(label: "Email", value: e)) }
        return out
    }

    /// The summary cut at the last sentence end that fits `maxCharacters`.
    /// If not even the first sentence fits, cuts at a word boundary and adds "…".
    public func summaryForDisplay(maxCharacters: Int) -> String? {
        guard let raw = summary else { return nil }
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let chars = Array(text)
        if chars.count <= maxCharacters { return text }

        // Index (exclusive) of the last sentence end within the limit.
        var lastEnd: Int?
        for i in 0..<min(chars.count, maxCharacters) where ".!?".contains(chars[i]) {
            let next = i + 1
            if next == chars.count || chars[next].isWhitespace { lastEnd = next }
        }
        if let end = lastEnd { return String(chars[0..<end]) }

        let limit = max(0, maxCharacters)
        var cut = limit
        if limit < chars.count, !chars[limit].isWhitespace,
           let ws = chars[0..<limit].lastIndex(where: { $0.isWhitespace }), ws > 0 {
            cut = ws
        }
        let head = String(chars[0..<cut]).trimmingCharacters(in: .whitespacesAndNewlines)
        return head + "…"
    }
}
