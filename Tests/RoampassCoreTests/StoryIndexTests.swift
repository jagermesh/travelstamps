import Testing
import Foundation
@testable import RoampassCore

/// "Travel story" links: a travel blogger's review of a place opens in an in-app Safari sheet. Core part: the bundled `stories.json`
/// (`{"version": 1, "stories": {"wd:Q123": [{"title", "author", "url", "lang"}], ...}}`, place id -> ordered list) read into a `StoryIndex`.
///
/// Core API assumed (plain Swift, Sendable; no UI, no catalog knowledge):
///  - `struct Story: Sendable, Equatable, Identifiable`: `title: String` (trimmed, never empty), `author: String?`, `url: URL` (https only),
///    `lang: String?`, `var id: String` (the URL's absoluteString: unique within a place because duplicate URLs are dropped).
///    DECISIONS pinned here: `author` is trimmed and an empty or missing author is `nil` (never ""); `lang` is nil when missing or empty.
///  - `struct StoryIndex: Sendable, Equatable`:
///      `init(data: Data)` non-failable and lenient: malformed JSON, a missing or different `version` (only 1 is understood), or a `stories` that is not
///        an object give an EMPTY index; one malformed entry (not an object, missing / non-string title or url, ...) or a malformed place value (not an
///        array) is skipped without affecting the rest; never a crash. Unknown extra keys are ignored.
///      `static let empty: StoryIndex`.
///      `func stories(for placeID: String) -> [Story]`: ids matched EXACTLY (no case or whitespace normalisation, no alias resolution); order preserved;
///        [] when none. At most 5 per place: the first 5 entries that survive the rules, in file order.
///      `var placeCount: Int`: places with at least one kept story. `var placeIDs: [String]`: those ids, sorted ascending.
///    Rules: only https URLs are kept (scheme compared case-insensitively, a host is required; http, ftp, javascript:, file:, mailto:, data:, empty or
///    unparsable are dropped; surrounding whitespace is trimmed first); title non-empty after trimming; duplicate URLs (exact absoluteString) for the
///    same place keep the first only; very long titles are kept as is.
///  - Alias resolution is NOT done by the index: the UI passes the canonical id. The Core already has that helper: `Catalog.canonicalID(_:)`
///    (also used by VisitResolver and Awards); the index must not call it.
struct StoryIndexTests {
    private static func index(_ json: String) -> StoryIndex { StoryIndex(data: Data(json.utf8)) }

    private static func file(_ stories: String, version: String = "1") -> String { "{\"version\":\(version),\"stories\":{\(stories)}}" }

    private static func entry(_ title: String = "T", url: String = "https://example.com/a", author: String? = "A", lang: String? = nil, extra: String = "") -> String {
        var parts = ["\"title\":\(quoted(title))", "\"url\":\(quoted(url))"]
        if let author { parts.append("\"author\":\(quoted(author))") }
        if let lang { parts.append("\"lang\":\(quoted(lang))") }
        if !extra.isEmpty { parts.append(extra) }
        return "{" + parts.joined(separator: ",") + "}"
    }

    private static func quoted(_ s: String) -> String {
        let data = (try? JSONSerialization.data(withJSONObject: [s])) ?? Data("[\"\"]".utf8)
        let text = String(decoding: data, as: UTF8.self)
        return String(text.dropFirst().dropLast())
    }

    private static func place(_ id: String, _ entries: [String]) -> String { "\(quoted(id)):[\(entries.joined(separator: ","))]" }

    // MARK: Reading

    @Test func aValidFileGivesOrderedStoriesPerPlace() throws {
        let i = Self.index(Self.file(
            Self.place("wd:Q1", [Self.entry("First", url: "https://a.example/1", author: "Ann", lang: "en"), Self.entry("Second", url: "https://a.example/2", author: "Bob")]) + ","
            + Self.place("wd:Q2", [Self.entry("Other", url: "https://b.example/x", author: "Cy", lang: "de")])))
        #expect(i.placeCount == 2 && i.placeIDs == ["wd:Q1", "wd:Q2"])
        let s = i.stories(for: "wd:Q1")
        #expect(s.map(\.title) == ["First", "Second"], "order preserved")
        #expect(s[0] == Story(title: "First", author: "Ann", url: URL(string: "https://a.example/1")!, lang: "en"))
        #expect(s[1].author == "Bob" && s[1].lang == nil)
        #expect(s.map(\.id) == ["https://a.example/1", "https://a.example/2"], "ids are unique within a place")
        #expect(i.stories(for: "wd:Q2").first?.lang == "de")
    }

