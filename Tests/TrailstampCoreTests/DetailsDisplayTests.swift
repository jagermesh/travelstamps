import Foundation
import Testing
@testable import TrailstampCore

@Suite struct DetailsDisplayTests {
    private func details(_ fields: String, sources: String? = nil) throws -> PlaceDetails {
        try DetailsFixtures.record(fields, sources: sources)
    }

    // MARK: requiredAttributions

    @Test func duplicateAttributionsAreCollapsedKeepingOrder() throws {
        let a = "{\"name\":\"Wikipedia\",\"license\":\"CC BY-SA 4.0\",\"url\":\"https://en.wikipedia.org/wiki/X\"}"
        let b = "{\"name\":\"Wikidata\",\"license\":\"CC0\",\"url\":\"https://www.wikidata.org/wiki/Q1\"}"
        let c = "{\"name\":\"Wikipedia\",\"license\":\"CC BY-SA 4.0\",\"url\":\"https://en.wikipedia.org/wiki/Y\"}"
        let d = try details("\"summary\":\"Text.\"", sources: "[\(a),\(b),\(a),\(c),\(b)]")
        let names = d.requiredAttributions().map { "\($0.name)|\($0.url)" }
        #expect(names == ["Wikipedia|https://en.wikipedia.org/wiki/X",
                          "Wikidata|https://www.wikidata.org/wiki/Q1",
                          "Wikipedia|https://en.wikipedia.org/wiki/Y"])
    }

    @Test func sameNameDifferentLicenseIsNotDuplicate() throws {
        let a = "{\"name\":\"S\",\"license\":\"CC0\",\"url\":\"https://e.org\"}"
        let b = "{\"name\":\"S\",\"license\":\"CC BY 4.0\",\"url\":\"https://e.org\"}"
        let d = try details("\"inceptionYear\":1900", sources: "[\(a),\(b)]")
        #expect(d.requiredAttributions().count == 2)
    }

    @Test func noSourcesGivesNoAttributions() throws {
        let d = try details("\"inceptionYear\":1900", sources: "[]")
        #expect(d.requiredAttributions().isEmpty)
    }

    // MARK: hasContent

    @Test func hasContentIsTrueForAnyDisplayableField() throws {
        for fields in ["\"summary\":\"Text.\"", "\"shortDescription\":\"park\"", "\"inceptionYear\":1900",
                       "\"website\":\"https://e.org\"", "\"wikipediaURL\":\"https://en.wikipedia.org/wiki/X\"",
                       "\"areaSquareKm\":3", "\"elevationMeters\":10", "\"managedBy\":\"NPS\"",
                       "\"annualVisitors\":5", "\"unescoYear\":1984", "\"phone\":\"555\"",
                       "\"email\":\"a@b.com\"", "\"address\":\"1 Rd\"",
                       "\"hours\":[{\"title\":\"Open\",\"text\":\"9-5\"}]",
                       "\"fees\":[{\"title\":\"Car\",\"cost\":\"$5\",\"text\":\"\"}]"] {
            #expect(try details(fields).hasContent, "\(fields)")
        }
    }

    @Test func sourcesAloneAreNotContent() throws {
        #expect(try details("", sources: "[\(DetailsFixtures.wikidata)]").hasContent == false)
    }

    @Test func whitespaceOnlySummaryIsTreatedAsAbsent() throws {
        // Decoding keeps the raw value, display logic ignores it.
        let d = try details("\"summary\":\"  \\n \"")
        #expect(d.hasContent == false)
        #expect(d.summaryForDisplay(maxCharacters: 100) == nil)
    }

    @Test func whitespaceSummaryDoesNotHideOtherContent() throws {
        let d = try details("\"summary\":\"   \",\"inceptionYear\":1900")
        #expect(d.hasContent)
        #expect(d.summaryForDisplay(maxCharacters: 100) == nil)
    }

    // MARK: summaryForDisplay

    @Test func noSummaryReturnsNil() throws {
        #expect(try details("\"inceptionYear\":1900").summaryForDisplay(maxCharacters: 100) == nil)
    }

    @Test func shortSummaryIsReturnedUnchanged() throws {
        let d = try details("\"summary\":\"One. Two.\"")
        #expect(d.summaryForDisplay(maxCharacters: 100) == "One. Two.")
    }

    @Test func summaryExactlyAtLimitIsKept() throws {
        let d = try details("\"summary\":\"First. Second.\"")
        #expect(d.summaryForDisplay(maxCharacters: 14) == "First. Second.")
    }

    @Test func truncatesAtLastSentenceThatFits() throws {
        let d = try details("\"summary\":\"First. Second. Third sentence here.\"")
        #expect(d.summaryForDisplay(maxCharacters: 20) == "First. Second.")
        #expect(d.summaryForDisplay(maxCharacters: 14) == "First. Second.")
        #expect(d.summaryForDisplay(maxCharacters: 13) == "First.")
    }

    @Test func questionAndExclamationEndSentences() throws {
        let d = try details("\"summary\":\"Wow! Really? Yes it is so.\"")
        #expect(d.summaryForDisplay(maxCharacters: 14) == "Wow! Really?")
        #expect(d.summaryForDisplay(maxCharacters: 5) == "Wow!")
    }

    @Test func neverCutsMidSentenceWhenAFullSentenceFits() throws {
        let d = try details("\"summary\":\"Short one. A much longer second sentence follows here.\"")
        let out = try #require(d.summaryForDisplay(maxCharacters: 30))
        #expect(out == "Short one.")
        #expect(!out.hasSuffix("…"))
    }

    @Test func firstSentenceTooLongCutsAtWordBoundaryWithEllipsis() throws {
        let d = try details("\"summary\":\"Alpha beta gamma delta epsilon. Next one.\"")
        let out = try #require(d.summaryForDisplay(maxCharacters: 14))
        #expect(out == "Alpha beta…")
    }

    @Test func truncatedResultFitsLimit() throws {
        let d = try details("\"summary\":\"One two three four five six seven eight nine ten. Other.\"")
        for limit in [10, 15, 25, 40] {
            let out = try #require(d.summaryForDisplay(maxCharacters: limit))
            #expect(out.count <= limit + 1, "limit \(limit): \(out)") // ellipsis may add one character
            #expect(!out.isEmpty)
        }
    }

    @Test func summaryWithoutSentenceEndFitsWhole() throws {
        let d = try details("\"summary\":\"No final punctuation\"")
        #expect(d.summaryForDisplay(maxCharacters: 100) == "No final punctuation")
    }
}
