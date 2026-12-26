import Testing
import Foundation
@testable import RoampassCore

/// Share cards: which cards exist, what goes on them, and the caption. The views are UI types (Roampass/UI/ShareCardArt.swift); the
/// decisions are pure functions over plain values in Core.
///
/// Core API assumed (Roampass/Core/ShareCards.swift; none exists yet, so these tests are expected RED):
///  - `struct ShareRingInput: Equatable, Sendable { id: String; title: String; visited: Int; total: Int }` (one interest group).
///  - `struct ShareMedalInput: Equatable, Sendable { id: String; level: Int; isCompletion: Bool; earnedDate: Date? }` (one EARNED award).
///  - `struct ShareMedalSelection: Equatable { medals: [ShareMedalInput]; earnedCount: Int }`.
///  - `enum ShareRegion: CaseIterable { case usStates, canada, australia, europe }` in this order, with `countryCode` "US", "CA", "AU"
///    (europe is a continent atlas without one country code: see ShareEuropeAtlasTests for `countryCodes` and `isContinentAtlas`).
///  - `enum ShareCardKind: Hashable { case interests, medals, countries, regions(ShareRegion) }`.
///  - `enum ShareCards`:
///      `static let maxRings = 8`, `static let maxMedals = 9`
///      `static func interestRings(_ groups: [ShareRingInput]) -> [ShareRingInput]?`: only visited > 0, visited descending, then
///        title (case-insensitive ascending), then id; at most 8; nil (card unavailable) when nothing remains.
///      `static func medals(_ earned: [ShareMedalInput]) -> ShareMedalSelection?`: completions first, then higher level, then newest
///        earnedDate (nil dates last), then id; at most 9; `earnedCount` = number of earned inputs (all, not 9); nil when none.
///      `static func countriesAvailable(visitedCountries: Int) -> Bool`: true for at least one.
///      `static func regionsAvailable(visitsByCountry: [String: Int]) -> [ShareRegion]`: regions whose country code has >= 1 visit
///        (code compared case-insensitively), in `ShareRegion.allCases` order.
///      `static func available(interestGroups:earnedAwards:visitedCountries:visitsByCountry:totalVisits:) -> [ShareCardKind]`:
///        [.interests, .medals, .countries, .regions(...)...] in that order, each only when available; EMPTY when totalVisits == 0
///        (Share disabled), whatever the other inputs say.
///  - `struct ShareCaptionCounts: Equatable { places, countries, badges, interests, regionVisited, regionTotal: Int }` (all default 0).
///  - `enum ShareCaption { static func text(kind: ShareCardKind, counts: ShareCaptionCounts, appStoreURL: URL?) -> String }`:
///      countries: "My travels so far: 10 places in 5 countries. Roampass: Travel Passport"
///      interests: "My travels so far: 10 places across 4 categories. Roampass: Travel Passport"
///      medals:    "My travels so far: 12 badges earned. Roampass: Travel Passport"
///      regions:   "My travels so far: 12 of 50 US states. Roampass: Travel Passport" (Canada: "provinces and territories",
///                 Australia: "states and territories"; regionVisited of regionTotal)
///      singular for 1 ("1 place in 1 country", "1 badge earned", "across 1 category"); negative counts read as 0.
///      With a URL the text is followed by "\n" and the absolute string; nil adds nothing. English only, always under 200 characters
///      for URLs up to 100 characters, and only counts as variable parts (no names, e-mail, dates, coordinates).
struct ShareCardSelectionTests {
    private typealias R = ShareRingInput
    private typealias M = ShareMedalInput

    private static func date(_ day: Int) -> Date { Date(timeIntervalSince1970: Double(day) * 86_400) }
    private static func ring(_ id: String, _ visited: Int, _ total: Int = 20, title: String? = nil) -> R {
        R(id: id, title: title ?? id.capitalized, visited: visited, total: total)
    }
    private static func medal(_ id: String, level: Int = 1, completion: Bool = false, day: Int? = 1) -> M {
        M(id: id, level: level, isCompletion: completion, earnedDate: day.map(date))
    }

    // MARK: Interests card

    @Test func onlyVisitedGroupsAppearMostVisitedFirst() throws {
        let r = try #require(ShareCards.interestRings([Self.ring("a", 0), Self.ring("b", 3), Self.ring("c", 7), Self.ring("d", 1), Self.ring("e", 0)]))
        #expect(r.map(\.id) == ["c", "b", "d"])
    }

