import Testing
import Foundation
@testable import RoampassCore

/// Sharing one visited place: the caption, the short summary under the picture and the credit that must travel with that text.
///
/// Core API assumed (plain Swift, `enum PlaceShareText` in Roampass/Core/ShareCards.swift; `Attribution` is the existing details type
/// `Attribution(name:license:url:)`, the real shape of `PlaceDetails.sources`):
///   /// "I visited <name>. Roampass: Travel Passport", plus "\n" and the URL (its own line) when `appStoreURL` is non-nil.
///   /// The name is trimmed and its whitespace and newlines are collapsed to single spaces; it is the only variable text. A very long
///   /// name is cut at a word boundary and ends with "…" (a single word longer than the room is cut hard) so that the whole caption
///   /// stays under 200 characters even with a 100-character URL. A blank name reads "I visited a place."
///   static func caption(placeName: String, appStoreURL: URL?) -> String
///   /// The summary cut at a sentence end at or below `limit` characters (never mid-sentence, text otherwise untouched). A sentence ends
///   /// at . ! or ? (optionally followed by closing quotes or brackets) before whitespace or the end, except after a known abbreviation
///   /// (St, Mt, Ft, Dr, Mr, Mrs, Ms, Jr, Sr, vs, Co, Inc, Ltd, ...), an initial or dotted acronym (J., U.S., D.C.) and "No." before a
///   /// digit. Text already within `limit` is returned whole (trimmed). When the first sentence alone is longer than `limit` the text is
///   /// cut at the last word boundary and "…" is added; the result, ellipsis included, is at most `limit` characters. nil, empty or
///   /// whitespace-only text, or a `limit` below 1, gives nil.
///   static func summary(from: String?, limit: Int = 220) -> String?
///   /// Wikipedia ("Wikipedia", any case) -> "Text from Wikipedia, CC BY-SA 4.0"; otherwise National Park Service -> "National Park
///   /// Service"; Wikidata and the geoshape source and anything else -> nil. With both present the Wikipedia credit wins: the
///   /// summary text always comes from Wikipedia, the NPS source is only the geodata.
///   static func credit(forSources: [Attribution]) -> String?
///   /// The summary (as above) and its credit; nil when there is no summary or no recognised credit. Text is never shown without it.
///   static func summaryWithCredit(summary: String?, sources: [Attribution], limit: Int = 220) -> (summary: String, credit: String)?
struct PlaceShareTests {
    typealias T = PlaceShareText

    private static let store = URL(string: "https://apps.apple.com/app/id1234567890")!
    private static let tail = ". Roampass: Travel Passport"

    // MARK: Caption

    @Test func theCaptionNamesThePlaceAndTheApp() {
        #expect(T.caption(placeName: "Yosemite National Park", appStoreURL: nil) == "I visited Yosemite National Park. Roampass: Travel Passport")
    }

    @Test func theURLGoesOnItsOwnLine() {
        let c = T.caption(placeName: "Zion", appStoreURL: Self.store)
        #expect(c == "I visited Zion. Roampass: Travel Passport\nhttps://apps.apple.com/app/id1234567890")
        #expect(c.split(separator: "\n").count == 2 && c.split(separator: "\n").last.map(String.init) == Self.store.absoluteString)
    }

    @Test(arguments: ["Zürich", "東京タワー", "Île de la Cité", "Mount St. Helens", "O'Hare \"Field\"", "Parc national d'Ichkeul 🌿"])
    func aNameIsKeptWholeAndUnchanged(_ name: String) {
        #expect(T.caption(placeName: name, appStoreURL: nil) == "I visited \(name)\(Self.tail)")
    }

    @Test func theNameIsTrimmedAndItsWhitespaceCollapsed() {
        #expect(T.caption(placeName: "  Big   Sur \n Coast\t ", appStoreURL: nil) == "I visited Big Sur Coast\(Self.tail)")
        let c = T.caption(placeName: "Line one\nLine two", appStoreURL: Self.store)
        #expect(c.split(separator: "\n", omittingEmptySubsequences: false).count == 2, "a newline in the name must not add a line")
    }

    @Test(arguments: ["", "   ", "\n\t"])
    func aBlankNameReadsAsAPlace(_ name: String) {
        #expect(T.caption(placeName: name, appStoreURL: nil) == "I visited a place\(Self.tail)")
    }

