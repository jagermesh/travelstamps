import Testing
import Foundation
@testable import RoampassCore

/// Release years after the film titles ("Game of Thrones (2011)"). The years are display data only: search and ranking never see them.
///
/// Core API to implement (all additive; old catalogs and old callers decode and compile unchanged):
///  - Catalog key `filmYears: [Int]` on a place, aligned with `films` (same length, 0 = unknown, omitted by the encoder unless one year is known).
///  - `Place.filmYears: [Int]`: ALWAYS the same length as `Place.films`; 0 = unknown. `Place.init(..., films: [String] = [], filmYears: [Int] = [])`
///    (last parameter). A `filmYears` of the wrong length (init or JSON) means all unknown (never a partial or shifted match).
///  - `Place.cleanFilms` drops blank titles together with their years (alignment kept). Titles dropped at decode because they were not
///    strings (e.g. a number in the `films` array) drop their years too: the length check is against the RAW `films` array.
///  - Lenient decoding of `filmYears`: missing, null, not an array or wrong length: all 0; an element that is not an integer (string, null,
///    float, bool) or is negative: that one year is 0; never a throw. Years are NOT range-filtered at decode (display filters, see below).
///  - Encoding: `filmYears` is written only when at least one year is > 0 (then the full aligned array, zeros included).
///  - `FilmTitle.year: Int?` (details): `FilmTitle(title:qid:imdb:year:)` with `year: Int? = nil` last. Decoded leniently (missing, null,
///    string, float, negative or 0: nil); encoded only when non-nil; `imdbURL` unchanged.
///  - Display (plain Swift, no UI): `enum FilmLabel { static var currentYear: Int; static func text(title: String, year: Int?, currentYear: Int = FilmLabel.currentYear) -> String }`
///    "Title (2011)" when `year` is within 1888...currentYear + 2, otherwise (nil, 0, out of range) the trimmed title unchanged. A title that
///    already ends with "(yyyy)" (four digits in parentheses, optional trailing space) gets no second year.
///    Conveniences: `FilmTitle.displayText(currentYear:)` and `Place.filmLabels(currentYear:) -> [String]` (titles in order, each through `FilmLabel.text`).
struct FilmYearsTests {
    private static func place(_ id: String, films: String, years: String? = nil, name: String? = nil) -> String {
        let y = years.map { ",\"filmYears\":\($0)" } ?? ""
        return """
        {"id":"\(id)","name":"\(name ?? "Name \(id)")","countryCodes":["US"],"kind":"landmark","subtype":"x","biome":"city","latitude":10,"longitude":20,\
        "pop":10,"rps_featured":true,"interests":["filmLocations"],"films":\(films)\(y)}
        """
    }

    private static func decoded(_ json: String) throws -> Place { try JSONDecoder().decode(Place.self, from: Data(json.utf8)) }

    private static func catalog(_ rows: [String]) throws -> Catalog {
        try TestFixtures.catalog(places: rows, profiles: ["US", "GB"].map {
            "{\"countryCode\":\"\($0)\",\"name\":\"\($0)\",\"regionalLabel\":\"Parks\",\"hasNationalParks\":true}"
        })
    }

    // MARK: Place.filmYears

