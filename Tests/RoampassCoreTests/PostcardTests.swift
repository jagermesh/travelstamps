import Testing
import Foundation
@testable import RoampassCore

// "Send a Postcard": the pure Core pieces. Assumed Core API (plain Swift in Roampass/Core/Postcard.swift, no SwiftUI/UIKit):
//
//   enum PostcardStyle: String, CaseIterable, Codable, Sendable { case gallery, panorama
//       static let `default`: PostcardStyle   // .gallery; raw values are exactly "gallery" and "panorama"
//       /// Safe restore of a persisted raw value (UserDefaults): "minimal" -> .gallery, "vintage" -> .panorama (old names), "gallery" /
//       /// "panorama" as themselves; nil, "passport" or any unknown string gives `.default`.
//       init(storedValue: String?) }
//   (The synthesized Codable stays strict: decoding "passport" with JSONDecoder throws; the UI restores via `init(storedValue:)`.)
//
//   enum PostcardInk: Equatable, Sendable { case cream, navy
//       /// Ink for the image area behind the text. luminance is clamped to 0...1. Below 0.45 -> cream, above 0.55 -> navy.
//       /// Inside the band 0.45...0.55 (inclusive) the previous ink is kept; with no previous ink: < 0.5 cream, >= 0.5 navy.
//       static func choose(luminance: Double, previous: PostcardInk? = nil) -> PostcardInk }
//
//   struct PostcardTitle: Equatable, Sendable { let lines: [String]; let sizeFactor: Double }   // 1...3 lines, factor in 0.6...1.0
//   struct PostcardMessage: Equatable, Sendable { let text: String; let wasTruncated: Bool }
//
//   enum PostcardText {
//       static let maxMessageLength = 140
//       static func message(_ raw: String) -> PostcardMessage
//       static func typeLine(placeName: String, typeName: String) -> String?
//       static func fitTitle(_ name: String, maxCharsPerLine: Int) -> PostcardTitle
//       static func visitDate(_ date: Date, locale: Locale, timeZone: TimeZone) -> String      // DateFormatter .medium date, no time
//       /// The postcard date line: `visitDate(_, locale:, timeZone: calendar.timeZone)` of a known visit date ("Dec 14, 2026"), nil when
//       /// the visit date is nil (unvisited place or unknown date).
//       static func dateLine(visitDate: Date?, locale: Locale, calendar: Calendar) -> String?
//       static func countryLine(codes: [String], locale: Locale) -> String   // all countries in order, joined with " · " (kept)
//       /// Region first, then the countries: "California, United States"; "Aosta Valley, Italy · France" (one region, then the whole
//       /// countryLine, joined with ", "). nil / empty / whitespace region -> the countryLine alone. A region equal to one of the shown
//       /// country names (case- and diacritic-insensitive after trimming) is not repeated. No countries -> the trimmed region alone.
//       static func locationLine(region: String?, codes: [String], locale: Locale) -> String
//   }
struct PostcardTests {
    // MARK: Style

    @Test func stylesHaveStableRawValuesAndGalleryIsTheDefault() {
        #expect(PostcardStyle.allCases.map(\.rawValue) == ["gallery", "panorama"])
        #expect(PostcardStyle.default == .gallery)
        #expect(PostcardStyle(rawValue: "gallery") == .gallery && PostcardStyle(rawValue: "panorama") == .panorama)
        #expect(PostcardStyle(rawValue: "Gallery") == nil && PostcardStyle(rawValue: "passport") == nil)
        #expect(PostcardStyle(rawValue: "minimal") == nil && PostcardStyle(rawValue: "vintage") == nil, "the old names are only read through storedValue")
    }

    @Test(arguments: ["passport", "Passport", "", "bogus", "vintage ", "minimal2", "Gallery", "PANORAMA"])
    func aStoredValueOfARemovedOrUnknownStyleFallsBackToTheDefault(_ raw: String) {
        #expect(PostcardStyle(storedValue: raw) == .gallery, "\(raw)")
    }

