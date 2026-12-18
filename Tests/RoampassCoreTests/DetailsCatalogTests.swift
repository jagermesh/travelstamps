import Foundation
import Testing
@testable import RoampassCore

enum DetailsFixtures {
    static let wiki = "{\"name\":\"Wikipedia\",\"license\":\"CC BY-SA 4.0\",\"url\":\"https://en.wikipedia.org/wiki/Yosemite_National_Park\"}"
    static let wikidata = "{\"name\":\"Wikidata\",\"license\":\"CC0\",\"url\":\"https://www.wikidata.org/wiki/Q1\"}"

    /// One record from raw field fragments; `sources` defaults to a valid Wikipedia source.
    static func data(_ fields: String, sources: String? = nil, id: String = "wd:Q1") -> Data {
        let src = sources ?? "[\(wiki)]"
        let sep = fields.isEmpty ? "" : ","
        return Data("{\"details\":{\"\(id)\":{\(fields)\(sep)\"sources\":\(src)}}}".utf8)
    }

    static func record(_ fields: String, sources: String? = nil) throws -> PlaceDetails {
        let catalog = try DetailsCatalog.decode(from: data(fields, sources: sources))
        return try #require(catalog.details(for: "wd:Q1"))
    }
}

@Suite struct DetailsCatalogTests {
    private func rejects(_ fields: String, sources: String? = nil) -> Bool {
        do { _ = try DetailsCatalog.decode(from: DetailsFixtures.data(fields, sources: sources)); return false }
        catch { return error is DetailsError }
    }

    private func accepts(_ fields: String, sources: String? = nil) -> Bool {
        (try? DetailsCatalog.decode(from: DetailsFixtures.data(fields, sources: sources))) != nil
    }