    @Test func equalCountsFallBackToTheTitleThenTheID() throws {
        let r = try #require(ShareCards.interestRings([
            Self.ring("x1", 4, title: "Zoos"), Self.ring("x2", 4, title: "beaches"), Self.ring("x3", 4, title: "Castles"),
            Self.ring("y2", 4, title: "Castles"), Self.ring("z", 5, title: "Zzz"),
        ]))
        #expect(r.map(\.id) == ["z", "x2", "x3", "y2", "x1"], "5 first; then beaches, Castles (x3 before y2 by id), Zoos; titles case-insensitive")
    }

    @Test func atMostEightRingsAreKept() throws {
        let many = (1...12).map { Self.ring("g\($0)", $0) }
        let r = try #require(ShareCards.interestRings(many))
        #expect(r.count == 8 && r.map(\.visited) == [12, 11, 10, 9, 8, 7, 6, 5])
        #expect(ShareCards.maxRings == 8)
        #expect(ShareCards.interestRings(Array(many.prefix(8)))?.count == 8)
        #expect(ShareCards.interestRings(Array(many.prefix(3)))?.count == 3)
    }

    // Story format: up to 12 rings (4 columns x 3 rows); the Feed keeps 8. Core API (additive):
    //   `static let maxStoryRings = 12` and `static func interestRings(_ groups: [ShareRingInput], limit: Int = ShareCards.maxRings) -> [ShareRingInput]?`
    //   `limit` is clamped to 1...maxStoryRings (12 is a hard cap); the selection and ordering rules are identical for every limit.

    @Test func theStoryKeepsUpToTwelveRingsAndItsFirstEightAreTheFeedList() throws {
        #expect(ShareCards.maxStoryRings == 12 && ShareCards.maxRings == 8)
        let many = (1...20).map { Self.ring("g\($0)", $0) }
        let feed = try #require(ShareCards.interestRings(many))
        let story = try #require(ShareCards.interestRings(many, limit: ShareCards.maxStoryRings))
        #expect(feed.count == 8 && story.count == 12)
        #expect(story.map(\.visited) == Array((9...20).reversed()), "same order, 12 deep")
        #expect(Array(story.prefix(8)) == feed, "the Feed list is the head of the Story list")
        #expect(ShareCards.interestRings(many, limit: ShareCards.maxRings) == feed, "the default is the Feed cap")
    }

    @Test func twelveIsAHardCap() throws {
        let many = (1...30).map { Self.ring("g\($0)", $0) }
        #expect(ShareCards.interestRings(many, limit: 13)?.count == 12)
        #expect(ShareCards.interestRings(many, limit: 1_000)?.count == 12)
        #expect(ShareCards.interestRings(many, limit: Int.max)?.count == 12)
        #expect(ShareCards.interestRings(many, limit: 12)?.count == 12)
        #expect(ShareCards.interestRings(many, limit: 5)?.count == 5, "a smaller limit still works")
        #expect(ShareCards.interestRings(many, limit: 0) == nil && ShareCards.interestRings(many, limit: -3) == nil, "no room, no card")
    }

    @Test func fewerThanEightInterestsGiveAllOfThemInBothFormats() throws {
        for n in 1...7 {
            let groups = (1...n).map { Self.ring("g\($0)", $0) }
            let feed = try #require(ShareCards.interestRings(groups)), story = try #require(ShareCards.interestRings(groups, limit: 12))
            #expect(feed.count == n && story == feed, "n = \(n)")
        }
        let nine = (1...9).map { Self.ring("g\($0)", $0) }
        #expect(ShareCards.interestRings(nine)?.count == 8 && ShareCards.interestRings(nine, limit: 12)?.count == 9)
        let twelve = (1...12).map { Self.ring("g\($0)", $0) }
        #expect(ShareCards.interestRings(twelve, limit: 12)?.count == 12 && ShareCards.interestRings(twelve)?.count == 8)
    }

    @Test func theStoryUsesTheSameFilteringAndTieRules() throws {
        var groups = (1...14).map { Self.ring("v\($0)", 3, title: $0 % 2 == 0 ? "beta" : "Alpha") }
        groups += [Self.ring("zero", 0), Self.ring("neg", -2)]
        let story = try #require(ShareCards.interestRings(groups, limit: 12))
        #expect(story.count == 12 && !story.contains { $0.id == "zero" || $0.id == "neg" }, "unvisited groups never appear")
        #expect(story.map(\.id) == ["v1", "v11", "v13", "v3", "v5", "v7", "v9", "v10", "v12", "v14", "v2", "v4"],
                "equal counts: title case-insensitive (Alpha before beta), then id as a string")
        #expect(ShareCards.interestRings(groups, limit: 12) == ShareCards.interestRings(groups.reversed(), limit: 12), "input order is irrelevant")
        #expect(ShareCards.interestRings([Self.ring("z", 0)], limit: 12) == nil)
    }

    @Test func noVisitedGroupMeansTheCardIsUnavailable() {
        #expect(ShareCards.interestRings([]) == nil)
        #expect(ShareCards.interestRings([Self.ring("a", 0), Self.ring("b", 0)]) == nil)
        #expect(ShareCards.interestRings([Self.ring("neg", -3)]) == nil, "a negative count is not a visit")
    }

    @Test func theRingKeepsItsNumbers() throws {
        let r = try #require(ShareCards.interestRings([Self.ring("a", 3, 17)]))
        #expect(r == [R(id: "a", title: "A", visited: 3, total: 17)])
    }

    @Test func theInterestSelectionIsDeterministicWhateverTheInputOrder() throws {
        let rings = (1...10).map { Self.ring("g\($0)", ($0 * 7) % 5 + 1, title: "T\($0 % 3)") }
        let a = ShareCards.interestRings(rings), b = ShareCards.interestRings(rings.reversed())
        #expect(a == b)
    }

    // MARK: Medals card

    @Test func completionsComeFirstThenHigherLevelThenNewest() throws {
        let sel = try #require(ShareCards.medals([
            Self.medal("low-new", level: 1, day: 30), Self.medal("high-old", level: 10, day: 1), Self.medal("high-new", level: 10, day: 20),
            Self.medal("done-old", level: 1, completion: true, day: 2), Self.medal("done-new", level: 5, completion: true, day: 40),
            Self.medal("done-newest-low", level: 1, completion: true, day: 50),
        ]))
        #expect(sel.medals.map(\.id) == ["done-new", "done-newest-low", "done-old", "high-new", "high-old", "low-new"],
                "completions by level then newest: done-new (5), done-newest-low (1, day 50), done-old (1, day 2); then high-new, high-old; then low-new")
    }

    @Test func undatedMedalsComeLastWithinTheirLevelAndTiesAreStable() throws {
        let sel = try #require(ShareCards.medals([Self.medal("b", level: 5, day: nil), Self.medal("a", level: 5, day: nil), Self.medal("c", level: 5, day: 3)]))
        #expect(sel.medals.map(\.id) == ["c", "a", "b"], "dated first, then undated by id")
    }

    @Test func atMostNineMedalsButTheEarnedCountIsTheTotal() throws {
        let earned = (1...14).map { Self.medal("m\($0)", level: $0, day: $0) }
        let sel = try #require(ShareCards.medals(earned))
        #expect(sel.medals.count == 9 && sel.earnedCount == 14 && ShareCards.maxMedals == 9)
        #expect(sel.medals.map(\.level) == [14, 13, 12, 11, 10, 9, 8, 7, 6])
        let few = try #require(ShareCards.medals(Array(earned.prefix(4))))
        #expect(few.medals.count == 4 && few.earnedCount == 4)
    }

    @Test func noMedalMeansTheCardIsUnavailable() {
        #expect(ShareCards.medals([]) == nil)
    }

    @Test func theMedalSelectionIsDeterministicWhateverTheInputOrder() throws {
        let earned = (1...12).map { Self.medal("m\($0)", level: $0 % 4, completion: $0 % 5 == 0, day: $0 % 3 == 0 ? nil : $0) }
        #expect(ShareCards.medals(earned) == ShareCards.medals(earned.reversed()))
    }

    // MARK: Countries and regions

    @Test func theCountriesCardNeedsAVisitedCountry() {
        #expect(!ShareCards.countriesAvailable(visitedCountries: 0))
        #expect(!ShareCards.countriesAvailable(visitedCountries: -1))
        #expect(ShareCards.countriesAvailable(visitedCountries: 1) && ShareCards.countriesAvailable(visitedCountries: 80))
    }

    @Test func eachRegionCardNeedsAVisitInThatCountry() {
        #expect(ShareRegion.allCases == [.usStates, .canada, .australia, .europe], "europe (a continent atlas) comes last; see ShareEuropeAtlasTests")
        #expect(ShareRegion.usStates.countryCode == "US" && ShareRegion.canada.countryCode == "CA" && ShareRegion.australia.countryCode == "AU")
        #expect(ShareCards.regionsAvailable(visitsByCountry: [:]).isEmpty)
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["US": 3]) == [.usStates])
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["AU": 1, "US": 1]) == [.usStates, .australia], "fixed order, not dictionary order")
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["CA": 2, "AU": 2, "US": 2]) == [.usStates, .canada, .australia])
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["US": 0, "CA": 0, "JP": 9]).isEmpty, "zero visits and other countries do not count (FR would now make the Europe card available)")
        #expect(ShareCards.regionsAvailable(visitsByCountry: ["us": 1]) == [.usStates], "codes are case-insensitive")
    }

    // MARK: The list of cards

    private static func available(rings: [R] = [], medals: [M] = [], countries: Int = 0, byCountry: [String: Int] = [:], total: Int) -> [ShareCardKind] {
        ShareCards.available(interestGroups: rings, earnedAwards: medals, visitedCountries: countries, visitsByCountry: byCountry, totalVisits: total)
    }

    @Test func noVisitsMeansNoCardsWhateverElseIsSet() {
        #expect(Self.available(total: 0).isEmpty)
        #expect(Self.available(rings: [Self.ring("a", 3)], medals: [Self.medal("m")], countries: 2, byCountry: ["US": 2], total: 0).isEmpty,
                "Share is disabled without visits")
        #expect(Self.available(total: -1).isEmpty)
    }

    @Test func allCardsComeInTheFixedOrder() {
        let k = Self.available(rings: [Self.ring("a", 3)], medals: [Self.medal("m")], countries: 3, byCountry: ["AU": 1, "CA": 1, "US": 1], total: 9)
        #expect(k == [.interests, .medals, .countries, .regions(.usStates), .regions(.canada), .regions(.australia)])
    }

    @Test func eachCardAppearsOnlyWhenItsOwnConditionHolds() {
        #expect(Self.available(countries: 1, total: 1) == [.countries])
        #expect(Self.available(medals: [Self.medal("m")], total: 1) == [.medals])
        #expect(Self.available(rings: [Self.ring("a", 1)], total: 1) == [.interests])
        #expect(Self.available(rings: [Self.ring("a", 0)], total: 1).isEmpty, "a visit exists but nothing qualifies for any card")
        #expect(Self.available(rings: [Self.ring("a", 2)], countries: 2, byCountry: ["CA": 1], total: 2) == [.interests, .countries, .regions(.canada)])
        #expect(Self.available(medals: [Self.medal("m")], byCountry: ["AU": 1], total: 1) == [.medals, .regions(.australia)])
    }

    // MARK: Caption

    private static let name = "Roampass: Travel Passport"
    private static let en = ShareCaptionCounts(places: 10, countries: 5, badges: 12, interests: 4, regionVisited: 12, regionTotal: 50)

    @Test func theCountriesCaptionMatchesTheExample() {
        #expect(ShareCaption.text(kind: .countries, counts: Self.en, appStoreURL: nil) == "My travels so far: 10 places in 5 countries. Roampass: Travel Passport")
    }

    @Test func eachKindHasItsOwnSentence() {
        #expect(ShareCaption.text(kind: .interests, counts: Self.en, appStoreURL: nil) == "My travels so far: 10 places across 4 categories. Roampass: Travel Passport")
        #expect(ShareCaption.text(kind: .medals, counts: Self.en, appStoreURL: nil) == "My travels so far: 12 badges earned. Roampass: Travel Passport")
        #expect(ShareCaption.text(kind: .regions(.usStates), counts: Self.en, appStoreURL: nil) == "My travels so far: 12 of 50 US states. Roampass: Travel Passport")
        let ca = ShareCaptionCounts(regionVisited: 3, regionTotal: 13), au = ShareCaptionCounts(regionVisited: 2, regionTotal: 8)
        #expect(ShareCaption.text(kind: .regions(.canada), counts: ca, appStoreURL: nil) == "My travels so far: 3 of 13 Canadian provinces and territories. Roampass: Travel Passport")
        #expect(ShareCaption.text(kind: .regions(.australia), counts: au, appStoreURL: nil) == "My travels so far: 2 of 8 Australian states and territories. Roampass: Travel Passport")
    }

    @Test func oneIsSingular() {
        let one = ShareCaptionCounts(places: 1, countries: 1, badges: 1, interests: 1, regionVisited: 1, regionTotal: 50)
        #expect(ShareCaption.text(kind: .countries, counts: one, appStoreURL: nil) == "My travels so far: 1 place in 1 country. Roampass: Travel Passport")
        #expect(ShareCaption.text(kind: .medals, counts: one, appStoreURL: nil) == "My travels so far: 1 badge earned. Roampass: Travel Passport")
        #expect(ShareCaption.text(kind: .interests, counts: one, appStoreURL: nil) == "My travels so far: 1 place across 1 category. Roampass: Travel Passport")
        #expect(ShareCaption.text(kind: .regions(.usStates), counts: one, appStoreURL: nil) == "My travels so far: 1 of 50 US states. Roampass: Travel Passport")
    }

    @Test func zeroAndNegativeCountsAreSafe() {
        let neg = ShareCaptionCounts(places: -4, countries: -1, badges: -9, interests: -2, regionVisited: -3, regionTotal: -50)
        #expect(ShareCaption.text(kind: .countries, counts: neg, appStoreURL: nil) == "My travels so far: 0 places in 0 countries. Roampass: Travel Passport")
        #expect(ShareCaption.text(kind: .medals, counts: ShareCaptionCounts(), appStoreURL: nil) == "My travels so far: 0 badges earned. Roampass: Travel Passport")
        for kind in Self.allKinds { #expect(!ShareCaption.text(kind: kind, counts: neg, appStoreURL: nil).contains("-")) }
    }

    @Test func theURLFollowsOnItsOwnLineAndNilAddsNothing() throws {
        let url = try #require(URL(string: "https://apps.apple.com/app/id1234567890"))
        let with = ShareCaption.text(kind: .countries, counts: Self.en, appStoreURL: url)
        #expect(with == "My travels so far: 10 places in 5 countries. Roampass: Travel Passport\nhttps://apps.apple.com/app/id1234567890")
        let without = ShareCaption.text(kind: .countries, counts: Self.en, appStoreURL: nil)
        #expect(!without.contains("http") && !without.contains("\n"))
    }

    @Test func everyCaptionStaysUnder200CharactersEvenWithALongURL() throws {
        let url = try #require(URL(string: "https://apps.apple.com/us/app/roampass-travel-passport/id1234567890?l=en&mt=8&ct=share"))
        #expect(url.absoluteString.count <= 100)
        let big = ShareCaptionCounts(places: 99_999, countries: 193, badges: 9_999, interests: 18, regionVisited: 50, regionTotal: 50)
        for kind in Self.allKinds {
            for counts in [Self.en, big, ShareCaptionCounts()] {
                for u in [url, nil] {
                    let t = ShareCaption.text(kind: kind, counts: counts, appStoreURL: u)
                    #expect(t.count < 200, "\(kind): \(t.count) characters")
                }
            }
        }
    }

    /// By construction the caption holds fixed English words, the app name and the counts: nothing else can leak in.
    @Test func theCaptionCarriesNothingButCountsAndFixedWords() throws {
        let url = try #require(URL(string: "https://apps.apple.com/app/id1234567890"))
        let counts = ShareCaptionCounts(places: 314, countries: 27, badges: 41, interests: 6, regionVisited: 12, regionTotal: 50)
        let allowedWords: Set<String> = ["My", "travels", "so", "far:", "places", "place", "in", "across", "countries", "country", "categories",
                                         "category", "badges", "badge", "earned", "of", "US", "states", "Canadian", "provinces", "and",
                                         "territories", "Australian", "European", "Roampass:", "Travel", "Passport"]
        for kind in Self.allKinds {
            let text = ShareCaption.text(kind: kind, counts: counts, appStoreURL: url)
            let body = try #require(text.components(separatedBy: "\n").first)
            for w in body.split(separator: " ").map({ String($0).trimmingCharacters(in: CharacterSet(charactersIn: ".")) }) where Int(w) == nil {
                #expect(allowedWords.contains(w), "unexpected word \(w) in \(kind)")
            }
            let numbers = body.split(separator: " ").compactMap { Int($0) }   // counts are always followed by a word, never by a period
            #expect(numbers.allSatisfy { [314, 27, 41, 6, 12, 50].contains($0) }, "\(kind): \(numbers)")
            #expect(!body.contains("@") && !body.contains("/") && !body.contains("°"), "no e-mail, date or coordinate shapes: \(body)")
            #expect(body.range(of: #"\d{4}-\d{2}"#, options: .regularExpression) == nil)
        }
    }

    @Test func theCaptionIsIdenticalForIdenticalCounts() {
        for kind in Self.allKinds { #expect(ShareCaption.text(kind: kind, counts: Self.en, appStoreURL: nil) == ShareCaption.text(kind: kind, counts: Self.en, appStoreURL: nil)) }
    }

    private static let allKinds: [ShareCardKind] = [.interests, .medals, .countries] + ShareRegion.allCases.map { .regions($0) }
}
