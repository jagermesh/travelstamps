import Testing
import Foundation
@testable import RoampassCore

/// New interest / group `filmLocations` (UI title "Film locations"; Settings text "Places where well-known films and series were
/// shot" lives in the UI layer). One catalog place per location; a place may be a location of several films, marking it visited is by
/// place id, so one visit counts for every film and for every other interest the place carries (landmark + filmLocations).
///
/// Core API assumed (none exists yet, these tests are expected RED / not compiling until it does):
///  - `Category.filmLocations` and `Category.filmLocations`, raw value "filmLocations", declared right after `unesco` and BEFORE
///    `regionalCities` (so `CategorySets.stored` 19, `awardInterests` 18, `Category.allCases` 24, `curiosityGroups` 23, Curiosity
///    needs 23 groups). It is an award interest with the usual series `interest.filmLocations.1/.5/.10/.../.all`.
///  - Not featured-gated: like every interest it shows a place whenever the interest is enabled, featured or not; default OFF
///    (not in `AppSettings.defaultGroups`, a Store type, so only `Category.ordered(Enabled.of())` is checked here).
///  - `Place.films: [String]`: optional catalog key `films` (plain titles, popularity order, up to 6). Absent, null or not an array
///    of strings = `[]`; blank titles are dropped. Encoded only when non-empty.
///  - Search (`Catalog.places(in:...query:...)`) also matches film titles: case/diacritic-insensitive, prefix of the title or prefix
///    of a later word (same tier rules as the name, "inside a word" is not specified for films). A place matched only by a film title
///    ranks AFTER every place matched by name or region (new last tier), then popularity descending, folded name, id. A place that
///    matches by name and by film is listed once, at its name tier. Scope rules (home/global, countryOnly/RU hiding) apply to film
///    hits exactly as to name hits. Film titles are indexed once at catalog build (no per-query work on films).
struct FilmLocationsTests {
    typealias I = InterestFixture
    typealias A = AwardFixture
    typealias X = AwardsExtendedTests

