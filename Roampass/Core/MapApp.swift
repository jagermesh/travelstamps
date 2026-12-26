import Foundation

/// The map apps a place can be opened in. The URLs are web links handed to the system: it opens the app
/// when it is installed, else the website. No app detection and no request from our code.
enum MapApp: CaseIterable, Sendable {
    case appleMaps, googleMaps, waze

    var title: String {
        switch self {
        case .appleMaps: "Apple Maps"
        case .googleMaps: "Google Maps"
        case .waze: "Waze"
        }
    }

    /// nil when the place has no finite coordinates.
    func url(for place: Place) -> URL? {
        guard place.latitude.isFinite, place.longitude.isFinite else { return nil }
        // Fixed decimals with a dot: interpolating a Double near zero gives "1e-07", which map apps do not read.
        let point = String(format: "%.6f,%.6f", place.latitude, place.longitude)
        let base: String
        let items: [URLQueryItem]
        switch self {
        case .appleMaps:
            base = "https://maps.apple.com/"
            items = [URLQueryItem(name: "ll", value: point), URLQueryItem(name: "q", value: place.name)]
        case .googleMaps:
            base = "https://www.google.com/maps/search/"
            items = [URLQueryItem(name: "api", value: "1"), URLQueryItem(name: "query", value: point)]
        case .waze:
            base = "https://waze.com/ul"
            items = [URLQueryItem(name: "ll", value: point), URLQueryItem(name: "navigate", value: "yes")]
        }
        var components = URLComponents(string: base)
        components?.queryItems = items
        // `URLComponents` leaves "+" as is, and web servers read it as a space.
        let query = components?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        components?.percentEncodedQuery = query
        return components?.url
    }
}
