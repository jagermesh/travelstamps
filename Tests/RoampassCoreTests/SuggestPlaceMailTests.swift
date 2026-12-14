import Testing
import Foundation
@testable import RoampassCore

// Assumed Core API:
//   struct GeoPosition { var latitude: Double; var longitude: Double; var horizontalAccuracy: Double
//                        init(latitude:longitude:horizontalAccuracy:) }
//   enum SuggestPlaceMail { static func url(position: GeoPosition?) -> URL }   // mailto:apps@jagermesh.com
struct SuggestPlaceMailTests {
    private func parts(_ position: GeoPosition?) throws -> (URLComponents, [String: String], [String]) {
        let url = SuggestPlaceMail.url(position: position)
        let comps = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        var q: [String: String] = [:]
        for item in comps.queryItems ?? [] { q[item.name] = item.value ?? "" }
        let lines = (q["body"] ?? "").components(separatedBy: "\n")
        return (comps, q, lines)
    }

    @Test func addressSubjectAndSchemeAreFixed() throws {
        let (comps, q, _) = try parts(nil)
        #expect(comps.scheme == "mailto")
        #expect(comps.path == "apps@jagermesh.com")
        #expect(q["subject"] == "Roampass: suggest a place")
        #expect(Set(q.keys) == ["subject", "body"], "nothing else in the URL")
    }

    @Test func bodyHasEmptyFieldsALocationLineAndAnEditNote() throws {
        let (_, q, lines) = try parts(GeoPosition(latitude: 46.123456, longitude: 7.98765, horizontalAccuracy: 37.77))
        #expect(lines.contains("Place name:"))
        #expect(lines.contains("Country:"))
        #expect(lines.contains("Location: 46.1235, 7.9877"))
        #expect(lines.filter { $0.hasPrefix("Location:") }.count == 1)
        let note = lines.filter { !$0.isEmpty && !$0.hasPrefix("Place name:") && !$0.hasPrefix("Country:") && !$0.hasPrefix("Location:") }
        #expect(note.count == 1, "exactly one note line: \(note)")
        #expect(note.first?.localizedCaseInsensitiveContains("edit") == true)
        #expect(!(q["body"] ?? "").contains("37.77") && !(q["body"] ?? "").lowercased().contains("accuracy"), "the accuracy is not sent")
    }

    @Test func noLocationLineWithoutAPosition() throws {
        let (_, q, lines) = try parts(nil)
        #expect(!(q["body"] ?? "").contains("Location"))
        #expect(lines.contains("Place name:") && lines.contains("Country:"))
    }

    @Test(arguments: [(-33.8567844, 151.2152967, "-33.8568, 151.2153"), (0.00004, -0.00004, "0.0000, -0.0000"),
                      (45, 10, "45.0000, 10.0000"), (-0.5, -179.99996, "-0.5000, -180.0000")])
    func locationIsRoundedToFourDecimalsWithADotSeparator(_ c: (Double, Double, String)) throws {
        let (_, _, lines) = try parts(GeoPosition(latitude: c.0, longitude: c.1, horizontalAccuracy: 5))
        let line = try #require(lines.first { $0.hasPrefix("Location:") })
        // "-0.0000" is acceptable for tiny negatives; compare numerically as well.
        let numbers = line.dropFirst("Location:".count).split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
        #expect(numbers.count == 2)
        #expect(abs(numbers[0] - c.0) <= 0.00005 + 1e-9 && abs(numbers[1] - c.1) <= 0.00005 + 1e-9)
        #expect(line.split(separator: ",").allSatisfy { $0.split(separator: ".").last?.trimmingCharacters(in: .whitespaces).count == 4 })
        if c.2 != "0.0000, -0.0000" && c.2 != "-0.5000, -180.0000" { #expect(line == "Location: \(c.2)") }
    }

    @Test func urlIsPercentEncodedAndRoundTrips() throws {
        let url = SuggestPlaceMail.url(position: GeoPosition(latitude: 1.5, longitude: 2.5, horizontalAccuracy: 3))
        let s = url.absoluteString
        #expect(s.hasPrefix("mailto:apps@jagermesh.com?"))
        #expect(!s.contains(" ") && !s.contains("\n"))
        #expect(s.contains("Roampass:%20suggest%20a%20place") || s.contains("Roampass%3A%20suggest%20a%20place"))
        #expect(s.contains("%0A"), "line breaks are encoded")
        let comps = try #require(URLComponents(string: s))
        #expect(comps.queryItems?.first { $0.name == "subject" }?.value == "Roampass: suggest a place")
        let body = try #require(comps.queryItems?.first { $0.name == "body" }?.value)
        #expect(body.contains("Location: 1.5000, 2.5000"))
        #expect(URL(string: s) == url)
    }
}

// Assumed Core API:  enum WrongPictureMail { static func url(placeName: String, placeID: String) -> URL }
struct WrongPictureMailTests {
    private func parts(_ name: String, _ id: String) throws -> (URL, [String: String], [String]) {
        let url = WrongPictureMail.url(placeName: name, placeID: id)
        let comps = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        var q: [String: String] = [:]
        for item in comps.queryItems ?? [] { q[item.name] = item.value ?? "" }
        return (url, q, (q["body"] ?? "").components(separatedBy: "\n"))
    }