    @Test func unknownPlacesGiveNothing() {
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry()])))
        #expect(i.stories(for: "wd:Q999").isEmpty && i.stories(for: "").isEmpty)
        #expect(StoryIndex.empty.stories(for: "wd:Q1").isEmpty && StoryIndex.empty.placeCount == 0 && StoryIndex.empty.placeIDs.isEmpty)
    }

    @Test func idsAreMatchedExactly() {
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry()])))
        #expect(i.stories(for: "wd:Q1").count == 1)
        for other in ["wd:q1", "WD:Q1", " wd:Q1", "wd:Q1 ", "Q1", "wd:Q10", "wd:Q"] { #expect(i.stories(for: other).isEmpty, "'\(other)'") }
    }

    @Test func placeIdsAreSortedAscendingWhateverTheFileOrder() {
        let i = Self.index(Self.file([Self.place("wd:Q9", [Self.entry(url: "https://x.example/9")]), Self.place("wd:Q2", [Self.entry(url: "https://x.example/2")]),
                                      Self.place("wd:Q10", [Self.entry(url: "https://x.example/10")]), Self.place("wd:Q1", [Self.entry(url: "https://x.example/1")])].joined(separator: ",")))
        #expect(i.placeIDs == ["wd:Q1", "wd:Q10", "wd:Q2", "wd:Q9"], "plain string order, not numeric")
    }

    @Test func unknownExtraKeysAreIgnored() {
        let json = "{\"version\":1,\"generated\":\"2026-12-16\",\"note\":{\"x\":1},\"stories\":{\"wd:Q1\":[\(Self.entry(extra: "\"rating\":5,\"tags\":[\"a\"]"))]}}"
        let i = Self.index(json)
        #expect(i.stories(for: "wd:Q1").count == 1 && i.placeCount == 1)
    }

    // MARK: Malformed input never crashes

    @Test(arguments: ["", "   ", "not json", "{", "[]", "null", "{}", "{\"version\":1}", "{\"stories\":{}}",
                      "{\"version\":1,\"stories\":[]}", "{\"version\":1,\"stories\":\"x\"}", "{\"version\":1,\"stories\":null}", "{\"version\":1,\"stories\":{\"wd:Q1\":[]}}"])
    func malformedOrForeignFilesGiveAnEmptyIndex(_ json: String) {
        let i = Self.index(json)
        #expect(i.placeCount == 0 && i.stories(for: "wd:Q1").isEmpty, "'\(json)'")
        #expect(i == StoryIndex.empty)
    }

    /// The stories are valid and non-empty in every case, so only the version check can make the index empty. Only the number 1 is a version:
    /// a string, null, a missing key, a boolean (`true` is bridged to a number in Foundation, the implementation rejects it), a fraction, an array,
    /// 2 and 0 are all foreign.
    @Test(arguments: ["\"1\"", "null", "true", "false", "1.5", "[1]", "2", "0", "-1", "{\"v\":1}", "\"\"", "10"])
    func aWrongVersionWithValidStoriesGivesAnEmptyIndex(_ version: String) {
        let stories = Self.place("wd:Q1", [Self.entry()])
        let i = Self.index("{\"version\":\(version),\"stories\":{\(stories)}}")
        #expect(i == StoryIndex.empty && i.placeCount == 0, "version \(version)")
    }

    @Test func aMissingVersionWithValidStoriesGivesAnEmptyIndex() {
        #expect(Self.index("{\"stories\":{\(Self.place("wd:Q1", [Self.entry()]))}}") == StoryIndex.empty)
    }

    @Test func versionOneWithTheSameStoriesIsKept() {
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry()])))
        #expect(i.placeCount == 1 && i.stories(for: "wd:Q1").count == 1, "the control: the same file with version 1")
    }

    @Test func aByteOrderMarkInFrontOfAValidFileIsSkipped() {
        let json = "\u{FEFF}" + Self.file(Self.place("wd:Q1", [Self.entry()]))
        let i = Self.index(json)
        // Foundation's JSON reader skips a UTF-8 BOM (measured), so the file is read exactly like the one without it.
        #expect(i == Self.index(Self.file(Self.place("wd:Q1", [Self.entry()]))) && i.placeCount == 1)
    }

    @Test func emptyData() {
        #expect(StoryIndex(data: Data()) == StoryIndex.empty)
    }

    @Test func oneMalformedEntryOrPlaceDoesNotSpoilTheRest() {
        let json = "{\"version\":1,\"stories\":{"
            + "\"wd:Q1\":[\(Self.entry("Good", url: "https://a.example/1")),42,\"text\",null,[1],{},{\"title\":\"No url\"},{\"url\":\"https://a.example/no-title\"},"
            + "{\"title\":5,\"url\":\"https://a.example/t\"},{\"title\":\"U\",\"url\":7},\(Self.entry("Also good", url: "https://a.example/2"))],"
            + "\"wd:Q2\":\"not an array\",\"wd:Q3\":{\"title\":\"x\"},\"wd:Q4\":null,"
            + "\"wd:Q5\":[\(Self.entry("Kept", url: "https://c.example/"))]}}"
        let i = Self.index(json)
        #expect(i.stories(for: "wd:Q1").map(\.title) == ["Good", "Also good"])
        #expect(i.placeIDs == ["wd:Q1", "wd:Q5"] && i.placeCount == 2)
    }

    @Test func nonStringAuthorAndLangAreTreatedAsMissing() {
        let json = "{\"version\":1,\"stories\":{\"wd:Q1\":[{\"title\":\"T\",\"url\":\"https://a.example/\",\"author\":7,\"lang\":[1]}]}}"
        let s = Self.index(json).stories(for: "wd:Q1")
        #expect(s.count == 1 && s[0].author == nil && s[0].lang == nil)
    }

    // MARK: URLs

    @Test func onlyHTTPSURLsAreKept() {
        let bad = ["http://example.com/a", "ftp://example.com/a", "javascript:alert(1)", "file:///etc/passwd", "mailto:a@b.example", "data:text/html,hi",
                   "", "   ", "not a url", "example.com/a", "//example.com/a", "https://", "https:///path", "tel:123", "https:example.com", "x-apple.shortcuts://run", "https://@", "https:// /x", "https://:443/", "https://\t/"]
        for u in bad {
            let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry(url: u)])))
            #expect(i.stories(for: "wd:Q1").isEmpty && i.placeCount == 0, "'\(u)' must be dropped")
        }
        let good = Self.index(Self.file(Self.place("wd:Q1", [Self.entry(url: "https://everymilestory.com/trips/schwyz-a-quiet-town-at-the-heart-of-switzerland/")])))
        #expect(good.stories(for: "wd:Q1").first?.url.scheme == "https")
    }

    /// A host that is only an escaped space is not a host: such a link cannot open (the story index must drop it).
    @Test func aWhitespaceOnlyHostIsDropped() {
        for u in ["https://%20/", "https://%20%20/x", "https://%09/"] {
            let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry(url: u)])))
            #expect(i.stories(for: "wd:Q1").isEmpty, "'\(u)' has no real host")
        }
    }

    @Test func theSchemeIsCaseInsensitiveAndSurroundingWhitespaceIsTrimmed() {
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry("A", url: "HTTPS://Example.com/Path"), Self.entry("B", url: "  https://example.com/b \n")])))
        let s = i.stories(for: "wd:Q1")
        #expect(s.count == 2 && s.allSatisfy { $0.url.scheme?.lowercased() == "https" })
        #expect(s[1].url.absoluteString == "https://example.com/b")
    }

    @Test func aMixOfGoodAndBadURLsKeepsTheGoodOnesInOrder() {
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry("1", url: "http://x.example/"), Self.entry("2", url: "https://x.example/2"),
                                                          Self.entry("3", url: "javascript:void(0)"), Self.entry("4", url: "https://x.example/4")])))
        #expect(i.stories(for: "wd:Q1").map(\.title) == ["2", "4"])
    }

    @Test func duplicateURLsForAPlaceKeepTheFirstOnly() {
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry("First", url: "https://x.example/a", author: "One"), Self.entry("Second", url: "https://x.example/a", author: "Two"),
                                                          Self.entry("Third", url: "https://x.example/b")])))
        let s = i.stories(for: "wd:Q1")
        #expect(s.map(\.title) == ["First", "Third"] && s[0].author == "One", "first wins")
        // The same URL under two different places is fine: places are independent.
        let two = Self.index(Self.file(Self.place("wd:Q1", [Self.entry(url: "https://x.example/a")]) + "," + Self.place("wd:Q2", [Self.entry(url: "https://x.example/a")])))
        #expect(two.placeCount == 2 && two.stories(for: "wd:Q2").count == 1)
    }

    @Test func duplicateURLsAreComparedAfterTrimming() {
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry("A", url: " https://x.example/a"), Self.entry("B", url: "https://x.example/a"), Self.entry("C", url: "https://x.example/a\n"),
                                                          Self.entry("D", url: "https://x.example/b")])))
        #expect(i.stories(for: "wd:Q1").map(\.title) == ["A", "D"], "the trimmed URL is the identity")
    }

    @Test func urlsAreNotNormalisedWhenComparingDuplicates() {
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry("A", url: "https://x.example/a"), Self.entry("B", url: "https://x.example/a/"), Self.entry("C", url: "https://X.example/a")])))
        #expect(i.stories(for: "wd:Q1").count == 3, "different strings are different URLs")
    }

    // MARK: Titles and authors

    @Test func theTitleIsTrimmedAndMustNotBeEmpty() {
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry("  Schwyz, a quiet town \n", url: "https://x.example/1"), Self.entry("", url: "https://x.example/2"),
                                                          Self.entry("   ", url: "https://x.example/3"), Self.entry("\n\t", url: "https://x.example/4")])))
        #expect(i.stories(for: "wd:Q1").map(\.title) == ["Schwyz, a quiet town"])
    }

    @Test func aMissingOrEmptyAuthorIsNilAndAnAuthorIsTrimmed() {
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry("A", url: "https://x.example/1", author: nil), Self.entry("B", url: "https://x.example/2", author: ""),
                                                          Self.entry("C", url: "https://x.example/3", author: "  "), Self.entry("D", url: "https://x.example/4", author: "  Jane Doe ")])))
        #expect(i.stories(for: "wd:Q1").map(\.author) == [nil, nil, nil, "Jane Doe"])
    }

    @Test func aMissingOrEmptyLangIsNil() {
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry("A", url: "https://x.example/1", lang: nil), Self.entry("B", url: "https://x.example/2", lang: ""),
                                                          Self.entry("C", url: "https://x.example/3", lang: "de")])))
        #expect(i.stories(for: "wd:Q1").map(\.lang) == [nil, nil, "de"])
        let padded = Self.index(Self.file(Self.place("wd:Q1", [Self.entry("D", url: "https://x.example/4", lang: " de\n"), Self.entry("E", url: "https://x.example/5", lang: "  ")])))
        #expect(padded.stories(for: "wd:Q1").map(\.lang) == ["de", nil], "lang is trimmed like the author")
    }

    @Test func veryLongAndUnicodeTitlesAreKeptAsIs() {
        let long = String(repeating: "Schwyz ", count: 400).trimmingCharacters(in: .whitespaces)
        let unicode = "Café Zürich — ひらがな 🏔️"
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry(long, url: "https://x.example/1"), Self.entry(unicode, url: "https://x.example/2")])))
        let s = i.stories(for: "wd:Q1")
        #expect(s.count == 2 && s[0].title == long && s[0].title.count > 2_000 && s[1].title == unicode)
    }

    // MARK: Counts and limits

    @Test func aPlaceWhoseEveryStoryIsDroppedDoesNotCount() {
        let i = Self.index(Self.file(Self.place("wd:Q1", [Self.entry(url: "http://x.example/")]) + "," + Self.place("wd:Q2", [Self.entry(" ")]) + ","
                                     + Self.place("wd:Q3", []) + "," + Self.place("wd:Q4", [Self.entry()])))
        #expect(i.placeCount == 1 && i.placeIDs == ["wd:Q4"])
        #expect(i.stories(for: "wd:Q1").isEmpty && i.stories(for: "wd:Q3").isEmpty)
    }

    @Test func atMostFiveStoriesPerPlaceKeepTheFirstFiveInOrder() {
        let entries = (1...8).map { Self.entry("Story \($0)", url: "https://x.example/\($0)") }
        let i = Self.index(Self.file(Self.place("wd:Q1", entries)))
        #expect(i.stories(for: "wd:Q1").map(\.title) == (1...5).map { "Story \($0)" })
        // Dropped entries do not use up the five slots: the cap applies to what survives.
        let mixed = [Self.entry("bad1", url: "http://x.example/"), Self.entry("1", url: "https://x.example/1"), Self.entry("dup", url: "https://x.example/1"),
                     Self.entry("2", url: "https://x.example/2"), Self.entry(" ", url: "https://x.example/3"), Self.entry("3", url: "https://x.example/4"),
                     Self.entry("4", url: "https://x.example/5"), Self.entry("5", url: "https://x.example/6"), Self.entry("6", url: "https://x.example/7")]
        #expect(Self.index(Self.file(Self.place("wd:Q1", mixed))).stories(for: "wd:Q1").map(\.title) == ["1", "2", "3", "4", "5"])
        let exactly = (1...5).map { Self.entry("S\($0)", url: "https://x.example/\($0)") }
        #expect(Self.index(Self.file(Self.place("wd:Q1", exactly))).stories(for: "wd:Q1").count == 5)
    }

    @Test func theIndexIsAPureValueBuiltOnlyFromTheData() {
        let json = Self.file(Self.place("wd:Q1", [Self.entry()]))
        #expect(Self.index(json) == Self.index(json))
        #expect(Self.index(json) != StoryIndex.empty)
    }

    // MARK: The bundled file

    private static let storiesURL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Roampass/Resources/stories.json")

    /// The blog stories of the travel blog, attached to catalog places (Scripts/blog/attach_stories.py): 73 stories on 72 places, Baar with two.
    /// Exact pins: they move only when stories are added to the file on purpose.
    @Test func theBundledStoriesCountsAreTheExpectedOnes() throws {
        let data = try Data(contentsOf: Self.storiesURL)
        let index = StoryIndex(data: data)
        #expect(index.placeCount == 72, "places with stories: \(index.placeCount)")
        #expect(index.placeIDs.reduce(0) { $0 + index.stories(for: $1).count } == 73, "stories in all")
        #expect(index.stories(for: "wd:Q64087").count == 2, "Baar has two stories")
        #expect(index.placeIDs.filter { index.stories(for: $0).count > 1 } == ["wd:Q64087"], "Baar is the only place with more than one story")
        let catalog = try CatalogDataTests.load()
        #expect(catalog.place(id: "wd:Q64087")?.name == "Baar")
        #expect(index.placeIDs.allSatisfy { catalog.place(id: $0) != nil }, "every story place is in the catalog")
    }

    /// Must pass on the empty file `{"version":1,"stories":{}}` and on a filled one: it parses to a valid index (the version is 1), nothing in it is
    /// silently dropped by the rules above, every place exists in the catalog and is not retired, and every URL is https with no duplicates.
    @Test func theBundledStoriesFileIsValid() throws {
        let data = try Data(contentsOf: Self.storiesURL)
        let root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any], "stories.json is a JSON object")
        #expect(root["version"] as? Int == 1, "version 1")
        let raw = try #require(root["stories"] as? [String: Any], "stories is an object")
        let index = StoryIndex(data: data)
        let catalog = try CatalogDataTests.load()
        #expect(index.placeCount == raw.count, "no place of the file is dropped by the rules: \(raw.count) in the file, \(index.placeCount) kept")
        var rawTotal = 0, keptTotal = 0
        for (id, value) in raw {
            let list = try #require(value as? [[String: Any]], "\(id): an array of objects")
            rawTotal += list.count
            keptTotal += index.stories(for: id).count
            #expect(!list.isEmpty && list.count <= 5, "\(id): 1...5 stories, found \(list.count)")
            let place = catalog.places.first { $0.id == id }
            #expect(place != nil, "\(id) is not a catalog place (stories use the canonical id)")
            #expect(place?.retired == false, "\(id) is retired")
            #expect(catalog.canonicalID(id) == id, "\(id) is an alias: use its canonical id")
            let urls = list.compactMap { $0["url"] as? String }
            #expect(urls.count == list.count && urls.allSatisfy { URL(string: $0)?.scheme == "https" && URL(string: $0)?.host?.isEmpty == false }, "\(id): every url is a valid https URL")
            #expect(Set(urls).count == urls.count, "\(id): duplicate urls")
            #expect(list.allSatisfy { !(($0["title"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }, "\(id): every title is non-empty")
        }
        #expect(keptTotal == rawTotal, "nothing silently dropped: \(rawTotal) in the file, \(keptTotal) kept")
        #expect(index.placeIDs == raw.keys.sorted())
    }
}