    private static func place(_ id: String, _ name: String? = nil, _ codes: [String] = ["US"], films: [String]? = nil,
                              filmsRaw: String? = nil, subtype: String = "x", interests: [String] = ["filmLocations"],
                              feat: Bool = true, pop: Int = 10, countryOnly: Bool = false) -> String {
        let cc = codes.map { "\"\($0)\"" }.joined(separator: ",")
        let ints = interests.isEmpty ? "" : ",\"interests\":[\(interests.map { "\"\($0)\"" }.joined(separator: ","))]"
        var f = ""
        if let films { f = ",\"films\":[\(films.map { "\"\($0)\"" }.joined(separator: ","))]" }
        if let filmsRaw { f = ",\"films\":\(filmsRaw)" }
        return """
        {"id":"\(id)","name":"\(name ?? "Name \(id)")","countryCodes":[\(cc)],"kind":"landmark","subtype":"\(subtype)",\
        "biome":"city","latitude":10,"longitude":20,"pop":\(pop),"rps_featured":\(feat)\(ints)\(f)\(countryOnly ? ",\"countryOnly\":true" : "")}
        """
    }

    private func catalog(_ rows: [String]) throws -> Catalog {
        try TestFixtures.catalog(places: rows, profiles: ["US", "GB", "RU", "SA"].map {
            "{\"countryCode\":\"\($0)\",\"name\":\"\($0)\",\"regionalLabel\":\"Parks\",\"hasNationalParks\":true}"
        })
    }

    private func find(_ c: Catalog, _ q: String, _ scope: Scope = .global, _ home: String = "US",
                      interests: Set<Category> = [.filmLocations]) -> [String] {
        c.places(in: scope, homeCountry: home, kind: nil, query: q, featuredOnly: true, enabled: Enabled.of(interests)).map(\.id)
    }

    // MARK: The group exists

    @Test func filmLocationsSitsAfterUnescoAndBeforeRegionalCities() {
        #expect(Category.filmLocations.rawValue == "filmLocations" && Category.filmLocations.rawValue == "filmLocations")
        #expect(!Category.filmLocations.isKindDerived)
        let all = CategorySets.stored
        #expect(all.count == 19 && all[all.count - 3] == .unesco && all[all.count - 2] == .filmLocations && all.last == .regionalCities)
        let groups = Category.allCases
        #expect(groups.count == 24 && groups[groups.count - 3] == .unesco && groups[groups.count - 2] == .filmLocations && groups.last == .regionalCities)
        #expect(CategorySets.award18.count == 18 && CategorySets.award18.last == .filmLocations)
        #expect(Category.awarded.count == 23 && Category.awarded.last == .filmLocations)
    }

    @Test func theGroupAppearsOnlyWhileTheInterestIsEnabled() {
        #expect(!Category.ordered(Enabled.of([])).contains(.filmLocations))
        #expect(!Category.ordered(Enabled.of([.cities])).contains(.filmLocations), "off by default: the default set is only cities")
        #expect(Category.ordered(Enabled.of([.filmLocations, .regionalCities])) == Category.kindDerived + [.filmLocations, .regionalCities])
        #expect(Category.ordered(Enabled.of([.unesco, .filmLocations])) == Category.kindDerived + [.unesco, .filmLocations])
    }

    @Test func aTaggedPlaceIsHiddenWhenOffAndShownWhenOnWhateverItsFeaturedFlag() throws {
        let c = try catalog([Self.place("f1", feat: false), Self.place("f2", feat: true), Self.place("base", interests: [])])
        let f1 = try #require(c.place(id: "f1")), f2 = try #require(c.place(id: "f2"))
        #expect(f1.interests == [.filmLocations])
        #expect(f1.categories(in: Enabled.of([], hidden: [])) == [.landmarks], "not featured: still in its kind category")
        #expect(!f1.isShown(in: []) && !f1.isShown(in: [.nationalParks]))
        #expect(f1.isShown(in: Enabled.of([.filmLocations], hidden: Set(Category.kindDerived))))
        #expect(f1.categories(in: Enabled.of([.filmLocations], hidden: [])) == [.landmarks, .filmLocations])
        #expect(f2.categories(in: Enabled.of([], hidden: [])) == [.landmarks], "featured: keeps its base group while off")
        #expect(f2.categories(in: Enabled.of([.filmLocations], hidden: [])) == [.landmarks, .filmLocations])
        let group = c.places(in: .global, homeCountry: "US", group: .filmLocations, query: "", featuredOnly: true, enabled: Enabled.of([.filmLocations]))
        #expect(Set(I.ids(group)) == ["f2"], "featured-only: the not featured place stays out")
        let all = c.places(in: .global, homeCountry: "US", group: .filmLocations, query: "", featuredOnly: false, enabled: Enabled.of([.filmLocations]))
        #expect(Set(I.ids(all)) == ["f1", "f2"])
        #expect(c.places(in: .global, homeCountry: "US", group: .filmLocations, query: "", featuredOnly: true, enabled: Enabled.of([])).isEmpty)
        #expect(c.groups(in: .global, homeCountry: "US").contains(.landmark))
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .filmLocations, enabled: Enabled.of([.filmLocations])) >= 1)
    }

    // MARK: Place.films

    @Test func filmsDecodeInOrderAndAbsentMeansEmpty() throws {
        let c = try catalog([Self.place("a", films: ["Skyfall", "Mission: Impossible", "Spectre"]), Self.place("b")])
        #expect(c.place(id: "a")?.films == ["Skyfall", "Mission: Impossible", "Spectre"])
        #expect(c.place(id: "b")?.films == [])
    }

    @Test(arguments: ["null", "\"Skyfall\"", "7", "{}"])
    func malformedFilmsAreTreatedAsAbsent(_ raw: String) throws {
        let c = try catalog([Self.place("a", filmsRaw: raw)])
        #expect(c.place(id: "a")?.films == [], "\(raw)")
    }

    @Test func blankAndNonStringEntriesAreDropped() throws {
        let c = try catalog([Self.place("a", filmsRaw: "[\"Skyfall\",\"  \",\"\",3,null,\"Spectre\"]")])
        #expect(c.place(id: "a")?.films == ["Skyfall", "Spectre"])
    }

    @Test func filmsRoundTripAndAreOnlyEncodedWhenPresent() throws {
        let c = try catalog([Self.place("a", films: ["Amélie", "Skyfall"]), Self.place("b")])
        let a = try #require(c.place(id: "a")), b = try #require(c.place(id: "b"))
        let back = try JSONDecoder().decode(Place.self, from: JSONEncoder().encode(a))
        #expect(back.films == ["Amélie", "Skyfall"])
        let off = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(b)) as? [String: Any])
        #expect(off["films"] == nil)
    }

    // MARK: Search

    @Test func aFilmTitleFindsThePlaceCaseAndDiacriticInsensitively() throws {
        let c = try catalog([Self.place("a", "Vauxhall Cross", films: ["Skyfall", "Mission: Impossible"]),
                             Self.place("b", "Gare du Nord", ["US"], films: ["Amélie"]), Self.place("c", "Elsewhere")])
        for q in ["skyf", "SKYFALL", "Sky", "mission", "impossible", "Mission: Imp"] { #expect(find(c, q) == ["a"], "query \(q)") }
        #expect(find(c, "amelie") == ["b"] && find(c, "AMÉLIE") == ["b"] && find(c, "amé") == ["b"])
        #expect(find(c, "skyfall zzz").isEmpty)
        #expect(find(c, "falls").isEmpty || find(c, "falls") == ["a"], "inside a word is unspecified for films")
    }

    @Test func eachFilmTitleIsSearchableSeparately() throws {
        let c = try catalog([Self.place("a", "Vauxhall Cross", films: ["Skyfall", "Mission: Impossible", "Spectre"])])
        for q in ["sky", "mission", "spec"] { #expect(find(c, q) == ["a"], "\(q)") }
    }

    @Test func aLaterWordOfAFilmTitleMatches() throws {
        let c = try catalog([Self.place("a", "Vauxhall Cross", films: ["The Dark Knight"])])
        #expect(find(c, "dark") == ["a"] && find(c, "knig") == ["a"] && find(c, "the dark") == ["a"])
    }

    @Test func aNameMatchRanksAboveAFilmOnlyMatch() throws {
        let c = try catalog([
            Self.place("film", "Zeta Bridge", films: ["Gotham Nights"], pop: 100),
            Self.place("name", "Gotham Square", pop: 1),
            Self.place("later", "Old Gotham Quay", pop: 2),
            Self.place("inside", "Nottingham Gotham", pop: 3),
        ])
        let r = find(c, "gotham")
        #expect(r.last == "film", "a place matched only by a film title comes last, however popular: \(r)")
        #expect(Set(r) == ["film", "name", "later", "inside"])
        #expect(r.first == "name", "name prefix is still tier one")
    }

    @Test func filmOnlyMatchesAreOrderedByPopularityThenNameThenID() throws {
        let c = try catalog([
            Self.place("a", "Bravo", films: ["Heat"], pop: 5), Self.place("b", "Alpha", films: ["Heat"], pop: 5),
            Self.place("c", "Charlie", films: ["Heat"], pop: 50), Self.place("d", "Alpha", films: ["Heat"], pop: 5),
        ])
        #expect(find(c, "heat") == ["c", "b", "d", "a"] || find(c, "heat") == ["c", "d", "b", "a"], "pop 50, then Alpha (b, d by id), then Bravo")
        #expect(find(c, "heat") == ["c", "b", "d", "a"], "equal name: id ascending")
    }

    @Test func aPlaceMatchingByNameAndByFilmIsListedOnce() throws {
        let c = try catalog([Self.place("a", "Skyfall Lodge", films: ["Skyfall", "Skyfall 2"]), Self.place("b", "Other", films: ["Skyfall"])])
        let r = find(c, "skyfall")
        #expect(r == ["a", "b"], "a once, at its name tier, before the film-only b: \(r)")
    }

    @Test func aFilmMatchStaysBehindARegionOnlyMatchToo() throws {
        let c = try catalog([
            Self.place("film", "Zeta", films: ["Oxford Murders"], pop: 99),
            "{\"id\":\"reg\",\"name\":\"Plain\",\"countryCodes\":[\"US\"],\"kind\":\"landmark\",\"subtype\":\"x\",\"biome\":\"city\","
                + "\"latitude\":10,\"longitude\":20,\"pop\":1,\"rps_featured\":true,\"region\":\"Oxford\",\"interests\":[\"filmLocations\"]}",
        ])
        #expect(find(c, "oxford") == ["reg", "film"])
    }

    @Test func filmSearchObeysTheInterestAndFeaturedRules() throws {
        let c = try catalog([Self.place("nf", films: ["Heat"], feat: false), Self.place("f", films: ["Heat"], feat: true)])
        #expect(find(c, "heat", interests: []) == ["f"], "off: only the featured place is listed")
        #expect(Set(find(c, "heat", interests: [.filmLocations])) == ["f"], "featured-only needs the featured flag as well")
        #expect(Set(c.places(in: .global, homeCountry: "US", kind: nil, query: "heat", featuredOnly: false, enabled: Enabled.of([])).map(\.id)) == ["nf", "f"])
    }

    @Test func filmSearchFollowsTheScopeRules() throws {
        let c = try catalog([
            Self.place("us", "Alpha", ["US"], films: ["Heat"]), Self.place("gb", "Bravo", ["GB"], films: ["Heat"]),
            Self.place("ru", "Charlie", ["RU"], films: ["Heat"]), Self.place("mix", "Delta", ["GB", "RU"], films: ["Heat"]),
            Self.place("sa", "Echo", ["SA"], films: ["Heat"], countryOnly: true), Self.place("sa2", "Foxtrot", ["SA"], films: ["Heat"]),
        ])
        #expect(Set(find(c, "heat")) == ["us", "gb", "sa2"], "Global hides RU and countryOnly places also by film title")
        #expect(Set(find(c, "heat", .home, "GB")) == ["gb", "mix"])
        #expect(Set(find(c, "heat", .home, "RU")) == ["ru", "mix"])
        #expect(Set(find(c, "heat", .home, "SA")) == ["sa", "sa2"])
        #expect(Set(find(c, "heat", .home, "US")) == ["us"])
    }

    @Test func filmsAreSearchableInTheGroupListsToo() throws {
        let c = try catalog([Self.place("a", "Vauxhall Cross", films: ["Skyfall"]), Self.place("b", "Other", interests: [])])
        let r = c.places(in: .global, homeCountry: "US", group: .filmLocations, query: "skyfall", enabled: Enabled.of([.filmLocations]))
        #expect(I.ids(r) == ["a"])
        let landmarks = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "skyfall", enabled: Enabled.of([.filmLocations]))
        #expect(I.ids(landmarks) == ["a"], "the landmark base group finds it by film title as well")
    }

    @Test func aFilmQueryOnAnEmptyFilmCatalogChangesNothing() throws {
        let c = try catalog([Self.place("a", "Skyfall Lodge"), Self.place("b", "Other")])
        #expect(find(c, "skyfall") == ["a"] && find(c, "zzz").isEmpty)
        #expect(find(c, "").count == 2)
    }

    // MARK: Awards and progress

    private func films(_ n: Int, extra: [String] = []) throws -> Catalog {
        try catalog((1...n).map { Self.place(String(format: "fl%03d", $0), films: ["Film \($0)"], feat: true) } + extra)
    }
    private func visits(_ n: Int) -> [Visit] { (1...n).map { A.visit(String(format: "fl%03d", $0), day: Double($0)) } }

    @Test func filmLocationsHaveTheSameLadderAsTheOtherInterests() throws {
        let c = try films(12)
        let s = try X.interest(Awards.compute(visits: visits(10), catalog: c, homeCountry: "US"), .filmLocations)
        #expect(s.earned.map(\.id) == ["interest.filmLocations.1", "interest.filmLocations.5", "interest.filmLocations.10"])
        #expect(s.next?.id == "interest.filmLocations.all" && s.next?.progress == Award.Progress(current: 10, target: 12))
        let done = try X.interest(Awards.compute(visits: visits(12), catalog: c, homeCountry: "US"), .filmLocations)
        #expect(done.earned.last?.id == "interest.filmLocations.all" && done.earned.last?.earnedAt == A.date(12))
    }

    @Test func theSeriesListContainsFilmLocationsInInterestOrder() throws {
        let r = Awards.compute(visits: visits(3), catalog: try films(6), homeCountry: "US")
        #expect(r.filter { $0.series == .interest }.compactMap(\.interest) == CategorySets.award18)
        #expect(r.filter { $0.series == .interest }.count == 18)
    }

    @Test func oneVisitCountsForEveryInterestThePlaceCarries() throws {
        let c = try catalog([
            Self.place("louvre", "Louvre", ["FR"], films: ["The Da Vinci Code"], subtype: "museum", interests: ["museums", "filmLocations"]),
            Self.place("tower", "Tower", ["GB"], films: ["Skyfall"], interests: ["castles", "filmLocations"]),
            Self.place("plain", "Plain", ["GB"], interests: ["castles"]),
        ] + (1...6).flatMap { n in [
            Self.place("ff\(n)", "Filler \(n)", ["GB"], films: ["F\(n)"]), Self.place("fm\(n)", "FillerM \(n)", ["FR"], interests: ["museums"]),
            Self.place("fc\(n)", "FillerC \(n)", ["GB"], interests: ["castles"]),
        ] })
        let r = Awards.compute(visits: [A.visit("louvre", day: 1), A.visit("tower", day: 2)], catalog: c, homeCountry: "US")
        let film = try X.interest(r, .filmLocations), museums = try X.interest(r, .museums), castles = try X.interest(r, .castles)
        #expect(film.earned.first?.id == "interest.filmLocations.1" && film.next?.progress.current == 2, "two visits, two places")
        #expect(museums.earned.first?.id == "interest.museums.1" && castles.earned.first?.id == "interest.castles.1")
        #expect(film.earned.first?.earnedAt == A.date(1), "earned by the first visit, whichever film")
        // One place, two films: still one visit, one count.
        let both = try catalog([Self.place("x", films: ["A", "B", "C"])] + (1...6).map { Self.place("y\($0)", films: ["Y"]) })
        let s = try X.interest(Awards.compute(visits: [A.visit("x", day: 1)], catalog: both, homeCountry: "US"), .filmLocations)
        #expect(s.next?.progress.current == 1 && s.earned.map(\.id) == ["interest.filmLocations.1"])
    }

    @Test func progressCountsTheVisitInTheBaseGroupAndTheFilmRing() throws {
        let c = try catalog([Self.place("lm", "Landmark", films: ["Heat"], feat: true), Self.place("nf", "Other", feat: false)])
        let s = Progress.summary(catalog: c, visits: [A.visit("lm", day: 1)], scope: .global, homeCountry: "US", enabled: Enabled.of())
        let film = try #require(s.groups.first { $0.group == .filmLocations })
        let base = try #require(s.groups.first { $0.group == .landmarks })
        #expect(film.visited == 1 && film.total == 1, "ring counted whatever is enabled; nf is not featured and unvisited")
        #expect(base.visited == 1 && base.total == 1)
        let both = Progress.summary(catalog: c, visits: [A.visit("lm", day: 1), A.visit("nf", day: 2)], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(both.groups.first { $0.group == .filmLocations } == GroupProgress(group: .filmLocations, visited: 2, total: 2), "a visited non-featured film place joins both sides")
    }

    @Test func curiosityNeedsTheFilmLocationsGroupToo() throws {
        var specs = [I.place("g_nat", ["US"], "national", "x"), I.place("g_reg", ["US"], "regional", "x"),
                     I.place("g_pro", ["US"], "protected", "x"),
                     I.place("g_his", ["US"], "landmark", "castle"), I.place("g_lm", ["US"], "landmark", "tower")]
        var ids = ["g_nat", "g_reg", "g_pro", "g_his", "g_lm"]
        for i in CategorySets.award18 {
            specs.append(I.place("i_\(i.rawValue)", ["US"], "landmark", "x", feat: false, interests: [i.rawValue])); ids.append("i_\(i.rawValue)")
        }
        let c = try I.catalog(specs)
        let without = ids.filter { $0 != "i_filmLocations" }.enumerated().map { A.visit($0.element, day: Double($0.offset + 1)) }
        let s = try A.series(Awards.compute(visits: without, catalog: c, homeCountry: "US"), .curiosity)
        #expect(s.earned.isEmpty && s.next?.progress == Award.Progress(current: 22, target: 23))
        let all = try A.series(Awards.compute(visits: without + [A.visit("i_filmLocations", day: 40)], catalog: c, homeCountry: "US"), .curiosity)
        #expect(all.earned.map(\.id) == ["curiosity.all"] && all.earned.first?.progress == Award.Progress(current: 23, target: 23))
    }

    @Test func aRememberedFilmLocationsCompletionSurvivesCatalogGrowth() throws {
        let list = [RememberedCompletion(id: "interest.filmLocations.all", date: A.date(100))]
        let s = try X.interest(Awards.compute(visits: visits(10), catalog: try films(12), homeCountry: "US", remembered: list), .filmLocations)
        #expect(s.earned.last?.id == "interest.filmLocations.all" && s.earned.last?.earnedAt == A.date(100) && s.next == nil)
    }

    // MARK: Real catalog (expected RED until the catalog agent delivers the data)

    @Test func realCatalogFilmLocationsAreTaggedAndHaveTitles() throws {
        let c = try CatalogDataTests.load()
        let tagged = c.places.filter { !$0.retired && $0.interests.contains(.filmLocations) }
        #expect((330...360).contains(tagged.count), "places tagged filmLocations: \(tagged.count)")   // measured 343 (about 344 with Hoover Dam)
        #expect(tagged.allSatisfy { !$0.films.isEmpty && $0.films.count <= 6 && $0.films.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty } })
        let titles = tagged.reduce(0) { $0 + $1.films.count }
        #expect((430...480).contains(titles), "film titles in total: \(titles)")   // measured 451
        #expect(tagged.map { $0.films.count }.max() == 6, "the largest list has the maximum of 6 titles")
        #expect(c.places.filter { !$0.films.isEmpty && !$0.interests.contains(.filmLocations) }.isEmpty, "titles only on tagged places")
        for p in tagged { #expect(Set(p.films).count == p.films.count, "duplicate titles at \(p.name)") }
        let r = Awards.compute(visits: [], catalog: c, homeCountry: "US")
        #expect(r.filter { $0.series == .interest }.count == 18)
    }

    /// Every film title of every tagged place finds that place by searching the exact title, in Global (country-only places: with
    /// their own country as the scope), and each hit list has no duplicates.
    @Test func realEveryFilmTitleFindsItsPlace() throws {
        let c = try CatalogDataTests.load()
        let places = c.places.filter { !$0.films.isEmpty && !$0.retired }
        try #require(places.count >= 330)
        var missing: [String] = []
        for p in places {
            for title in p.films {
                let hits = p.isCountryOnly
                    ? c.places(in: .home, homeCountry: p.countryCodes[0], kind: nil, query: title, enabled: Enabled.of([.filmLocations]))
                    : c.places(in: .global, homeCountry: "US", kind: nil, query: title, enabled: Enabled.of([.filmLocations]))
                if !hits.contains(where: { $0.id == p.id }) { missing.append("\(title) -> \(p.name)") }
                if Set(hits.map(\.id)).count != hits.count { missing.append("duplicates for \(title)") }
            }
        }
        #expect(missing.isEmpty, "\(missing.count) problems, e.g. \(missing.prefix(5))")
    }

    @Test func realFilmTitlesAreCaseAndDiacriticInsensitive() throws {
        let c = try CatalogDataTests.load()
        let p = try #require(c.places.first { $0.films.contains { $0.contains { !$0.isASCII } } && !$0.isCountryOnly })
        let title = try #require(p.films.first { $0.contains { !$0.isASCII } })
        let plain = title.folding(options: [.diacriticInsensitive], locale: nil).uppercased()
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: plain, enabled: Enabled.of([.filmLocations])).contains { $0.id == p.id }, "\(plain) -> \(p.name)")
    }

    /// IMDb ids in the details database, where present: `tt` plus 7 to 9 digits (FilmTitle.imdbURL is non-nil exactly then).
    @Test func realImdbIDsInTheDetailsDatabaseAreWellFormed() throws {
        let url = DetailsDataTests.sqliteURL
        let details = try DetailsCatalog(sqliteURL: url)
        let catalog = try CatalogDataTests.load()
        var films = 0, withID = 0
        var bad: [String] = [], unknownPlace: [String] = []
        details.forEachRecord { id, d in
            guard let list = d?.filmTitles else { return }
            if catalog.place(id: id) == nil { unknownPlace.append(id) }
            for f in list {
                films += 1
                if let imdb = f.imdb {
                    withID += 1
                    if imdb.range(of: #"^tt\d{7,9}$"#, options: .regularExpression) == nil || f.imdbURL == nil { bad.append("\(id) \(f.title) \(imdb)") }
                } else if f.imdbURL != nil { bad.append("\(id) \(f.title): URL without id") }
            }
        }
        #expect(bad.isEmpty, "malformed imdb ids: \(bad.prefix(5))")
        #expect(unknownPlace.isEmpty, "film titles on ids outside the catalog: \(unknownPlace.prefix(5))")
        // Where details carry film titles, the titles match the catalog's plain `films` of the place (a subset of its `films`).
        details.forEachRecord { id, d in
            guard let list = d?.filmTitles, let p = catalog.place(id: id), !p.films.isEmpty else { return }
            #expect(Set(list.map(\.title)).isSubset(of: Set(p.films)), "titles of \(p.name) in details are not in the catalog list")
        }
        #expect(withID <= films)
    }
}
