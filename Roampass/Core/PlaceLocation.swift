import Foundation

extension Place {
    /// "City, Region, Country" for one-line display, from the Home country's point of view: one country, at most one region.
    /// The city is left out when unknown, for a city or capital, and when it equals (ignoring case and diacritics) the shown
    /// region, the place name or the country name; a region equal to the country collapses as before.
    func locationLine(in catalog: Catalog, home: String) -> String {
        let country = countryNames(in: catalog, home: home)
        var parts: [String] = []
        let region = displayRegion(home: home).flatMap { $0 == country ? nil : $0 }
        if let city, subtype != "city", subtype != "capital" {
            let key = Place.fold(city)
            let taken = [region, name, country].compactMap { $0 }.map(Place.fold)
            if !taken.contains(key) { parts.append(city) }
        }
        if let region { parts.append(region) }
        parts.append(country)
        return parts.joined(separator: ", ")
    }

    /// The primary country's name only (Home when the place lists it, else the first code).
    func countryNames(in catalog: Catalog, home: String) -> String {
        guard let code = primaryCountry(home: home) else { return "" }
        return catalog.profile(for: code)?.name ?? code
    }

    /// The one region shown for the place: the region of its primary country.
    func displayRegion(home: String) -> String? { primaryRegion(home: home) }

    private static func fold(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