    @Test func theOldStyleNamesMigrate() {
        #expect(PostcardStyle(storedValue: "minimal") == .gallery, "old minimal is the new gallery")
        #expect(PostcardStyle(storedValue: "vintage") == .panorama, "old vintage is the new panorama")
    }

    @Test func aStoredValueOfAKnownStyleOrNilIsRestored() {
        #expect(PostcardStyle(storedValue: "gallery") == .gallery && PostcardStyle(storedValue: "panorama") == .panorama)
        #expect(PostcardStyle(storedValue: nil) == .gallery)
        for s in PostcardStyle.allCases { #expect(PostcardStyle(storedValue: s.rawValue) == s) }
    }

    // MARK: Type line

    @Test(arguments: [
        ("Uluru-Kata Tjuta National Park", "National park", String?.none),
        ("Yellowstone", "National park", "NATIONAL PARK"),
        ("Yellowstone National Park", "National park", nil),
        ("Grand Canyon National Park", "National Park", nil),
        ("Mont-Saint-Michel", "Historic site", "HISTORIC SITE"),
        ("Parc national de la Vanoise", "Parc national", nil),
        ("Zürich Museum", "museum", nil),
        ("ZURICH MUSEUM", "Museum", nil),
        ("Museé d'Orsay", "Museum", "MUSEUM"),
        ("Uluru-Kata Tjuta", "Kata-Tjuta", nil),
        ("Kata Tjuta", "Kata-Tjuta", nil),       // hyphen insensitive
        ("Köln Cathedral", "Cathedral", nil),
        ("Cathedral", "Cathedral", nil),          // equal to the name
        ("Zürich", "ZURICH", nil),                // diacritics insensitive, equal
        ("Eiffel Tower", "Lighthouse", "LIGHTHOUSE"),
    ])
    func typeLineIsShownOnlyWhenItDoesNotDuplicateTheName(_ row: (String, String, String?)) {
        #expect(PostcardText.typeLine(placeName: row.0, typeName: row.1) == row.2, "\(row.0) / \(row.1)")
    }

    @Test func anEmptyTypeNameGivesNoTypeLine() {
        #expect(PostcardText.typeLine(placeName: "Yosemite", typeName: "") == nil)
        #expect(PostcardText.typeLine(placeName: "Yosemite", typeName: "   ") == nil)
    }

    // MARK: Title fitting

    private static let budget = 20
    private static let names = ["Yosemite", "Uluru-Kata Tjuta National Park", "Hat Noppharat Thara–Mu Ko Phi Phi National Park",
                                "Fujisan, sacred place and source of artistic inspiration"]
    private static let long120 = "Parque Nacional de Aguas Termales del Valle Sagrado de los Antiguos Pobladores de la Cordillera Central Occidental Sur"

    private func squashed(_ s: String) -> String { s.filter { !$0.isWhitespace } }

    @Test func shortNamesStayOnOneLineAtFullSize() {
        let t = PostcardText.fitTitle("Yosemite", maxCharsPerLine: Self.budget)
        #expect(t.lines == ["Yosemite"] && t.sizeFactor == 1.0)
    }

    @Test(arguments: names + [long120])
    func noTextIsDroppedAndTheShapeIsValid(_ name: String) {
        let t = PostcardText.fitTitle(name, maxCharsPerLine: Self.budget)
        #expect((1...3).contains(t.lines.count), "\(t.lines.count) lines")
        #expect(squashed(t.lines.joined()) == squashed(name), "joined: \(t.lines)")
        #expect(t.lines.allSatisfy { !$0.isEmpty && $0 == $0.trimmingCharacters(in: .whitespaces) }, "\(t.lines)")
        #expect((0.6...1.0).contains(t.sizeFactor), "factor \(t.sizeFactor)")
    }

    @Test(arguments: names)
    func theNamedExamplesFitTheBudgetAtTheirSizeAndAreBalanced(_ name: String) {
        let t = PostcardText.fitTitle(name, maxCharsPerLine: Self.budget)
        let longest = t.lines.map(\.count).max() ?? 0, shortest = t.lines.map(\.count).min() ?? 0
        #expect(Double(longest) <= Double(Self.budget) / t.sizeFactor + 0.001, "\(t.lines) at \(t.sizeFactor)")
        #expect(shortest * 2 >= longest, "unbalanced: \(t.lines)")
        if t.lines.count > 1 { #expect(t.lines.last?.contains(" ") == true || (t.lines.last?.count ?? 0) > 4, "orphan last line: \(t.lines)") }
    }

    @Test func breaksHappenAtSpacesAndHyphensNeverInsideWords() {
        for name in Self.names {
            let t = PostcardText.fitTitle(name, maxCharsPerLine: Self.budget)
            // Every word (split at spaces, hyphens and dashes) must survive whole on a single line.
            let words = name.split(whereSeparator: { " -–".contains($0) }).map(String.init)
            for w in words { #expect(t.lines.contains { $0.contains(w) }, "word '\(w)' split in \(t.lines)") }
        }
    }

    @Test func aTwoLineSplitIsPreferredAndBalancedForTheUluruName() {
        let t = PostcardText.fitTitle("Uluru-Kata Tjuta National Park", maxCharsPerLine: Self.budget)
        #expect(t.lines.count == 2, "\(t.lines)")
    }

    @Test func aSingleWordLongerThanTheBudgetIsSplitWithoutLosingLetters() {
        let word = "Pneumonoultramicroscopic"
        let t = PostcardText.fitTitle(word, maxCharsPerLine: 10)
        #expect(t.lines.joined() == word && (2...3).contains(t.lines.count), "\(t.lines)")
        #expect(t.lines.allSatisfy { $0.count <= 10 || t.sizeFactor < 1.0 })
    }

    @Test func aVeryLongNameShrinksToTheMinimumFactorAndStillKeepsEverything() {
        #expect(Self.long120.count >= 100)
        let t = PostcardText.fitTitle(Self.long120, maxCharsPerLine: Self.budget)
        #expect(t.sizeFactor == 0.6 && t.lines.count == 3, "\(t.sizeFactor) \(t.lines)")
        #expect(squashed(t.lines.joined()) == squashed(Self.long120))
        let exactly120 = String(repeating: "abcdefghi ", count: 12).trimmingCharacters(in: .whitespaces).prefix(120)
        let t2 = PostcardText.fitTitle(String(exactly120), maxCharsPerLine: Self.budget)
        #expect(squashed(t2.lines.joined()) == squashed(String(exactly120)) && t2.lines.count <= 3)
    }

    @Test func theSizeFactorNeverGrowsAsTheNameGetsLonger() {
        var previous = 1.0
        var name = ""
        for word in ["Grand", "Canyon", "National", "Park", "and", "Surrounding", "Protected", "Wilderness", "Areas", "of", "the", "Southwest"] {
            name += (name.isEmpty ? "" : " ") + word
            let f = PostcardText.fitTitle(name, maxCharsPerLine: Self.budget).sizeFactor
            #expect(f <= previous + 1e-9, "\(name): \(f) after \(previous)")
            previous = f
        }
    }

    @Test func fittingIsDeterministic() {
        for name in Self.names { #expect(PostcardText.fitTitle(name, maxCharsPerLine: 20) == PostcardText.fitTitle(name, maxCharsPerLine: 20)) }
    }

    // MARK: Ink

    @Test(arguments: [(0.0, PostcardInk.cream), (0.2, .cream), (0.44, .cream), (0.56, .navy), (0.8, .navy), (1.0, .navy)])
    func clearlyDarkOrLightPicksTheContrastingInkWhateverCameBefore(_ row: (Double, PostcardInk)) {
        for previous in [nil, PostcardInk.cream, .navy] {
            #expect(PostcardInk.choose(luminance: row.0, previous: previous) == row.1, "lum \(row.0) after \(String(describing: previous))")
        }
    }

    @Test(arguments: [0.45, 0.48, 0.5, 0.52, 0.55])
    func insideTheBandThePreviousInkIsKept(_ lum: Double) {
        #expect(PostcardInk.choose(luminance: lum, previous: .cream) == .cream)
        #expect(PostcardInk.choose(luminance: lum, previous: .navy) == .navy)
    }

    @Test func withoutAPreviousInkTheMidpointDecides() {
        #expect(PostcardInk.choose(luminance: 0.49) == .cream)
        #expect(PostcardInk.choose(luminance: 0.5) == .navy)
        #expect(PostcardInk.choose(luminance: 0.51) == .navy)
    }

    @Test func outOfRangeLuminanceIsClamped() {
        #expect(PostcardInk.choose(luminance: -3, previous: .navy) == .cream)
        #expect(PostcardInk.choose(luminance: 7, previous: .cream) == .navy)
    }

    @Test func tinyChangesDoNotFlipTheInk() {
        var ink = PostcardInk.choose(luminance: 0.3)
        var flips = 0
        for lum in stride(from: 0.46, through: 0.54, by: 0.01) {
            let next = PostcardInk.choose(luminance: lum, previous: ink)
            if next != ink { flips += 1 }
            ink = next
        }
        #expect(flips == 0)
    }

    // MARK: Date

    private func date(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

    @Test func theVisitDateFollowsTheLocale() {
        let utc = TimeZone(identifier: "UTC")!
        let d = date("2025-06-05T12:00:00Z")
        #expect(PostcardText.visitDate(d, locale: Locale(identifier: "en_US"), timeZone: utc) == "Jun 5, 2025")
        #expect(PostcardText.visitDate(d, locale: Locale(identifier: "de_DE"), timeZone: utc) == "05.06.2025")
    }

    @Test func theVisitDateUsesTheGivenTimeZone() {
        let d = date("2025-06-05T23:30:00Z")
        let en = Locale(identifier: "en_US")
        #expect(PostcardText.visitDate(d, locale: en, timeZone: TimeZone(identifier: "UTC")!) == "Jun 5, 2025")
        #expect(PostcardText.visitDate(d, locale: en, timeZone: TimeZone(identifier: "Asia/Tokyo")!) == "Jun 6, 2025")
        #expect(PostcardText.visitDate(d, locale: en, timeZone: TimeZone(identifier: "Pacific/Honolulu")!) == "Jun 5, 2025")
    }

    // MARK: Date line

    @Test func theDateLineReusesTheVisitDateFormat() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let d = date("2026-12-14T12:00:00Z")
        #expect(PostcardText.dateLine(visitDate: d, locale: Locale(identifier: "en_US"), calendar: cal) == "Dec 14, 2026")
        #expect(PostcardText.dateLine(visitDate: d, locale: Locale(identifier: "en_US"), calendar: cal)
                == PostcardText.visitDate(d, locale: Locale(identifier: "en_US"), timeZone: cal.timeZone))
        #expect(PostcardText.dateLine(visitDate: d, locale: Locale(identifier: "de_DE"), calendar: cal) == "14.12.2026")
    }

    @Test func noVisitDateMeansNoDateLine() {
        #expect(PostcardText.dateLine(visitDate: nil, locale: Locale(identifier: "en_US"), calendar: Calendar(identifier: .gregorian)) == nil)
    }

    @Test func theDateLineUsesTheCalendarsTimeZone() {
        let d = date("2026-12-14T23:30:00Z")
        var tokyo = Calendar(identifier: .gregorian), honolulu = Calendar(identifier: .gregorian)
        tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        honolulu.timeZone = TimeZone(identifier: "Pacific/Honolulu")!
        let en = Locale(identifier: "en_US")
        #expect(PostcardText.dateLine(visitDate: d, locale: en, calendar: tokyo) == "Dec 15, 2026")
        #expect(PostcardText.dateLine(visitDate: d, locale: en, calendar: honolulu) == "Dec 14, 2026")
    }

    // MARK: Message

    @Test func theMessageIsTrimmedAndKeepsInnerWhitespace() {
        let m = PostcardText.message("  \n Wish you were here \n\t")
        #expect(m == PostcardMessage(text: "Wish you were here", wasTruncated: false))
        #expect(PostcardText.message("a  b\nc").text == "a  b\nc")
    }

    @Test(arguments: ["", " ", "   \n\t  ", "\u{00A0}\u{2003}"])
    func aWhitespaceOnlyMessageIsEmpty(_ raw: String) {
        #expect(PostcardText.message(raw) == PostcardMessage(text: "", wasTruncated: false))
    }

    @Test func aMessageOfExactlyTheLimitIsKeptWhole() {
        let raw = String(repeating: "a", count: 140)
        #expect(PostcardText.maxMessageLength == 140)
        #expect(PostcardText.message(raw) == PostcardMessage(text: raw, wasTruncated: false))
    }

    @Test func aLongerMessageIsCutAtTheLimitAndReportedAsTruncated() {
        let m = PostcardText.message(String(repeating: "b", count: 141))
        #expect(m.text == String(repeating: "b", count: 140) && m.wasTruncated, "no ellipsis is added silently")
        #expect(!m.text.hasSuffix("…") && !m.text.hasSuffix("..."))
    }

    @Test func truncationNeverSplitsAGraphemeCluster() {
        // 139 plain characters, then a family emoji (one cluster of 11 UTF-16 units), then more text.
        let family = "👨‍👩‍👧‍👦"
        let raw = String(repeating: "x", count: 139) + family + "tail"
        let m = PostcardText.message(raw)
        #expect(m.text == String(repeating: "x", count: 139) + family && m.wasTruncated)
        #expect(m.text.count == 140)
        // A cluster that would straddle the limit is kept whole only if it fits; otherwise it is dropped entirely, never cut.
        let flags = String(repeating: "y", count: 139) + "🇯🇵🇯🇵"
        let f = PostcardText.message(flags)
        #expect(f.text == String(repeating: "y", count: 139) + "🇯🇵" && f.wasTruncated)
        let combining = String(repeating: "z", count: 139) + "e\u{0301}" + "more"
        #expect(PostcardText.message(combining).text == String(repeating: "z", count: 139) + "e\u{0301}")
    }

    @Test func trimmingHappensBeforeCountingTheLimit() {
        let raw = "   " + String(repeating: "c", count: 140) + "   "
        #expect(PostcardText.message(raw) == PostcardMessage(text: String(repeating: "c", count: 140), wasTruncated: false))
    }

    // MARK: Country line

    @Test func aSingleCountryUsesTheLocalizedName() {
        #expect(PostcardText.countryLine(codes: ["US"], locale: Locale(identifier: "en_US")) == "United States")
        #expect(PostcardText.countryLine(codes: ["DE"], locale: Locale(identifier: "de_DE")) == "Deutschland")
        #expect(PostcardText.countryLine(codes: ["JP"], locale: Locale(identifier: "en_GB")) == "Japan")
    }

    @Test func aMultiCountryPlaceJoinsAllCountriesInOrderWithAMiddleDot() {
        let en = Locale(identifier: "en_US")
        #expect(PostcardText.countryLine(codes: ["AR", "BR"], locale: en) == "Argentina · Brazil")
        #expect(PostcardText.countryLine(codes: ["ZM", "ZW"], locale: en) == "Zambia · Zimbabwe")
        #expect(PostcardText.countryLine(codes: ["ZW", "ZM", "ZW"], locale: en) == "Zimbabwe · Zambia", "duplicates are dropped")
    }

    @Test func unknownLowercaseAndEmptyCodesAreHandledGracefully() {
        let en = Locale(identifier: "en_US")
        #expect(PostcardText.countryLine(codes: [], locale: en) == "")
        #expect(PostcardText.countryLine(codes: ["us"], locale: en) == "United States", "codes are case-insensitive")
        #expect(PostcardText.countryLine(codes: ["Q1"], locale: en) == "Q1", "an unknown code is shown as it is")
        #expect(PostcardText.countryLine(codes: ["US", "Q1"], locale: en) == "United States · Q1")
    }

    // MARK: Location line

    private static let en = Locale(identifier: "en_US")

    @Test func theRegionComesFirstThenTheCountry() {
        #expect(PostcardText.locationLine(region: "California", codes: ["US"], locale: Self.en) == "California, United States")
        #expect(PostcardText.locationLine(region: "Bavaria", codes: ["DE"], locale: Locale(identifier: "de_DE")) == "Bavaria, Deutschland")
    }

    @Test func aMultiCountryPlaceKeepsTheMiddleDotJoinAfterTheRegion() {
        #expect(PostcardText.locationLine(region: "Aosta Valley", codes: ["IT", "FR"], locale: Self.en) == "Aosta Valley, Italy · France")
        #expect(PostcardText.locationLine(region: "Patagonia", codes: ["AR", "CL"], locale: Self.en) == "Patagonia, Argentina · Chile")
    }

    @Test(arguments: [String?.none, "", "   ", "\n\t "])
    func noRegionMeansJustTheCountries(_ region: String?) {
        #expect(PostcardText.locationLine(region: region, codes: ["US"], locale: Self.en) == "United States")
        #expect(PostcardText.locationLine(region: region, codes: ["AR", "BR"], locale: Self.en) == "Argentina · Brazil")
        #expect(PostcardText.locationLine(region: region, codes: [], locale: Self.en) == "")
    }

    @Test func theRegionIsTrimmed() {
        #expect(PostcardText.locationLine(region: "  Utah \n", codes: ["US"], locale: Self.en) == "Utah, United States")
    }

    @Test func aRegionEqualToACountryNameIsNotRepeated() {
        #expect(PostcardText.locationLine(region: "Singapore", codes: ["SG"], locale: Self.en) == "Singapore")
        #expect(PostcardText.locationLine(region: "singapore", codes: ["SG"], locale: Self.en) == "Singapore", "case-insensitive")
        #expect(PostcardText.locationLine(region: " Singapore ", codes: ["SG"], locale: Self.en) == "Singapore")
        #expect(PostcardText.locationLine(region: "Brazil", codes: ["AR", "BR"], locale: Self.en) == "Argentina · Brazil", "one of several countries")
        #expect(PostcardText.locationLine(region: "Reunion", codes: ["RE"], locale: Self.en) == "Réunion", "diacritics are ignored when comparing")
        // A region that merely contains the country name is a real region.
        #expect(PostcardText.locationLine(region: "New Mexico", codes: ["MX"], locale: Self.en) == "New Mexico, Mexico")
    }

    @Test func noCountriesLeavesTheRegionAlone() {
        #expect(PostcardText.locationLine(region: "Lake District", codes: [], locale: Self.en) == "Lake District")
    }

    @Test func unknownAndLowercaseCodesBehaveAsInTheCountryLine() {
        #expect(PostcardText.locationLine(region: "Somewhere", codes: ["Q1"], locale: Self.en) == "Somewhere, Q1")
        #expect(PostcardText.locationLine(region: "Texas", codes: ["us"], locale: Self.en) == "Texas, United States")
        #expect(PostcardText.locationLine(region: "Texas", codes: ["US", "Q1"], locale: Self.en) == "Texas, United States · Q1")
    }

    @Test func theCountryLineIsUnchanged() {
        #expect(PostcardText.countryLine(codes: ["AR", "BR"], locale: Self.en) == "Argentina · Brazil")
    }
}
