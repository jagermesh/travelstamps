import Foundation

enum CatalogError: Error, Equatable {
    case duplicateID(String)
    case invalidCountryCode(String)
    case invalidLatitude(String)
    case invalidLongitude(String)
}

struct Catalog: Sendable {
    let places: [Place]
    let countries: [CountryProfile]
    private let index: [String: Place]

    private struct Payload: Decodable {
        let places: [Place]
        let countries: [CountryProfile]
    }

    private init(places: [Place], countries: [CountryProfile]) {
        self.places = places
        self.countries = countries
        self.index = Dictionary(uniqueKeysWithValues: places.map { ($0.id, $0) })
    }

    static func decode(from data: Data) throws -> Catalog {
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        var seen = Set<String>()
        for p in payload.places {
            guard seen.insert(p.id).inserted else { throw CatalogError.duplicateID(p.id) }
            for code in p.countryCodes where !isValid(code) { throw CatalogError.invalidCountryCode(code) }
            guard (-90.0...90.0).contains(p.latitude) else { throw CatalogError.invalidLatitude(p.id) }
            guard (-180.0...180.0).contains(p.longitude) else { throw CatalogError.invalidLongitude(p.id) }
        }
        for c in payload.countries where !isValid(c.countryCode) {
            throw CatalogError.invalidCountryCode(c.countryCode)
        }
        return Catalog(places: payload.places, countries: payload.countries)
    }

    private static func isValid(_ code: String) -> Bool {
        code.utf8.count == 2 && code.utf8.allSatisfy { $0 >= 65 && $0 <= 90 }
    }

    /// Lookup by ID; includes retired places so old visits still resolve.
    func place(id: String) -> Place? { index[id] }

    func profile(for countryCode: String) -> CountryProfile? {
        countries.first { $0.countryCode == countryCode }
    }

    /// The single scope / kind / text filter. Retired places are excluded; sorted by name.
    func places(in scope: Scope, homeCountry: String, kind: PlaceKind?, query: String) -> [Place] {
        let needle = Catalog.fold(query.trimmingCharacters(in: .whitespacesAndNewlines))
        var result: [(place: Place, key: String)] = []
        for p in places {
            if p.retired { continue }
            if scope == .home && !p.countryCodes.contains(homeCountry) { continue }
            if let kind = kind, p.kind != kind { continue }
            let key = Catalog.fold(p.name)
            if !needle.isEmpty && key.range(of: needle) == nil { continue }
            result.append((p, key))
        }
        result.sort { (a, b) -> Bool in
            if a.key != b.key { return a.key < b.key }
            return a.place.id < b.place.id
        }
        return result.map { $0.place }
    }

    /// Kinds that have at least one place in scope, in fixed order.
    func groups(in scope: Scope, homeCountry: String) -> [PlaceKind] {
        let present = Set(places(in: scope, homeCountry: homeCountry, kind: nil, query: "").map(\.kind))
        return PlaceKind.allCases.filter(present.contains)
    }

    func label(for kind: PlaceKind, homeCountry: String, scope: Scope) -> String {
        switch kind {
        case .national: return "National Parks"
        case .protected: return "Nature & Protected Areas"
        case .landmark: return "Landmarks"
        case .regional:
            if scope == .home, let p = profile(for: homeCountry) { return p.regionalLabel }
            return "Regional Parks"
        }
    }

    static func fold(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }
}

enum HomeCountry {
    /// Device region if the catalog has a profile for it, else US, else the first profile, else US.
    static func defaultCode(regionIdentifier: String?, catalog: Catalog) -> String {
        if let region = regionIdentifier?.uppercased(), catalog.profile(for: region) != nil { return region }
        if catalog.profile(for: "US") != nil { return "US" }
        return catalog.countries.first?.countryCode ?? "US"
    }
}
