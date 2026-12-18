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
    // "Fun facts" (all optional and lenient: a wrong type or an invalid value drops only that field).
    /// Inhabitants (> 0); shown only together with `populationYear`.
    public var population: Int?
    public var populationYear: Int?
    /// "century" or "millennium": `inceptionYear` is then a year inside that span, not an exact year. Any other value decodes to nil.
    public var inceptionPrecision: String?
    public var openedYear: Int?
    public var namedAfter: String?
    public var architect: String?
    public var architecturalStyle: String?
    public var heightMeters: Double?
    public var floors: Int?
    public var lengthMeters: Double?
    public var highestPoint: String?
    public var prominenceMeters: Double?
    /// At most 80 characters (longer texts decode to nil).
    public var nickname: String?
    public var motto: String?
    public var sources: [Attribution]

    private enum CodingKeys: String, CodingKey {
        case summary, shortDescription, inceptionYear, website, wikipediaURL, areaSquareKm, elevationMeters, managedBy, annualVisitors
        case unescoYear, phone, email, address, hours, fees, filmTitles, sources
        case population, populationYear, inceptionPrecision, openedYear, namedAfter, architect, architecturalStyle, heightMeters, floors
        case lengthMeters, highestPoint, prominenceMeters, nickname, motto
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // The old keys keep their strict decoding (a wrong type rejects the record).
        summary = try c.decodeIfPresent(String.self, forKey: .summary)
        shortDescription = try c.decodeIfPresent(String.self, forKey: .shortDescription)
        inceptionYear = try c.decodeIfPresent(Int.self, forKey: .inceptionYear)
        website = try c.decodeIfPresent(String.self, forKey: .website)
        wikipediaURL = try c.decodeIfPresent(String.self, forKey: .wikipediaURL)
        areaSquareKm = try c.decodeIfPresent(Double.self, forKey: .areaSquareKm)
        elevationMeters = try c.decodeIfPresent(Double.self, forKey: .elevationMeters)
        managedBy = try c.decodeIfPresent(String.self, forKey: .managedBy)
        annualVisitors = try c.decodeIfPresent(Int.self, forKey: .annualVisitors)
        unescoYear = try c.decodeIfPresent(Int.self, forKey: .unescoYear)
        phone = try c.decodeIfPresent(String.self, forKey: .phone)
        email = try c.decodeIfPresent(String.self, forKey: .email)
        address = try c.decodeIfPresent(String.self, forKey: .address)
        hours = try c.decodeIfPresent([DetailEntry].self, forKey: .hours)
        fees = try c.decodeIfPresent([FeeEntry].self, forKey: .fees)
        filmTitles = try c.decodeIfPresent([FilmTitle].self, forKey: .filmTitles)
        sources = try c.decode([Attribution].self, forKey: .sources)
        // The fun-fact keys are lenient: whatever is wrong with one of them drops that field only.
        func lenient<T: Decodable>(_ type: T.Type, _ key: CodingKeys) -> T? { ((try? c.decodeIfPresent(type, forKey: key)) ?? nil) }
        func positiveInt(_ key: CodingKeys) -> Int? { lenient(Int.self, key).flatMap { $0 > 0 ? $0 : nil } }
        func positiveNumber(_ key: CodingKeys) -> Double? { lenient(Double.self, key).flatMap { $0.isFinite && $0 > 0 ? $0 : nil } }
        func trimmed(_ key: CodingKeys, maxCharacters: Int? = nil) -> String? {
            guard let t = lenient(String.self, key)?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
            if let maxCharacters, t.count > maxCharacters { return nil }
            return t
        }
        population = positiveInt(.population)
        populationYear = lenient(Int.self, .populationYear)
        inceptionPrecision = lenient(String.self, .inceptionPrecision).flatMap { $0 == "century" || $0 == "millennium" ? $0 : nil }
        openedYear = positiveInt(.openedYear)
        namedAfter = trimmed(.namedAfter)
        architect = trimmed(.architect)
        architecturalStyle = trimmed(.architecturalStyle)
        heightMeters = positiveNumber(.heightMeters)
        floors = positiveInt(.floors)
        lengthMeters = positiveNumber(.lengthMeters)
        highestPoint = trimmed(.highestPoint)
        prominenceMeters = positiveNumber(.prominenceMeters)
        nickname = trimmed(.nickname, maxCharacters: 80)
        motto = trimmed(.motto, maxCharacters: 80)
    }

    public init(summary: String? = nil, shortDescription: String? = nil, inceptionYear: Int? = nil, website: String? = nil,
                wikipediaURL: String? = nil, areaSquareKm: Double? = nil, elevationMeters: Double? = nil, managedBy: String? = nil,
                annualVisitors: Int? = nil, unescoYear: Int? = nil, phone: String? = nil, email: String? = nil, address: String? = nil,
                hours: [DetailEntry]? = nil, fees: [FeeEntry]? = nil, filmTitles: [FilmTitle]? = nil,
                population: Int? = nil, populationYear: Int? = nil, inceptionPrecision: String? = nil, openedYear: Int? = nil,
                namedAfter: String? = nil, architect: String? = nil, architecturalStyle: String? = nil, heightMeters: Double? = nil,
                floors: Int? = nil, lengthMeters: Double? = nil, highestPoint: String? = nil, prominenceMeters: Double? = nil,
                nickname: String? = nil, motto: String? = nil, sources: [Attribution]) {
        self.summary = summary; self.shortDescription = shortDescription; self.inceptionYear = inceptionYear; self.website = website
        self.wikipediaURL = wikipediaURL; self.areaSquareKm = areaSquareKm; self.elevationMeters = elevationMeters
        self.managedBy = managedBy; self.annualVisitors = annualVisitors; self.unescoYear = unescoYear; self.phone = phone
        self.email = email; self.address = address; self.hours = hours; self.fees = fees; self.filmTitles = filmTitles
        self.population = population; self.populationYear = populationYear; self.inceptionPrecision = inceptionPrecision
        self.openedYear = openedYear; self.namedAfter = namedAfter; self.architect = architect; self.architecturalStyle = architecturalStyle
        self.heightMeters = heightMeters; self.floors = floors; self.lengthMeters = lengthMeters; self.highestPoint = highestPoint
        self.prominenceMeters = prominenceMeters; self.nickname = nickname; self.motto = motto; self.sources = sources
    }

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
        if (population != nil && populationYear != nil) || openedYear != nil || heightMeters != nil || floors != nil
            || lengthMeters != nil || prominenceMeters != nil { return true }
        if Self.present(namedAfter) || Self.present(architect) || Self.present(architecturalStyle) || Self.present(highestPoint)
            || Self.present(nickname) || Self.present(motto) { return true }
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

        func meters(_ m: Double) -> String {
            unit == .metric ? number(m, fractionDigits: 0) + " m" : number(m * 3.28084, fractionDigits: 0) + " ft"
        }

        if let p = population, let py = populationYear { out.append(Fact(label: "Population", value: number(Double(p), fractionDigits: 0) + " (\(py))")) }
        if let y = inceptionYear, let value = Self.yearText(y, precision: inceptionPrecision) { out.append(Fact(label: "Established", value: value)) }
        if let y = openedYear { out.append(Fact(label: "Opened", value: String(y))) }
        if let t = text(namedAfter) { out.append(Fact(label: "Named after", value: t)) }
        if let t = text(nickname) { out.append(Fact(label: "Nickname", value: t)) }
        if let t = text(motto) { out.append(Fact(label: "Motto", value: t)) }
        if let t = text(architect) { out.append(Fact(label: "Architect", value: t)) }
        if let t = text(architecturalStyle) { out.append(Fact(label: "Style", value: t)) }
        if let m = heightMeters { out.append(Fact(label: "Height", value: meters(m))) }
        if let f = floors { out.append(Fact(label: "Floors", value: String(f))) }
        if let m = lengthMeters {
            let value: String
            if unit == .metric {
                if m < 1000 { value = number(m, fractionDigits: 0) + " m" }
                else { let km = m / 1000; value = number(km, fractionDigits: km < 10 ? 1 : 0) + " km" }
            } else {
                let ft = m * 3.28084
                if ft < 5280 { value = number(ft, fractionDigits: 0) + " ft" }
                else { let mi = m / 1609.344; value = number(mi, fractionDigits: mi < 10 ? 1 : 0) + " mi" }
            }
            out.append(Fact(label: "Length", value: value))
        }
        if let km2 = areaSquareKm, km2 >= 0.05 {
            let value = unit == .metric ? km2 : km2 * 0.386102
            let s = number(value, fractionDigits: value < 10 ? 1 : 0)
            out.append(Fact(label: "Area", value: s + (unit == .metric ? " km²" : " mi²")))
        }
        if let m = elevationMeters { out.append(Fact(label: "Elevation", value: meters(m))) }
        if let m = prominenceMeters { out.append(Fact(label: "Prominence", value: meters(m))) }
        if let t = text(highestPoint) { out.append(Fact(label: "Highest point", value: t)) }
        if let m = text(managedBy) { out.append(Fact(label: "Managed by", value: m)) }
        if let v = annualVisitors { out.append(Fact(label: "Annual visitors", value: number(Double(v), fractionDigits: 0))) }
        if let y = unescoYear { out.append(Fact(label: "UNESCO World Heritage", value: String(y))) }
        if let a = text(address) { out.append(Fact(label: "Address", value: a)) }
        if let p = text(phone) { out.append(Fact(label: "Phone", value: p)) }
        if let e = text(email) { out.append(Fact(label: "Email", value: e)) }
        return out
    }

    /// "1832", "100 BC", "5th century", "5th century BC", "2nd millennium BC"; nil for year 0 (there is none).
    static func yearText(_ year: Int, precision: String?) -> String? {
        guard year != 0 else { return nil }
        let bc = year < 0
        let n = abs(year)
        func ordinal(_ k: Int) -> String {
            let tail = k % 100
            if (11...13).contains(tail) { return "\(k)th" }
            switch k % 10 {
            case 1: return "\(k)st"
            case 2: return "\(k)nd"
            case 3: return "\(k)rd"
            default: return "\(k)th"
            }
        }
        let suffix = bc ? " BC" : ""
        switch precision {
        case "century": return ordinal((n + 99) / 100) + " century" + suffix
        case "millennium": return ordinal((n + 999) / 1000) + " millennium" + suffix
        default: return String(n) + suffix
        }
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