    @Test func yearsAlignWithTheTitles() throws {
        let p = try Self.decoded(Self.place("a", films: #"["Gladiator","Skyfall","Spectre"]"#, years: "[2000,2012,0]"))
        #expect(p.films == ["Gladiator", "Skyfall", "Spectre"] && p.filmYears == [2000, 2012, 0])
    }

    @Test func noKeyMeansAllUnknownWithTheSameLength() throws {
        let p = try Self.decoded(Self.place("a", films: #"["Gladiator","Skyfall"]"#))
        #expect(p.filmYears == [0, 0] && p.filmYears.count == p.films.count)
        let none = try Self.decoded(Self.place("b", films: "[]"))
        #expect(none.films.isEmpty && none.filmYears.isEmpty)
        let noFilms = try Self.decoded(#"{"id":"c","name":"C","countryCodes":["US"],"kind":"landmark","subtype":"x","biome":"city","latitude":1,"longitude":2}"#)
        #expect(noFilms.filmYears.isEmpty, "a place without films has no years")
    }

    @Test func aWrongLengthMeansAllUnknownNeverMisaligned() throws {
        for years in ["[2000]", "[2000,2012,2013]", "[]", "null", "\"2000\"", "{\"a\":1}", "5"] {
            let p = try Self.decoded(Self.place("a", films: #"["Gladiator","Skyfall"]"#, years: years))
            #expect(p.filmYears == [0, 0], "filmYears \(years): \(p.filmYears)")
        }
    }

    @Test func badElementsBecomeUnknownTheRestSurvive() throws {
        let p = try Self.decoded(Self.place("a", films: #"["A","B","C","D","E"]"#, years: #"[2000,"x",null,2011.5,-4]"#))
        #expect(p.filmYears == [2000, 0, 0, 0, 0], "\(p.filmYears)")
        let q = try Self.decoded(Self.place("b", films: #"["A","B","C"]"#, years: "[true,1999,2000]"))
        #expect(q.filmYears == [0, 1999, 2000])
    }

    @Test func blankTitlesAreDroppedTogetherWithTheirYears() throws {
        let p = try Self.decoded(Self.place("a", films: #"["A","  ","B",""," C "]"#, years: "[1990,1991,1992,1993,1994]"))
        #expect(p.films == ["A", "B", "C"] && p.filmYears == [1990, 1992, 1994])
        let q = try Self.decoded(Self.place("b", films: #"["A",5,"B",null]"#, years: "[2001,2002,2003,2004]"))
        #expect(q.films == ["A", "B"] && q.filmYears == [2001, 2003], "non-string titles drop their years too: \(q.films) \(q.filmYears)")
    }

    @Test func theInitializerKeepsTheSameRules() {
        let p = Place(id: "a", name: "A", countryCodes: ["US"], kind: .landmark, subtype: "x", biome: .city, latitude: 1, longitude: 2,
                      films: ["A", " ", "B"], filmYears: [1990, 1991, 1992])
        #expect(p.films == ["A", "B"] && p.filmYears == [1990, 1992])
        let short = Place(id: "b", name: "B", countryCodes: ["US"], kind: .landmark, subtype: "x", biome: .city, latitude: 1, longitude: 2,
                          films: ["A", "B"], filmYears: [1990])
        #expect(short.filmYears == [0, 0])
        let old = Place(id: "c", name: "C", countryCodes: ["US"], kind: .landmark, subtype: "x", biome: .city, latitude: 1, longitude: 2, films: ["A"])
        #expect(old.filmYears == [0], "existing callers keep working")
    }

    @Test func theEncoderWritesYearsOnlyWhenOneIsKnown() throws {
        func keys(_ p: Place) throws -> [String: Any] {
            try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(p)) as? [String: Any])
        }
        let with = try Self.decoded(Self.place("a", films: #"["A","B"]"#, years: "[0,2001]"))
        #expect((try keys(with)["filmYears"] as? [Int]) == [0, 2001])
        let without = try Self.decoded(Self.place("b", films: #"["A","B"]"#))
        #expect(try keys(without)["filmYears"] == nil && keys(without)["films"] != nil)
        let zeros = try Self.decoded(Self.place("c", films: #"["A"]"#, years: "[0]"))
        #expect(try keys(zeros)["filmYears"] == nil, "all unknown: omitted")
        let round = try Self.decoded(String(decoding: JSONEncoder().encode(with), as: UTF8.self))
        #expect(round.films == with.films && round.filmYears == with.filmYears)
    }

    // MARK: FilmTitle.year (details)

    @Test func theDetailsFilmTitleDecodesItsYearLeniently() throws {
        func title(_ json: String) throws -> FilmTitle { try JSONDecoder().decode(FilmTitle.self, from: Data(json.utf8)) }
        #expect(try title(#"{"title":"Gladiator","year":2000}"#).year == 2000)
        for bad in [#"{"title":"G"}"#, #"{"title":"G","year":null}"#, #"{"title":"G","year":"2000"}"#, #"{"title":"G","year":2000.5}"#,
                    #"{"title":"G","year":-5}"#, #"{"title":"G","year":0}"#, #"{"title":"G","year":[1]}"#] {
            let t = try title(bad)
            #expect(t.title == "G" && t.year == nil, "\(bad)")
        }
        let t = FilmTitle(title: "G", qid: "Q1", imdb: "tt0172495", year: 2000)
        #expect(t.imdbURL?.absoluteString == "https://www.imdb.com/title/tt0172495/")
        #expect(FilmTitle(title: "G").year == nil)
        let enc = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(t)) as? [String: Any])
        #expect(enc["year"] as? Int == 2000)
        let plain = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(FilmTitle(title: "G"))) as? [String: Any])
        #expect(plain["year"] == nil, "encoded only when present")
    }

    // MARK: Display text

    @Test func aKnownYearFollowsTheTitleInParentheses() {
        #expect(FilmLabel.text(title: "Game of Thrones", year: 2011, currentYear: 2026) == "Game of Thrones (2011)")
        #expect(FilmLabel.text(title: "  Gladiator ", year: 2000, currentYear: 2026) == "Gladiator (2000)", "trimmed")
        #expect(FilmLabel.text(title: "Mission: Impossible", year: 1996, currentYear: 2026) == "Mission: Impossible (1996)")
    }

    @Test func unknownOrImplausibleYearsLeaveTheTitleAlone() {
        for y in [nil, 0, -2011, 1887, 1, 99, 2029, 10_000, Int.max] as [Int?] {
            #expect(FilmLabel.text(title: "Skyfall", year: y, currentYear: 2026) == "Skyfall", "year \(String(describing: y))")
        }
    }

    @Test func theRangeIs1888ToCurrentYearPlusTwo() {
        #expect(FilmLabel.text(title: "T", year: 1888, currentYear: 2026) == "T (1888)")
        #expect(FilmLabel.text(title: "T", year: 1887, currentYear: 2026) == "T")
        #expect(FilmLabel.text(title: "T", year: 2028, currentYear: 2026) == "T (2028)")
        #expect(FilmLabel.text(title: "T", year: 2029, currentYear: 2026) == "T")
        #expect(FilmLabel.text(title: "T", year: 2030, currentYear: 2028) == "T (2030)", "the bound follows the current year")
    }

    @Test func aTitleThatAlreadyEndsWithAYearGetsNoSecondOne() {
        #expect(FilmLabel.text(title: "Dune (2021)", year: 2021, currentYear: 2026) == "Dune (2021)")
        #expect(FilmLabel.text(title: "Dune (1984)", year: 2021, currentYear: 2026) == "Dune (1984)", "the title's own year wins")
        #expect(FilmLabel.text(title: "Dune (2021) ", year: 2021, currentYear: 2026) == "Dune (2021)")
        #expect(FilmLabel.text(title: "2012 (2009)", year: 2009, currentYear: 2026) == "2012 (2009)")
        #expect(FilmLabel.text(title: "2012", year: 2009, currentYear: 2026) == "2012 (2009)", "a year-like title gets its release year")
        #expect(FilmLabel.text(title: "Dune (Part Two)", year: 2024, currentYear: 2026) == "Dune (Part Two) (2024)", "only a four-digit group counts")
        #expect(FilmLabel.text(title: "Blade (II) 2", year: 2002, currentYear: 2026) == "Blade (II) 2 (2002)")
    }

    @Test func theConveniencesGoThroughTheSameRule() throws {
        #expect(FilmTitle(title: "Gladiator", year: 2000).displayText(currentYear: 2026) == "Gladiator (2000)")
        #expect(FilmTitle(title: "Gladiator").displayText(currentYear: 2026) == "Gladiator")
        let p = try Self.decoded(Self.place("a", films: #"["Gladiator","Skyfall","Dune (2021)"]"#, years: "[2000,0,2021]"))
        #expect(p.filmLabels(currentYear: 2026) == ["Gladiator (2000)", "Skyfall", "Dune (2021)"])
        #expect(FilmLabel.currentYear == Calendar(identifier: .gregorian).component(.year, from: Date()), "default: this year")
    }

    // MARK: Search and ranking do not change

    @Test func searchDoesNotSeeTheYears() throws {
        let years = #"[2011,2000,1962]"#
        let films = #"["Game of Thrones","Gladiator","Lawrence of Arabia"]"#
        let withYears = try Self.catalog([Self.place("a", films: films, years: years, name: "Alpha"), Self.place("b", films: #"["Skyfall"]"#, years: "[2012]", name: "Beta")])
        let without = try Self.catalog([Self.place("a", films: films, name: "Alpha"), Self.place("b", films: #"["Skyfall"]"#, name: "Beta")])
        func ids(_ c: Catalog, _ q: String) -> [String] { c.places(in: .global, homeCountry: "US", kind: nil, query: q, enabled: Enabled.of([.filmLocations])).map(\.id) }
        for q in ["2011", "2000", "1962", "2012", "(2011)", "game 2011", "20", "19", "62"] {
            #expect(ids(withYears, q).isEmpty, "'\(q)' must not match by film year: \(ids(withYears, q))")
            #expect(ids(withYears, q) == ids(without, q), "'\(q)'")
        }
        for q in ["game of thrones", "gladiator", "lawrence", "arabia", "sky", "alpha", "beta", "a", ""] {
            #expect(ids(withYears, q) == ids(without, q), "film or name search '\(q)' is identical with and without years")
        }
        #expect(ids(withYears, "gladiator") == ["a"])
    }

    @Test func aYearInAFilmTitleItselfStillSearchesAsTitleText() throws {
        let c = try Self.catalog([Self.place("a", films: #"["2012","Dune (2021)"]"#, years: "[2009,2021]", name: "Alpha")])
        func ids(_ q: String) -> [String] { c.places(in: .global, homeCountry: "US", kind: nil, query: q, enabled: Enabled.of([.filmLocations])).map(\.id) }
        #expect(ids("2012") == ["a"], "a title that is a number is searchable as before")
        #expect(ids("2009").isEmpty, "its release year is not")
    }

    // MARK: Real data (red until the catalog developer reports done)

    @Test func realYearsAreAlignedAndInRange() throws {
        let c = try CatalogDataTests.load()
        let year = Calendar(identifier: .gregorian).component(.year, from: Date())
        let places = c.places.filter { !$0.films.isEmpty && !$0.retired }
        try #require(places.count >= 330)
        var misaligned: [String] = [], outOfRange: [String] = []
        var titles = 0, known = 0
        for p in places {
            if p.filmYears.count != p.films.count { misaligned.append(p.id) }
            for (t, y) in zip(p.films, p.filmYears) {
                titles += 1
                if y > 0 { known += 1 }
                if y != 0 && !(1888...(year + 2)).contains(y) { outOfRange.append("\(p.id) \(t) \(y)") }
            }
        }
        #expect(misaligned.isEmpty, "filmYears length differs from films: \(misaligned.prefix(3))")
        #expect(outOfRange.isEmpty, "years outside 1888...\(year + 2): \(outOfRange.prefix(5))")
        #expect(places.count == 344, "film places: \(places.count)")
        #expect(titles == 452, "film titles: \(titles)")   // 453 until the misleading Harry Potter series entry on Windsor Great Park was removed
        #expect(known == titles, "titles with a year: \(known) of \(titles) (every title has one)")
        #expect(c.places.filter { $0.films.isEmpty }.allSatisfy { $0.filmYears.isEmpty })
    }

    @Test func realWellKnownTitlesHaveTheirReleaseYear() throws {
        let c = try CatalogDataTests.load()
        var found: [String: Set<Int>] = [:]
        for p in c.places where !p.retired { for (t, y) in zip(p.films, p.filmYears) { found[t, default: []].insert(y) } }
        for (title, year) in [("Game of Thrones", 2011), ("Star Wars", 1977), ("Skyfall", 2012), ("Dune", 2021), ("Midnight in Paris", 2011)] {
            #expect(found[title] == [year], "\(title): years \(found[title] ?? [])")
        }
        let versailles = try #require(c.place(id: "wd:Q2946"), "Palace of Versailles")
        #expect(zip(versailles.films, versailles.filmYears).map { "\($0) \($1)" } == ["Midnight in Paris 2011", "Emily in Paris 2020", "Marie Antoinette 2006"], "\(versailles.films) \(versailles.filmYears)")
        #expect(FilmLabel.text(title: "Game of Thrones", year: 2011, currentYear: 2026) == "Game of Thrones (2011)")
    }

    @Test func realDetailsYearsAgreeWithTheCatalog() throws {
        let c = try CatalogDataTests.load()
        var diffs: [String] = []
        var withYear = 0, matched = 0
        try DetailsDataTests.records().forEach { id, d in
            guard let list = d.filmTitles, let p = c.place(id: id) else { return }
            for t in list {
                guard let y = t.year else { continue }
                withYear += 1
                if !(1888...(Calendar(identifier: .gregorian).component(.year, from: Date()) + 2)).contains(y) { diffs.append("\(id) \(t.title) \(y) out of range") }
                if let i = p.films.firstIndex(of: t.title) {
                    matched += 1
                    if p.filmYears[i] != y { diffs.append("\(id) \(t.title): details \(y), catalog \(p.filmYears[i])") }
                }
            }
        }
        #expect(diffs.isEmpty, "details and catalog disagree: \(diffs.prefix(5))")
        #expect(withYear == 452 && matched == 452, "details titles with a year: \(withYear), matched to a catalog film: \(matched)")   // every film title has both
    }
}