    @Test func aCaptionHasNoDateCoordinatesOrUserData() {
        let c = T.caption(placeName: "Acadia National Park", appStoreURL: Self.store)
        let rest = c.replacingOccurrences(of: "Acadia National Park", with: "").replacingOccurrences(of: Self.store.absoluteString, with: "")
        #expect(rest == "I visited \(Self.tail)\n", "only the fixed words surround the name and the URL: \(rest)")
    }

    private static let url100 = URL(string: "https://apps.apple.com/us/app/" + String(repeating: "a", count: 70))!

    @Test func aLongNameIsCutAtAWordBoundaryWithAnEllipsisAndTheCaptionStaysUnder200() {
        #expect(Self.url100.absoluteString.count == 100)
        let name = Array(repeating: "Extraordinarily", count: 30).joined(separator: " ")
        let c = T.caption(placeName: name, appStoreURL: Self.url100)
        #expect(c.count < 200, "\(c.count) characters")
        #expect(c.hasPrefix("I visited ") && c.hasSuffix("\n" + Self.url100.absoluteString))
        let first = String(c.split(separator: "\n")[0])
        #expect(first.hasSuffix("…\(Self.tail)"), "the sentence form is kept: \(first)")
        let shown = String(first.dropFirst("I visited ".count).dropLast("…\(Self.tail)".count))
        #expect(!shown.isEmpty && name.hasPrefix(shown) && name[name.index(name.startIndex, offsetBy: shown.count)] == " ", "cut at a word boundary: '\(shown)'")
        #expect(!shown.hasSuffix(" "))
    }

    @Test func aSingleVeryLongWordIsCutHard() {
        let name = String(repeating: "W", count: 300)
        for url in [nil, Self.url100] as [URL?] {
            let c = T.caption(placeName: name, appStoreURL: url)
            #expect(c.count < 200 && c.contains("…\(Self.tail)"), "\(c.count)")
        }
    }

    @Test func aMidLengthNameIsNeverCutWhenItFits() {
        let name = String(repeating: "x", count: 40)
        #expect(T.caption(placeName: name, appStoreURL: Self.url100) == "I visited \(name)\(Self.tail)\n\(Self.url100.absoluteString)")
    }

    @Test func truncationNeverSplitsACharacterCluster() {
        let name = String(repeating: "👨‍👩‍👧‍👦", count: 80)
        let c = T.caption(placeName: name, appStoreURL: Self.url100)
        #expect(c.count < 200)
        let first = String(c.split(separator: "\n")[0])
        let shown = first.dropFirst("I visited ".count).dropLast("…\(Self.tail)".count)
        #expect(shown.allSatisfy { $0 == "👨‍👩‍👧‍👦" }, "only whole family emoji remain")
    }

    // MARK: Summary: whole, nil and the limit

