import Foundation
import Testing
@testable import RoampassCore

/// "Open in Apple Maps / Google Maps / Waze": the URL handed to the system for a place.
@Suite struct MapAppTests {
    private func place(name: String = "Yosemite", lat: Double, lon: Double, id: String = "wd:Q180402") -> Place {
        Place(id: id, name: name, countryCodes: ["US"], kind: .national, subtype: "x", biome: .forest,
              latitude: lat, longitude: lon, region: "California", city: "Mariposa")
    }

    private func parts(_ app: MapApp, _ place: Place) throws -> URLComponents {
        let url = try #require(app.url(for: place))
        return try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
    }

    /// Query items as name -> decoded value; fails on a repeated name.
    private func query(_ parts: URLComponents) throws -> [String: String] {
        let items = parts.queryItems ?? []
        try #require(Set(items.map(\.name)).count == items.count, "repeated query item in \(items)")
        return Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
    }

    private func coordinateKey(_ app: MapApp) -> String {
        app == .googleMaps ? "query" : "ll"
    }

    /// The "lat,lon" item of the app's URL: plain decimals with a dot, no exponent, no grouping, no spaces.
    private func coordinates(_ app: MapApp, _ place: Place) throws -> (lat: Double, lon: Double) {
        let value = try #require(try query(parts(app, place))[coordinateKey(app)])
        let numbers = value.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
        try #require(numbers.count == 2, "expected lat,lon, got \(value)")
        for number in numbers {
            try #require(number.wholeMatch(of: /-?[0-9]+(\.[0-9]+)?/) != nil, "not a plain decimal: \(number)")
        }
        return (try #require(Double(numbers[0])), try #require(Double(numbers[1])))
    }

    @Test func appsAreListedAsAppleGoogleWaze() {
        #expect(MapApp.allCases == [.appleMaps, .googleMaps, .waze])
    }

    @Test func titlesNameTheApps() {
        #expect(MapApp.allCases.map(\.title) == ["Apple Maps", "Google Maps", "Waze"])
    }

    @Test func appleURLCarriesCoordinatesAndName() throws {
        let p = place(lat: 37.8651, lon: -119.5383)
        let url = try parts(.appleMaps, p)
        #expect(url.scheme == "https")
        #expect(url.host == "maps.apple.com")
        #expect(url.path == "/")
        let items = try query(url)
        #expect(Set(items.keys) == ["ll", "q"])
        #expect(items["q"] == "Yosemite")
        let c = try coordinates(.appleMaps, p)
        #expect(abs(c.lat - 37.8651) < 0.000_01)
        #expect(abs(c.lon - -119.5383) < 0.000_01)
    }

    @Test func googleURLIsTheDocumentedUniversalSearchURL() throws {
        let p = place(lat: 37.8651, lon: -119.5383)
        let url = try parts(.googleMaps, p)
        #expect(url.scheme == "https")
        #expect(url.host == "www.google.com")
        #expect(url.path == "/maps/search/")
        let items = try query(url)
        #expect(Set(items.keys) == ["api", "query"])
        #expect(items["api"] == "1")
        let c = try coordinates(.googleMaps, p)
        #expect(abs(c.lat - 37.8651) < 0.000_01)
        #expect(abs(c.lon - -119.5383) < 0.000_01)
    }

    @Test func wazeURLNavigatesToTheCoordinates() throws {
        let p = place(lat: 37.8651, lon: -119.5383)
        let url = try parts(.waze, p)
        #expect(url.scheme == "https")
        #expect(url.host == "waze.com")
        #expect(url.path == "/ul")
        let items = try query(url)
        #expect(Set(items.keys) == ["ll", "navigate"])
        #expect(items["navigate"] == "yes")
        let c = try coordinates(.waze, p)
        #expect(abs(c.lat - 37.8651) < 0.000_01)
        #expect(abs(c.lon - -119.5383) < 0.000_01)
    }

    @Test(arguments: [
        (-33.856784, 151.215297),
        (-54.801912, -68.302951),
        (64.1466, -21.9426),
        (90.0, 180.0),
        (-90.0, -180.0),
        (0.0, 0.0),
    ])
    func everyAppKeepsSignAndOrderOfCoordinates(lat: Double, lon: Double) throws {
        for app in MapApp.allCases {
            let c = try coordinates(app, place(lat: lat, lon: lon))
            #expect(abs(c.lat - lat) < 0.000_01, "\(app)")
            #expect(abs(c.lon - lon) < 0.000_01, "\(app)")
        }
    }

    /// `"\(1e-07)"` is "1e-07": map apps do not read that.
    @Test(arguments: [
        (0.000_000_1, -0.000_000_1),
        (-0.000_05, 0.000_05),
        (5e-324, -1e-300),
    ])
    func coordinatesNearZeroAreNeverInScientificNotation(lat: Double, lon: Double) throws {
        for app in MapApp.allCases {
            let c = try coordinates(app, place(lat: lat, lon: lon))
            #expect(abs(c.lat - lat) < 0.000_01, "\(app)")
            #expect(abs(c.lon - lon) < 0.000_01, "\(app)")
        }
    }

    @Test(arguments: [
        "Devils Tower National Monument",
        "Lewis & Clark",
        "Site #4",
        "Arches&navigate=yes&ll=0,0",
        "Park?q=other#fragment",
        "100% Wild %26 Free",
        "Zürich Old Town",
        "Софія Київська",
        "富士山",
        "Ha\u{2bb}ena State Park \u{1F3DE}",
    ])
    func appleNameStaysInsideTheQItem(name: String) throws {
        let p = place(name: name, lat: 10.5, lon: -20.25)
        let url = try parts(.appleMaps, p)
        #expect(url.host == "maps.apple.com")
        #expect(url.fragment == nil)
        #expect((url.queryItems ?? []).map(\.name).sorted() == ["ll", "q"])
        #expect(try query(url)["q"] == name)
        let c = try coordinates(.appleMaps, p)
        #expect(abs(c.lat - 10.5) < 0.000_01)
        #expect(abs(c.lon - -20.25) < 0.000_01)
    }

    /// Web servers read a literal "+" in a query as a space, and `queryItems` decodes it back as "+": look at the encoded query.
    @Test(arguments: ["C+C Garden", "+", "A + B++"])
    func appleNameWithAPlusIsPercentEncoded(name: String) throws {
        let url = try parts(.appleMaps, place(name: name, lat: 10.5, lon: -20.25))
        let encoded = try #require(url.percentEncodedQuery)
        #expect(encoded.contains("%2B"), "\(encoded)")
        #expect(!encoded.contains("+"), "\(encoded)")
        #expect(try query(url)["q"] == name)
    }

    @Test(arguments: [MapApp.googleMaps, MapApp.waze])
    func googleAndWazeURLsDependOnCoordinatesOnly(app: MapApp) throws {
        let first = place(name: "Lewis & Clark #1", lat: 10.5, lon: -20.25, id: "wd:Q111111")
        let second = place(name: "富士山", lat: 10.5, lon: -20.25, id: "tsp:some-other-place")
        let url = try #require(app.url(for: first))
        #expect(url == app.url(for: second))
        #expect(url.fragment == nil)
    }

    @Test func noURLCarriesThePlaceId() throws {
        for app in MapApp.allCases {
            let url = try #require(app.url(for: place(lat: 10.5, lon: -20.25, id: "tsp:secret-marker")))
            #expect(!url.absoluteString.contains("secret-marker"), "\(app)")
        }
    }

    @Test(arguments: [
        (Double.nan, 10.0),
        (10.0, Double.nan),
        (Double.infinity, 10.0),
        (10.0, -Double.infinity),
        (Double.nan, Double.nan),
    ])
    func nonFiniteCoordinatesGiveNoURL(lat: Double, lon: Double) {
        for app in MapApp.allCases {
            #expect(app.url(for: place(lat: lat, lon: lon)) == nil, "\(app)")
        }
    }
}
