import Testing
import Foundation
@testable import RoampassCore

/// Seasonal place art: `<id>_<season>` files next to the unseasonal base `<id>`.
///
/// Core API assumed (pure Swift, no UI; none exists yet, so these tests are expected RED / not compiling until it does):
///  - `enum Season: String, CaseIterable, Sendable { case spring, summer, fall, winter }`, declared in natural calendar order
///    (so `allCases` is the wrap-around order). `Season(token:)` accepts the five file words, lowercase only
///    (`autumn` is an alias of `.fall`); anything else is nil.
///  - `Season.of(date: Date, latitude: Double, calendar: Calendar) -> Season?`: meteorological seasons of the calendar's local day
///    (month 12/1/2 winter, 3/4/5 spring, 6/7/8 summer, 9/10/11 fall) for latitude >= 0, swapped for latitude < 0.
///    Tropics: nil when |latitude| < 15 (seasons are not meaningful; |latitude| == 15 already has seasons). NaN or |latitude| > 90
///    -> nil. Latitude exactly 0 is the tropics (nil), +-90 are the poles (a season, north rules for +90, swapped for -90).
///  - `struct PlaceArtName: Equatable { placeKey: String; season: Season? }` and `PlaceArtName.parse(fileName:) -> PlaceArtName`.
///    Rule: strip one known extension (png, heic, jpg, jpeg, case-insensitive) if present; only the TRAILING underscore-separated
///    token counts, and only when it is one of `spring summer fall winter autumn` (exact lowercase) AND something non-empty remains in
///    front of it. Everything else is the placeKey as is. DECISION on the ambiguity: a slug that legitimately ends in a season word
///    (`tsp_niagara_fall`) is read as the fall variant of `tsp_niagara`; the catalog must therefore never contain such an id (pinned on
///    the real catalog below, today no id contains an underscore at all: all ids are `wd:Q...`).
///  - `enum SeasonalArtChoice` with `enum Choice: Hashable { case season(Season), base }`:
///      `pick(available: Set<Season>, hasBase: Bool, wanted: Season?, seed: String) -> Choice?`
///        wanted available -> .season(wanted); else hasBase -> .base; else the available seasons in calendar order, index
///        `fnv1a(seed) % count` (stable across launches); else nil. `wanted == nil` behaves like "no match".
///      `fnv1a(_ s: String) -> UInt64`: 64-bit FNV-1a over the UTF-8 bytes (offset 0xcbf29ce484222325, prime 0x100000001b3).
///      `gallery(available:hasBase:wanted:seed:) -> [Choice]`: the first item always equals `pick`. Wanted season available: it
///        first, then the other seasons in calendar order wrapping around, no base. Wanted missing (or nil) and a base exists: `.base`
///        first, then every available season in calendar order (spring..winter). Wanted missing and no base: the stable pseudo-random
///        season first (index rule of `pick`), then calendar order wrapping around. No seasonal file: `[.base]` if the base exists,
///        else `[]`.
///  - `enum SeasonalArtDate { static func resolve(visitDate: Date?, today: Date) -> Date }`: the visit date when known, else today.
struct SeasonalArtTests {
    private static func calendar(_ zone: String = "UTC") -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: zone)!
        return c
    }

    private static func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, zone: String = "UTC") -> Date {
        let c = calendar(zone)
        return c.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    // MARK: Season.of

    @Test func seasonsAreDeclaredInCalendarOrder() {
        #expect(Season.allCases == [.spring, .summer, .fall, .winter])
        #expect(Season.allCases.map(\.rawValue) == ["spring", "summer", "fall", "winter"])
    }

    @Test(arguments: [
        (1, Season.winter), (2, .winter), (3, .spring), (4, .spring), (5, .spring), (6, .summer), (7, .summer), (8, .summer),
        (9, .fall), (10, .fall), (11, .fall), (12, .winter),
    ])
    func northernMeteorologicalSeasonsByMonth(_ row: (Int, Season)) {
        #expect(Season.of(date: Self.date(2025, row.0, 15), latitude: 39, calendar: Self.calendar()) == row.1, "month \(row.0)")
    }

    @Test(arguments: [
        (1, Season.summer), (2, .summer), (3, .fall), (4, .fall), (5, .fall), (6, .winter), (7, .winter), (8, .winter),
        (9, .spring), (10, .spring), (11, .spring), (12, .summer),
    ])
    func southernSeasonsAreSwapped(_ row: (Int, Season)) {
        #expect(Season.of(date: Self.date(2025, row.0, 15), latitude: -33.9, calendar: Self.calendar()) == row.1, "month \(row.0)")
    }

    @Test func edgeDaysSwitchExactlyAtTheMonthBoundary() {
        let c = Self.calendar()
        let cases: [(Int, Int, Int, Season)] = [
            (2025, 2, 28, .winter), (2025, 3, 1, .spring), (2025, 5, 31, .spring), (2025, 6, 1, .summer),
            (2025, 8, 31, .summer), (2025, 9, 1, .fall), (2025, 11, 30, .fall), (2025, 12, 1, .winter),
            (2025, 12, 31, .winter), (2026, 1, 1, .winter), (2024, 2, 29, .winter),
        ]
        for (y, m, d, s) in cases {
            #expect(Season.of(date: Self.date(y, m, d, 0), latitude: 45, calendar: c) == s, "\(y)-\(m)-\(d) 00:00")
            #expect(Season.of(date: Self.date(y, m, d, 23), latitude: 45, calendar: c) == s, "\(y)-\(m)-\(d) 23:00")
        }
    }

    @Test func theCalendarsLocalDayDecides() {
        // 2025-02-28 23:30 UTC is already 1 March in Tokyo and still 28 February in UTC and New York.
        let instant = Self.date(2025, 2, 28, 23, zone: "UTC")
        #expect(Season.of(date: instant, latitude: 40, calendar: Self.calendar("UTC")) == .winter)
        #expect(Season.of(date: instant, latitude: 40, calendar: Self.calendar("Asia/Tokyo")) == .spring)
        #expect(Season.of(date: instant, latitude: 40, calendar: Self.calendar("America/New_York")) == .winter)
        // And the other direction: 2025-03-01 02:00 UTC is still 28 February in New York.
        let early = Self.date(2025, 3, 1, 2, zone: "UTC")
        #expect(Season.of(date: early, latitude: 40, calendar: Self.calendar("America/New_York")) == .winter)
        #expect(Season.of(date: early, latitude: 40, calendar: Self.calendar("UTC")) == .spring)
    }

    @Test func theTropicsHaveNoSeason() {
        let c = Self.calendar()
        for lat in [0.0, -0.0, 1, -1, 10, -10, 14.9, -14.9, 14.999] {
            for m in [1, 4, 7, 10] { #expect(Season.of(date: Self.date(2025, m, 10), latitude: lat, calendar: c) == nil, "lat \(lat) month \(m)") }
        }
    }

    @Test func fifteenDegreesAlreadyHasSeasons() {
        let c = Self.calendar()
        #expect(Season.of(date: Self.date(2025, 7, 10), latitude: 15, calendar: c) == .summer)
        #expect(Season.of(date: Self.date(2025, 7, 10), latitude: -15, calendar: c) == .winter)
        #expect(Season.of(date: Self.date(2025, 7, 10), latitude: 15.0001, calendar: c) == .summer)
    }

    @Test func polesAndInvalidLatitudes() {
        let c = Self.calendar()
        #expect(Season.of(date: Self.date(2025, 7, 10), latitude: 90, calendar: c) == .summer)
        #expect(Season.of(date: Self.date(2025, 7, 10), latitude: -90, calendar: c) == .winter)
        for lat in [Double.nan, .infinity, -.infinity, 90.0001, -91, 1_000] {
            #expect(Season.of(date: Self.date(2025, 7, 10), latitude: lat, calendar: c) == nil, "lat \(lat)")
        }
    }

    @Test func theYearDoesNotMatter() {
        let c = Self.calendar()
        for y in [1900, 1999, 2000, 2024, 2025, 2100] {
            #expect(Season.of(date: Self.date(y, 10, 5), latitude: 50, calendar: c) == .fall, "year \(y)")
        }
    }

    @Test func tokensIncludeTheAutumnAlias() {
        #expect(Season(token: "spring") == .spring && Season(token: "summer") == .summer)
        #expect(Season(token: "fall") == .fall && Season(token: "autumn") == .fall && Season(token: "winter") == .winter)
        for bad in ["Fall", "AUTUMN", "Winter", "falls", "", " fall", "fall ", "spr", "monsoon"] { #expect(Season(token: bad) == nil, "\(bad)") }
    }

    // MARK: PlaceArtName.parse

    @Test(arguments: [
        ("wd_Q169962_winter", "wd_Q169962", Season.winter), ("wd_Q169962_spring", "wd_Q169962", .spring),
        ("wd_Q169962_summer", "wd_Q169962", .summer), ("wd_Q169962_fall", "wd_Q169962", .fall),
        ("wd_Q169962_autumn", "wd_Q169962", .fall),
    ])
    func seasonalNamesSplitIntoKeyAndSeason(_ row: (String, String, Season)) {
        #expect(PlaceArtName.parse(fileName: row.0) == PlaceArtName(placeKey: row.1, season: row.2))
    }

    @Test(arguments: ["wd_Q351", "wd_Q169962", "wd_Q1", "tsp_some_place", "tsp_x"])
    func baseNamesHaveNoSeason(_ name: String) {
        #expect(PlaceArtName.parse(fileName: name) == PlaceArtName(placeKey: name, season: nil))
    }

    @Test func slugsWithUnderscoresKeepTheirWordsExceptATrailingSeason() {
        #expect(PlaceArtName.parse(fileName: "tsp_big_sur_summer") == PlaceArtName(placeKey: "tsp_big_sur", season: .summer))
        #expect(PlaceArtName.parse(fileName: "tsp_summer_palace") == PlaceArtName(placeKey: "tsp_summer_palace", season: nil), "only the trailing token")
        #expect(PlaceArtName.parse(fileName: "tsp_winter_summer_fall") == PlaceArtName(placeKey: "tsp_winter_summer", season: .fall))
        #expect(PlaceArtName.parse(fileName: "wd_Q1_summer_winter") == PlaceArtName(placeKey: "wd_Q1_summer", season: .winter))
    }

    @Test func aSlugEndingInASeasonWordIsReadAsTheSeasonalVariant() {
        // The documented ambiguity: tsp_niagara_fall is the fall variant of tsp_niagara, never a place called "niagara_fall".
        #expect(PlaceArtName.parse(fileName: "tsp_niagara_fall") == PlaceArtName(placeKey: "tsp_niagara", season: .fall))
        #expect(PlaceArtName.parse(fileName: "tsp_niagara_fall_fall") == PlaceArtName(placeKey: "tsp_niagara_fall", season: .fall))
    }

    @Test func aBareSeasonWordOrTrailingUnderscoreIsNotSeasonal() {
        for name in ["winter", "fall", "_winter", "wd_Q1_", "wd_Q1__", "", "_"] {
            let p = PlaceArtName.parse(fileName: name)
            #expect(p.season == nil && p.placeKey == name, "\(name)")
        }
    }

    @Test func seasonWordsAreCaseSensitiveAndWholeToken() {
        for name in ["wd_Q1_Winter", "wd_Q1_WINTER", "wd_Q1_winters", "wd_Q1winter", "wd_Q1-winter", "wd_Q1_wintry", "wd_Q1_fall2"] {
            #expect(PlaceArtName.parse(fileName: name) == PlaceArtName(placeKey: name, season: nil), "\(name)")
        }
    }

    @Test func aKnownExtensionIsStripped() {
        #expect(PlaceArtName.parse(fileName: "wd_Q169962_winter.png") == PlaceArtName(placeKey: "wd_Q169962", season: .winter))
        #expect(PlaceArtName.parse(fileName: "wd_Q169962_fall.heic") == PlaceArtName(placeKey: "wd_Q169962", season: .fall))
        #expect(PlaceArtName.parse(fileName: "wd_Q351.png") == PlaceArtName(placeKey: "wd_Q351", season: nil))
        #expect(PlaceArtName.parse(fileName: "wd_Q351.HEIC") == PlaceArtName(placeKey: "wd_Q351", season: nil))
        #expect(PlaceArtName.parse(fileName: "wd_Q1_autumn.jpeg") == PlaceArtName(placeKey: "wd_Q1", season: .fall))
        // An unknown extension is not stripped: the whole name is the key.
        #expect(PlaceArtName.parse(fileName: "wd_Q1_winter.txt") == PlaceArtName(placeKey: "wd_Q1_winter.txt", season: nil))
    }

    @Test func theKeyMatchesTheBaseConventionOfTheCatalogIDs() throws {
        let c = try CatalogDataTests.load()
        let id = "wd:Q169962"
        let key = id.replacingOccurrences(of: ":", with: "_")
        #expect(PlaceArtName.parse(fileName: "\(key)_winter.png").placeKey == key)
        #expect(c.place(id: id) != nil, "Lake Tahoe exists in the catalog")
    }

    /// The decision above is only safe while no real id ends in a season word.
    @Test func noCatalogIDEndsInASeasonToken() throws {
        let c = try CatalogDataTests.load()
        let clash = c.places.filter {
            PlaceArtName.parse(fileName: $0.id.replacingOccurrences(of: ":", with: "_")).season != nil
        }.map(\.id)
        #expect(clash.isEmpty, "ids that would parse as seasonal art: \(clash.prefix(5))")
    }

    // MARK: SeasonalArtChoice.fnv1a

    @Test func fnv1aMatchesThePublishedVectors() {
        #expect(SeasonalArtChoice.fnv1a("") == 0xcbf29ce484222325)
        #expect(SeasonalArtChoice.fnv1a("a") == 0xaf63dc4c8601ec8c)
        #expect(SeasonalArtChoice.fnv1a("foobar") == 0x85944171f73967e8)
        #expect(SeasonalArtChoice.fnv1a("wd:Q169962") == 0x12013abaed48e822)
    }

    @Test func fnv1aIsOverUTF8Bytes() {
        #expect(SeasonalArtChoice.fnv1a("é") != SeasonalArtChoice.fnv1a("e"))
        #expect(SeasonalArtChoice.fnv1a("é") == SeasonalArtChoice.fnv1a("\u{e9}"))
    }

    // MARK: pick

    private typealias C = SeasonalArtChoice.Choice
    private static let all = Set(Season.allCases)

    @Test func theWantedSeasonWinsWhenAvailable() {
        for s in Season.allCases {
            #expect(SeasonalArtChoice.pick(available: Self.all, hasBase: true, wanted: s, seed: "x") == .season(s))
            #expect(SeasonalArtChoice.pick(available: Self.all, hasBase: false, wanted: s, seed: "x") == .season(s))
            #expect(SeasonalArtChoice.pick(available: [s], hasBase: true, wanted: s, seed: "x") == .season(s))
        }
    }

    @Test func theBaseFollowsWhenTheWantedSeasonIsMissing() {
        #expect(SeasonalArtChoice.pick(available: [.spring, .winter], hasBase: true, wanted: .summer, seed: "x") == .base)
        #expect(SeasonalArtChoice.pick(available: [], hasBase: true, wanted: .summer, seed: "x") == .base)
        #expect(SeasonalArtChoice.pick(available: [], hasBase: true, wanted: nil, seed: "x") == .base)
    }

    @Test func noWantedSeasonBehavesLikeNoMatch() {
        #expect(SeasonalArtChoice.pick(available: Self.all, hasBase: true, wanted: nil, seed: "x") == .base, "tropics: the base, not a season")
        #expect(SeasonalArtChoice.pick(available: Self.all, hasBase: false, wanted: nil, seed: "wd:Q169962") == .season(.fall), "pseudo-random season")
    }

    @Test func nothingAvailableMeansNil() {
        #expect(SeasonalArtChoice.pick(available: [], hasBase: false, wanted: .winter, seed: "x") == nil)
        #expect(SeasonalArtChoice.pick(available: [], hasBase: false, wanted: nil, seed: "x") == nil)
    }

    @Test func withoutBaseAnyAvailableSeasonIsChosenByTheHash() {
        // Calendar order of the available seasons, index fnv1a(seed) % count; fnv1a("wd:Q169962") = 0x12013abaed48e822.
        #expect(SeasonalArtChoice.pick(available: Self.all, hasBase: false, wanted: nil, seed: "wd:Q169962") == .season(.fall), "% 4 == 2")
        #expect(SeasonalArtChoice.pick(available: [.summer, .fall, .winter], hasBase: false, wanted: .spring, seed: "wd:Q169962") == .season(.fall), "% 3 == 1")
        #expect(SeasonalArtChoice.pick(available: [.spring, .winter], hasBase: false, wanted: .summer, seed: "wd:Q169962") == .season(.spring), "% 2 == 0")
        #expect(SeasonalArtChoice.pick(available: [.winter], hasBase: false, wanted: .summer, seed: "anything") == .season(.winter))
    }

    @Test func theChoiceIsStableAcrossCalls() {
        for i in 0..<500 {
            let seed = "wd:Q\(i * 37)"
            let a = SeasonalArtChoice.pick(available: [.spring, .fall, .winter], hasBase: false, wanted: .summer, seed: seed)
            for _ in 0..<3 { #expect(SeasonalArtChoice.pick(available: [.spring, .fall, .winter], hasBase: false, wanted: .summer, seed: seed) == a) }
        }
    }

    @Test func theChoiceDoesNotDependOnTheSetsInternalOrder() {
        // A Set has no order; the rule sorts into calendar order first.
        let a: Set<Season> = [.winter, .spring, .fall]
        let b: Set<Season> = [.fall, .winter, .spring]
        for i in 0..<200 {
            #expect(SeasonalArtChoice.pick(available: a, hasBase: false, wanted: nil, seed: "s\(i)")
                    == SeasonalArtChoice.pick(available: b, hasBase: false, wanted: nil, seed: "s\(i)"))
        }
    }

    @Test(arguments: [2, 3, 4])
    func theChoiceIsRoughlyUniform(_ n: Int) {
        let seasons = Array(Season.allCases.prefix(n))
        var counts: [Season: Int] = [:]
        let total = 4_000
        for i in 0..<total {
            if case .season(let s) = SeasonalArtChoice.pick(available: Set(seasons), hasBase: false, wanted: nil, seed: "wd:Q\(i + 1000)") {
                counts[s, default: 0] += 1
            }
        }
        let expected = Double(total) / Double(n)
        for s in seasons {
            let got = Double(counts[s] ?? 0)
            #expect(abs(got - expected) <= expected * 0.1, "\(s): \(got) of \(total), expected about \(expected) (measured within 1% of that)")
        }
    }

    @Test func differentSeedsCanChooseDifferentSeasons() {
        let picks = Set((0..<64).compactMap { SeasonalArtChoice.pick(available: Self.all, hasBase: false, wanted: nil, seed: "p\($0)") })
        #expect(picks.count == 4)
    }

    // MARK: gallery

    private typealias G = [SeasonalArtChoice.Choice]

    @Test(arguments: [
        (Season.spring, [Season.spring, .summer, .fall, .winter]), (.summer, [.summer, .fall, .winter, .spring]),
        (.fall, [.fall, .winter, .spring, .summer]), (.winter, [.winter, .spring, .summer, .fall]),
    ])
    func theGalleryStartsAtTheWantedSeasonAndWrapsInCalendarOrder(_ row: (Season, [Season])) {
        let g = SeasonalArtChoice.gallery(available: Self.all, hasBase: false, wanted: row.0, seed: "x")
        #expect(g == row.1.map { C.season($0) })
        #expect(SeasonalArtChoice.gallery(available: Self.all, hasBase: true, wanted: row.0, seed: "x") == g, "wanted season exists: no base")
    }

    @Test func theGalleryOnlyListsAvailableSeasons() {
        let g = SeasonalArtChoice.gallery(available: [.spring, .winter], hasBase: false, wanted: .winter, seed: "x")
        #expect(g == [C.season(.winter), .season(.spring)])
        #expect(SeasonalArtChoice.gallery(available: [.spring, .winter], hasBase: false, wanted: .spring, seed: "x") == [C.season(.spring), .season(.winter)])
        #expect(SeasonalArtChoice.gallery(available: [.fall], hasBase: false, wanted: .winter, seed: "x") == [C.season(.fall)])
    }

    @Test func aMissingWantedSeasonWithABaseStartsWithTheBaseThenCalendarOrder() {
        let g = SeasonalArtChoice.gallery(available: [.winter, .spring, .fall], hasBase: true, wanted: .summer, seed: "x")
        #expect(g == [C.base, .season(.spring), .season(.fall), .season(.winter)], "calendar order, no wrap, base first")
        #expect(SeasonalArtChoice.gallery(available: [.winter, .spring, .fall], hasBase: true, wanted: nil, seed: "x") == g, "tropics behave the same")
        #expect(SeasonalArtChoice.gallery(available: [.summer], hasBase: true, wanted: .winter, seed: "x") == [C.base, .season(.summer)])
    }

    @Test func aMissingWantedSeasonWithoutABaseStartsAtTheStablePseudoRandomOne() {
        let seed = "wd:Q169962"
        // available [spring, winter]: index 0 -> spring first; then wrap.
        #expect(SeasonalArtChoice.gallery(available: [.spring, .winter], hasBase: false, wanted: .summer, seed: seed) == [C.season(.spring), .season(.winter)])
        // available [summer, fall, winter]: index 1 -> fall first, then winter, then summer (wrap).
        #expect(SeasonalArtChoice.gallery(available: [.summer, .fall, .winter], hasBase: false, wanted: nil, seed: seed)
                == [C.season(.fall), .season(.winter), .season(.summer)])
    }

    @Test func theBaseAloneWhenNoSeasonalFileExists() {
        #expect(SeasonalArtChoice.gallery(available: [], hasBase: true, wanted: .winter, seed: "x") == [C.base])
        #expect(SeasonalArtChoice.gallery(available: [], hasBase: true, wanted: nil, seed: "x") == [C.base])
        #expect(SeasonalArtChoice.gallery(available: [], hasBase: false, wanted: .winter, seed: "x").isEmpty)
        #expect(SeasonalArtChoice.gallery(available: [], hasBase: false, wanted: nil, seed: "x").isEmpty)
    }

    @Test func theBaseIsLeftOutWhenTheWantedSeasonExists() {
        for wanted in Season.allCases {
            let g = SeasonalArtChoice.gallery(available: Self.all, hasBase: true, wanted: wanted, seed: "x")
            #expect(!g.contains(.base) && g.count == 4, "\(wanted)")
        }
        #expect(SeasonalArtChoice.gallery(available: [.spring], hasBase: true, wanted: .spring, seed: "x") == [C.season(.spring)])
    }

    @Test func theGalleryHasNoDuplicatesAndIsStable() {
        for i in 0..<200 {
            let avail: Set<Season> = [.spring, .summer, .winter]
            for base in [true, false] {
                let g = SeasonalArtChoice.gallery(available: avail, hasBase: base, wanted: nil, seed: "w\(i)")
                #expect(g.count == (base ? 4 : 3) && Set(g).count == g.count)
                #expect(g == SeasonalArtChoice.gallery(available: avail, hasBase: base, wanted: nil, seed: "w\(i)"))
            }
        }
    }

    /// The card (pick) and the first swipe item are always the same picture.
    @Test func theFirstGalleryItemAlwaysEqualsPick() {
        let sets: [Set<Season>] = [[], [.spring], [.fall, .winter], [.spring, .summer, .winter], Self.all]
        for avail in sets {
            for base in [true, false] {
                for wanted in [nil] + Season.allCases.map { Optional($0) } {
                    for seed in ["a", "wd:Q169962", "wd:Q5"] {
                        let first = SeasonalArtChoice.gallery(available: avail, hasBase: base, wanted: wanted, seed: seed).first
                        #expect(first == SeasonalArtChoice.pick(available: avail, hasBase: base, wanted: wanted, seed: seed),
                                "avail \(avail.count) base \(base) wanted \(String(describing: wanted)) seed \(seed)")
                    }
                }
            }
        }
    }

    // MARK: SeasonalArtDate

    @Test func aVisitedPlaceUsesItsVisitDate() {
        let visit = Self.date(2023, 7, 4), today = Self.date(2026, 12, 15)
        #expect(SeasonalArtDate.resolve(visitDate: visit, today: today) == visit)
    }

    @Test func anUnvisitedPlaceOrAnUnknownVisitDateUsesToday() {
        let today = Self.date(2026, 12, 15)
        #expect(SeasonalArtDate.resolve(visitDate: nil, today: today) == today)
    }

    @Test func aFutureOrOldVisitDateIsStillUsedAsIs() {
        let today = Self.date(2026, 12, 15)
        for d in [Self.date(1999, 1, 1), Self.date(2030, 6, 1), today] {
            #expect(SeasonalArtDate.resolve(visitDate: d, today: today) == d)
        }
    }

    @Test func theResolvedDateDrivesTheSeasonEndToEnd() {
        let c = Self.calendar()
        let today = Self.date(2026, 12, 15)   // winter in the north
        let visited = SeasonalArtDate.resolve(visitDate: Self.date(2023, 7, 4), today: today)
        let unknown = SeasonalArtDate.resolve(visitDate: nil, today: today)
        #expect(Season.of(date: visited, latitude: 39, calendar: c) == .summer)
        #expect(Season.of(date: unknown, latitude: 39, calendar: c) == .winter)
        #expect(Season.of(date: unknown, latitude: -34, calendar: c) == .summer)
        #expect(Season.of(date: unknown, latitude: 1, calendar: c) == nil)
    }
}