    @Test(arguments: [nil, "", "   ", "\n\t "] as [String?])
    func noTextGivesNoSummary(_ raw: String?) { #expect(T.summary(from: raw) == nil) }

    @Test func aLimitBelowOneGivesNoSummary() {
        #expect(T.summary(from: "A park.", limit: 0) == nil && T.summary(from: "A park.", limit: -5) == nil)
    }

    @Test func aShortTextIsReturnedWholeAndTrimmedWithoutOtherChanges() {
        #expect(T.summary(from: "  A small park.  ") == "A small park.")
        #expect(T.summary(from: "No full stop here") == "No full stop here", "a text within the limit is never edited, even without a final stop")
        #expect(T.summary(from: "Two  spaces\nand a newline.") == "Two  spaces\nand a newline.", "inner whitespace is untouched")
    }

    @Test func aTextOfExactlyTheLimitIsKeptWhole() {
        let text = String(repeating: "a", count: 219) + "."
        #expect(T.summary(from: text, limit: 220) == text)
        #expect(T.summary(from: text + "b", limit: 220) != text + "b")
    }

    // MARK: Summary: sentence boundaries

    private static let s1 = "Bryce Valley is a high plateau in Utah, known for its pale hoodoos and its dark night sky."
    private static let s2 = "The valley was settled in the 1870s by a small group of farming families and later became a park."
    private static let s3 = "Today it receives more than two million visitors a year, most of them between May and September, when the roads are open."

    @Test func theCutIsTheLastSentenceEndThatFits() {
        let text = "\(Self.s1) \(Self.s2) \(Self.s3)"
        #expect(Self.s1.count + 1 + Self.s2.count <= 220 && text.count > 220)
        #expect(T.summary(from: text) == "\(Self.s1) \(Self.s2)")
        #expect(T.summary(from: text, limit: Self.s1.count) == Self.s1, "a sentence ending exactly at the limit fits")
        #expect(T.summary(from: text, limit: Self.s1.count + 1) == Self.s1)
        #expect(T.summary(from: text, limit: Self.s1.count + 1 + Self.s2.count - 1) == Self.s1, "one character short of the second sentence")
    }

    @Test func questionAndExclamationMarksEndSentences() {
        let text = "Is this the oldest lighthouse on the coast? Yes! It has stood since 1792 and still guides ships through the narrow strait."
        #expect(T.summary(from: text, limit: 60) == "Is this the oldest lighthouse on the coast? Yes!")
    }

    @Test func aClosingQuoteOrBracketStaysWithItsSentence() {
        let text = "Locals call it \"the big rock.\" It rises 300 metres above the plain and can be seen from far away on a clear day."
        #expect(T.summary(from: text, limit: 60) == "Locals call it \"the big rock.\"")
        #expect(T.summary(from: "The tower (built in 1889.) is tall. And it is old and famous and visited by many people each year.", limit: 40) == "The tower (built in 1889.) is tall.")
    }

    @Test func aStopInsideANumberOrAWordIsNotAnEnd() {
        let text = "The lake covers 3.5 square kilometres and lies at www.example.org near the border of two provinces and is very deep indeed. It is cold."
        #expect(T.summary(from: text, limit: 130) == "The lake covers 3.5 square kilometres and lies at www.example.org near the border of two provinces and is very deep indeed.")
    }

    // MARK: Summary: abbreviations

    @Test(arguments: [
        ("Mount St. Helens is an active volcano in Washington state, in the Cascade Range. It last erupted in 2008 and is closely monitored by scientists today.",
         "Mount St. Helens is an active volcano in Washington state, in the Cascade Range."),
        ("The park lies on the shore of the St. Lawrence River in Quebec and extends far to the east, covering islands. It was opened in 2011 and is managed by the region.",
         "The park lies on the shore of the St. Lawrence River in Quebec and extends far to the east, covering islands."),
        ("It is a U.S. national monument on the coast of California, run by the National Park Service. It marks the landing of an expedition in 1542 and draws many visitors.",
         "It is a U.S. national monument on the coast of California, run by the National Park Service."),
        ("The house of Dr. Martin stands at the end of the road in Washington, D.C. today. A garden and a small museum surround it on every side of the property.",
         "The house of Dr. Martin stands at the end of the road in Washington, D.C. today."),
        ("The museum is housed at No. 8 Tacuba Street in the historic centre of the city, near the cathedral. It holds a large collection of art.",
         "The museum is housed at No. 8 Tacuba Street in the historic centre of the city, near the cathedral."),
        ("Designed by J. R. Smith for Mr. Jones, the hall opened in 1901 and held concerts for decades. It was restored in 1999 after a long closure to the public.",
         "Designed by J. R. Smith for Mr. Jones, the hall opened in 1901 and held concerts for decades."),
    ] as [(String, String)])
    func anAbbreviationDoesNotEndASentence(_ row: (String, String)) {
        let limit = row.1.count + 10   // room for the first sentence and part of the next one
        #expect(row.0.count > limit)
        #expect(T.summary(from: row.0, limit: limit) == row.1, "limit \(limit)")
    }

    @Test func anAbbreviationBeforeTheLimitNeverLeavesACutRightAfterIt() {
        let text = "Mount St. Helens is a volcano. Its last big eruption was in 1980 and it still steams today, so that scientists watch it daily."
        // Within 14 characters the only stop is the one after "St": the first sentence does not fit, so the text is cut at a word boundary.
        let r = T.summary(from: text, limit: 14)
        #expect(r == "Mount St.…" || r == "Mount St…" || r == "Mount…", "never a sentence cut at 'St.': \(String(describing: r))")
        #expect((r ?? "").count <= 14 && (r ?? "").hasSuffix("…"))
    }

    // MARK: Summary: a first sentence longer than the limit

    @Test func aLongFirstSentenceIsCutAtAWordBoundaryWithAnEllipsis() {
        let text = String(repeating: "alpha beta gamma ", count: 30) + "end."
        let r = T.summary(from: text, limit: 100)
        #expect(r != nil && r!.count <= 100 && r!.hasSuffix("…"))
        let body = String(r!.dropLast())
        #expect(text.hasPrefix(body) && !body.hasSuffix(" "), "a prefix of the text without a trailing space")
        let next = text[text.index(text.startIndex, offsetBy: body.count)]
        #expect(next == " ", "the next character is a space, so no word was split")
        #expect(body.hasSuffix("alpha") || body.hasSuffix("beta") || body.hasSuffix("gamma"))
    }

    @Test func aSingleHugeWordIsCutHardWithAnEllipsis() {
        let r = T.summary(from: String(repeating: "x", count: 400), limit: 50)
        #expect(r == String(repeating: "x", count: 49) + "…")
    }

    @Test func aLongFirstSentenceWithAStopOnlyAfterTheLimitIsStillCut() {
        let first = "The cathedral, begun in the twelfth century and finished only after four hundred years of work by several generations of masons and architects, stands on a hill above the old town."
        let text = first + " It is open daily."
        #expect(first.count > 150)
        let r = T.summary(from: text, limit: 120)
        #expect(r?.hasSuffix("…") == true && (r?.count ?? 999) <= 120)
        #expect(T.summary(from: text, limit: first.count) == first, "the sentence fits exactly: no ellipsis")
    }

    @Test func theResultIsNeverLongerThanTheLimit() {
        let text = "\(Self.s1) \(Self.s2) \(Self.s3)"
        for limit in [1, 2, 10, 50, 89, 90, 91, 150, 219, 220, 221, 400] {
            let r = T.summary(from: text, limit: limit)
            #expect(r != nil && r!.count <= limit, "limit \(limit): \(String(describing: r?.count))")
        }
    }

    // MARK: Summary: real data

    @Test func everyRealSummaryCutsCleanlyAt220() throws {
        let details = try DetailsCatalog(sqliteURL: DetailsDataTests.sqliteURL)
        var total = 0, ellipsis = 0
        var bad: [String] = []
        let abbreviations = [" St.", " Mt.", " Dr.", " Mr.", " Mrs.", " Jr.", " Sr.", " No.", " Ft.", " Co."]
        details.forEachRecord { id, d in
            guard let raw = d?.summary, let full = T.summary(from: raw, limit: 10_000), !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            total += 1
            guard let r = T.summary(from: raw) else { bad.append("\(id): nil"); return }
            let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if r.count > 220 { bad.append("\(id): \(r.count) characters") }
            if r.hasSuffix("…") {
                ellipsis += 1
                if !text.hasPrefix(String(r.dropLast())) { bad.append("\(id): ellipsis result is not a prefix") }
            } else {
                if !text.hasPrefix(r) { bad.append("\(id): not a prefix") }
                else if r.count < text.count {
                    let next = text[text.index(text.startIndex, offsetBy: r.count)]
                    if !next.isWhitespace { bad.append("\(id): cut mid-word") }
                    if !".!?\"')]”’".contains(r.last!) { bad.append("\(id): cut without a sentence end") }
                    if abbreviations.contains(where: { r.hasSuffix($0) }) { bad.append("\(id): cut after an abbreviation") }
                }
            }
            if full != text { bad.append("\(id): a huge limit changed the text") }
        }
        #expect(bad.isEmpty, "\(bad.count) problems, e.g. \(bad.prefix(5))")
        #expect(total > 17_000, "records with a summary: \(total)")
        // Measured with the reference rule: about 11% of the summaries have a first sentence longer than 220 characters.
        #expect(Double(ellipsis) / Double(max(total, 1)) < 0.16, "ellipsis results: \(ellipsis) of \(total)")
    }

    // MARK: Credit

    private func source(_ name: String, _ license: String = "x") -> Attribution { Attribution(name: name, license: license, url: "https://example.org") }

    @Test func aWikipediaSourceGivesTheShareAlikeCredit() {
        #expect(T.credit(forSources: [source("Wikipedia", "CC BY-SA 4.0")]) == "Text from Wikipedia, CC BY-SA 4.0")
        #expect(T.credit(forSources: [source("Wikidata", "CC0 1.0"), source("Wikipedia", "CC BY-SA 4.0")]) == "Text from Wikipedia, CC BY-SA 4.0")
        #expect(T.credit(forSources: [source("wikipedia")]) == "Text from Wikipedia, CC BY-SA 4.0", "the name is matched ignoring case")
    }

    @Test func anNPSSourceAloneGivesTheParkServiceCredit() {
        #expect(T.credit(forSources: [source("National Park Service", "US Government work, public domain")]) == "National Park Service")
    }

    @Test func withWikipediaAndNPSTheWikipediaCreditWins() {
        let both = [source("National Park Service"), source("Wikipedia", "CC BY-SA 4.0"), source("Wikidata", "CC0 1.0")]
        #expect(T.credit(forSources: both) == "Text from Wikipedia, CC BY-SA 4.0")
        #expect(T.credit(forSources: both.reversed()) == "Text from Wikipedia, CC BY-SA 4.0", "the order of the sources does not matter")
    }

    @Test func otherSourcesGiveNoCredit() {
        #expect(T.credit(forSources: []) == nil)
        #expect(T.credit(forSources: [source("Wikidata", "CC0 1.0")]) == nil)
        #expect(T.credit(forSources: [source("Wikidata geoshape (Wikimedia Commons)", "CC0 1.0")]) == nil)
        #expect(T.credit(forSources: [source("Some blog")]) == nil)
        #expect(T.credit(forSources: [source("Wikipedia Commons")]) == nil, "only the exact source names count")
    }

    // MARK: Summary with credit

    @Test func aSummaryComesWithItsCredit() {
        let text = "\(Self.s1) \(Self.s2) \(Self.s3)"
        let r = T.summaryWithCredit(summary: text, sources: [source("Wikidata"), source("Wikipedia", "CC BY-SA 4.0")])
        #expect(r?.summary == "\(Self.s1) \(Self.s2)" && r?.credit == "Text from Wikipedia, CC BY-SA 4.0")
    }

    @Test func theLimitIsPassedThrough() {
        let text = "\(Self.s1) \(Self.s2) \(Self.s3)"
        let r = T.summaryWithCredit(summary: text, sources: [source("Wikipedia")], limit: Self.s1.count)
        #expect(r?.summary == Self.s1)
    }

    @Test func noCreditMeansNoSummary() {
        #expect(T.summaryWithCredit(summary: "A park.", sources: []) == nil)
        #expect(T.summaryWithCredit(summary: "A park.", sources: [source("Wikidata", "CC0 1.0")]) == nil, "text is never shown without its attribution")
        #expect(T.summaryWithCredit(summary: "A park.", sources: [source("Some blog")]) == nil)
    }

    @Test func noSummaryMeansNothingEvenWithACredit() {
        for raw in [nil, "", "  \n"] as [String?] {
            #expect(T.summaryWithCredit(summary: raw, sources: [source("Wikipedia")]) == nil)
        }
    }

    /// Every real summary gets the Wikipedia credit on the shared image. The one exception is our own text (Massanutten): Core knows no
    /// share credit for it, so that image carries no description.
    @Test func everyRealRecordWithASummaryHasACredit() throws {
        let details = try DetailsCatalog(sqliteURL: DetailsDataTests.sqliteURL)
        var withSummary = 0
        var missing: [String] = []
        var ownText = 0
        details.forEachRecord { id, d in
            guard let d, let s = d.summary, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            withSummary += 1
            if id == DetailsDataTests.ownTextID {
                ownText += 1
                #expect(d.sources == [DetailsDataTests.ownTextSource])
                #expect(T.credit(forSources: d.sources) == nil)
                #expect(T.summaryWithCredit(summary: s, sources: d.sources) == nil)
                return
            }
            guard let r = T.summaryWithCredit(summary: s, sources: d.sources) else { missing.append(id); return }
            if r.credit != "Text from Wikipedia, CC BY-SA 4.0" { missing.append("\(id): \(r.credit)") }
        }
        #expect(missing.isEmpty, "\(missing.count) records show text without the Wikipedia credit, e.g. \(missing.prefix(5))")
        #expect(withSummary > 17_000)
        #expect(ownText == 1)
    }
}