    @Test func decodesAllFields() throws {
        let fields = """
        "summary":"Big valley.","shortDescription":"national park in California","inceptionYear":1890,
        "website":"https://www.nps.gov/yose","wikipediaURL":"https://en.wikipedia.org/wiki/Yosemite_National_Park",
        "areaSquareKm":3027.0,"elevationMeters":4000.5,"managedBy":"National Park Service","annualVisitors":3000000,
        "unescoYear":1984,"phone":"555-0100","email":"info@example.org","address":"1 Valley Rd",
        "hours":[{"title":"Visitor center","text":"9-5"}],
        "fees":[{"title":"Vehicle","cost":"$35","text":"7 days"}]
        """
        let d = try DetailsFixtures.record(fields)
        #expect(d.summary == "Big valley.")
        #expect(d.shortDescription == "national park in California")
        #expect(d.inceptionYear == 1890)
        #expect(d.website == "https://www.nps.gov/yose")
        #expect(d.wikipediaURL == "https://en.wikipedia.org/wiki/Yosemite_National_Park")
        #expect(d.areaSquareKm == 3027.0)
        #expect(d.elevationMeters == 4000.5)
        #expect(d.managedBy == "National Park Service")
        #expect(d.annualVisitors == 3_000_000)
        #expect(d.unescoYear == 1984)
        #expect(d.phone == "555-0100")
        #expect(d.email == "info@example.org")
        #expect(d.address == "1 Valley Rd")
        #expect(d.hours == [DetailEntry(title: "Visitor center", text: "9-5")])
        #expect(d.fees == [FeeEntry(title: "Vehicle", cost: "$35", text: "7 days")])
        #expect(d.sources == [Attribution(name: "Wikipedia", license: "CC BY-SA 4.0",
                                          url: "https://en.wikipedia.org/wiki/Yosemite_National_Park")])
    }

    @Test func absentOptionalFieldsAreNil() throws {
        let d = try DetailsFixtures.record("\"inceptionYear\":1900")
        #expect(d.summary == nil)
        #expect(d.website == nil)
        #expect(d.areaSquareKm == nil)
        #expect(d.hours == nil)
        #expect(d.fees == nil)
    }

    @Test func unknownIDReturnsNil() throws {
        let c = try DetailsCatalog.decode(from: DetailsFixtures.data("\"inceptionYear\":1900"))
        #expect(c.details(for: "wd:Q999") == nil)
        #expect(c.details(for: "") == nil)
        #expect(c.details(for: "WD:Q1") == nil)
        #expect(c.details(for: "wd:Q1") != nil)
    }

    @Test func emptyCatalogDecodes() throws {
        let c = try DetailsCatalog.decode(from: Data("{\"details\":{}}".utf8))
        #expect(c.details(for: "wd:Q1") == nil)
    }

    @Test func unknownExtraFieldsAreIgnored() throws {
        let data = Data("""
        {"version":3,"details":{"wd:Q1":{"inceptionYear":1900,"futureField":{"a":1},
        "sources":[{"name":"Wikidata","license":"CC0","url":"https://www.wikidata.org/wiki/Q1","extra":true}]}}}
        """.utf8)
        let c = try DetailsCatalog.decode(from: data)
        #expect(c.details(for: "wd:Q1")?.inceptionYear == 1900)
    }

    @Test func malformedJSONThrowsDecodingError() {
        #expect(throws: DecodingError.self) {
            _ = try DetailsCatalog.decode(from: Data("{\"details\":".utf8))
        }
        #expect(throws: DecodingError.self) {
            _ = try DetailsCatalog.decode(from: Data("[]".utf8))
        }
    }

    @Test func invalidWebsiteThrows() {
        for bad in ["ftp://example.org", "not a url", "https://", "javascript:alert(1)", ""] {
            #expect(rejects("\"website\":\"\(bad)\""), "website \(bad)")
        }
        #expect(accepts("\"website\":\"http://example.org\""))
        #expect(accepts("\"website\":\"https://example.org/a?b=1\""))
    }

    @Test func invalidWikipediaURLThrows() {
        for bad in ["ftp://en.wikipedia.org/wiki/X", "Yosemite", "https://"] {
            #expect(rejects("\"wikipediaURL\":\"\(bad)\""), "wikipediaURL \(bad)")
        }
        #expect(accepts("\"wikipediaURL\":\"https://en.wikipedia.org/wiki/X\""))
    }

    @Test func invalidEmailThrows() {
        for bad in ["a@@b.com", "@b.com", "a@", "ab.com", "a@b@c.com"] {
            #expect(rejects("\"email\":\"\(bad)\""), "email \(bad)")
        }
        #expect(accepts("\"email\":\"a@b.com\""))
    }

    @Test func yearBoundaries() {
        // inceptionYear has its own range now (BCE and early years are valid): see DetailsFunFactsTests.
        for key in ["unescoYear"] {
            #expect(rejects("\"\(key)\":999"), "\(key)")
            #expect(rejects("\"\(key)\":2101"), "\(key)")
            #expect(accepts("\"\(key)\":1000"), "\(key)")
            #expect(accepts("\"\(key)\":2100"), "\(key)")
        }
    }

    @Test func areaMustNotBeNegative() {
        #expect(rejects("\"areaSquareKm\":-0.5"))
        #expect(accepts("\"areaSquareKm\":0"))
    }

    @Test func annualVisitorsMustNotBeNegative() {
        #expect(rejects("\"annualVisitors\":-1"))
        #expect(accepts("\"annualVisitors\":0"))
    }

    @Test func elevationBoundaries() {
        #expect(rejects("\"elevationMeters\":-500.5"))
        #expect(rejects("\"elevationMeters\":9000.5"))
        #expect(accepts("\"elevationMeters\":-500"))
        #expect(accepts("\"elevationMeters\":9000"))
    }

    @Test func summaryRequiresSourceWithLicense() {
        let noLicense = "[{\"name\":\"Wikipedia\",\"license\":\"\",\"url\":\"https://en.wikipedia.org/wiki/X\"}]"
        #expect(rejects("\"summary\":\"Text.\"", sources: noLicense))
        #expect(rejects("\"summary\":\"Text.\"", sources: "[]"))
        #expect(accepts("\"summary\":\"Text.\""))
    }

    @Test func recordWithoutSummaryDoesNotNeedLicensedSource() {
        let noLicense = "[{\"name\":\"Someone\",\"license\":\"\",\"url\":\"https://example.org\"}]"
        #expect(accepts("\"inceptionYear\":1900", sources: noLicense))
        #expect(accepts("\"inceptionYear\":1900", sources: "[]"))
    }

    @Test func entirelyEmptyRecordThrows() {
        #expect(rejects("", sources: "[]"))
    }

    @Test func recordWithOnlySourcesDecodesButHasNoContent() throws {
        let d = try DetailsFixtures.record("", sources: "[\(DetailsFixtures.wikidata)]")
        #expect(d.hasContent == false)
    }

    // 2101 is the bad year: 5 became valid when early and BCE years were allowed.
    @Test func oneBadRecordFailsWholeCatalog() {
        let data = Data("""
        {"details":{"wd:Q1":{"inceptionYear":1900,"sources":[]},
        "wd:Q2":{"inceptionYear":2101,"sources":[]}}}
        """.utf8)
        #expect(throws: DetailsError.self) { _ = try DetailsCatalog.decode(from: data) }
    }
}