    @Test func addressSubjectAndBodyLines() throws {
        let (url, q, lines) = try parts("Yosemite National Park", "wd:Q123")
        let comps = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(comps.scheme == "mailto" && comps.path == "apps@jagermesh.com")
        #expect(q["subject"] == "Roampass: wrong picture")
        #expect(Set(q.keys) == ["subject", "body"])
        #expect(lines.filter { !$0.isEmpty } == ["Place: Yosemite National Park", "ID: wd:Q123",
                                                   "Tell me what is wrong with the picture (optional):"])
    }

    @Test func slugIdsWork() throws {
        let (_, _, lines) = try parts("Local Spot", "tsp:local-spot")
        #expect(lines.contains("ID: tsp:local-spot") && lines.contains("Place: Local Spot"))
    }

    @Test(arguments: ["Fish & Chips Bay", "Hash # Point", "Plus + Peak", "Quote \"Rock\" and 'Cove'", "Zürich Älpli Café",
                      "Mount Fuji 🗻 🌋", "Line\nBreak", "100% Natural =  Park ?x=1&y=2", "日本アルプス"])
    func namesRoundTripThroughPercentEncoding(_ name: String) throws {
        let url = WrongPictureMail.url(placeName: name, placeID: "wd:Q9")
        let s = url.absoluteString
        #expect(s.hasPrefix("mailto:apps@jagermesh.com?"))
        #expect(!s.contains(" ") && !s.contains("\n") && !s.contains("#") && s.filter { $0 == "?" }.count == 1,
                "reserved characters of the name are encoded: \(s)")
        let comps = try #require(URLComponents(string: s))
        #expect(comps.queryItems?.map(\.name) == ["subject", "body"])
        let body = try #require(comps.queryItems?.first { $0.name == "body" }?.value)
        let expectedName = name.replacingOccurrences(of: "\n", with: " ")
        #expect(body.contains("Place: \(name)") || body.contains("Place: \(expectedName)"), "\(body)")
        #expect(body.contains("ID: wd:Q9"))
        #expect(comps.queryItems?.first { $0.name == "subject" }?.value == "Roampass: wrong picture")
        #expect(URL(string: s) == url)
    }

    @Test func nothingElseIsInTheBody() throws {
        let (_, q, _) = try parts("Name", "wd:Q1")
        #expect(q["body"] == "Place: Name\nID: wd:Q1\n\nTell me what is wrong with the picture (optional):"
                || q["body"] == "Place: Name\nID: wd:Q1\nTell me what is wrong with the picture (optional):")
        let lower = (q["body"] ?? "").lowercased()
        for word in ["location", "device", "ios", "version", "user", "latitude"] { #expect(!lower.contains(word), "\(word)") }
    }
}
