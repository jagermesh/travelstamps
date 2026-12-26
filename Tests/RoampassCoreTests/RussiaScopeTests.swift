import Testing
import Foundation
@testable import RoampassCore

/// Owner decisions: (1) Russian places are featured on merit again, (2) "country-only" places (any country code in
/// `Place.globallyHiddenCountries`, which is `["RU"]`, OR the catalog flag `countryOnly: true`, used for the restricted
/// holy sites of Saudi Arabia) never appear in any Global browse surface. They are listed and featured normally in
/// `.home` scope whenever the home/selected country is one of the place's own country codes.
/// A visit to such a place is never hidden from the user's own data (visited lists, Journey, stats, awards).
///
/// Core API assumed (nothing exists yet, these tests are expected RED):
///  - `Place.countryOnly: Bool`: decoded from the optional catalog key `countryOnly` (absent or malformed = false),
///    encoded only when true.
///  - `static Place.globallyHiddenCountries: Set<String> == ["RU"]`.
///  - `Place.isCountryOnly: Bool` = `countryOnly || !Set(countryCodes).isDisjoint(with: Place.globallyHiddenCountries)`.
///  - `Place.isHidden(in scope: Scope) -> Bool` = `scope == .global && isCountryOnly`. This is the one rule; the single scope
///    function (`CatalogLookup.scopePositions` and the `popular` / `activeKind` duplicates of it) applies it.
///  - Every browse surface applies it: `Catalog.places(in:...kind/group...)` (list, search text, featuredOnly, interests),
///    `popular`, `restOfPlaces`, `groups(in:)`, `activeCount`, `featuredCount(kind) and chipCount(group)`. The old `popular()` rule
///    "skip every place listing RU in every scope" is REPLACED by this rule (home RU now lists them).
///  - `Catalog.places(in:homeCountry:kind:query:...)` gets a new trailing parameter `includingCountryOnly: Bool = false`.
///    With `true` the hidden places are not filtered (the Journey / visited lists pass it, they intersect with visits).
///  - `Catalog.activeKind(ofID:in:homeCountry:)` is NOT hidden by the rule: a visited country-only place keeps counting
///    for visited in every scope. `Progress.summary` in Global adds the visited hidden places that it counts as visited (shown:
///    featured with a base group, or an enabled interest) to the kind and group totals, so visited never exceeds total; unvisited
///    hidden places stay out of the totals, and `featuredCount` itself keeps following the browse rule (hidden places excluded).
struct RussiaScopeTests {
    typealias F = TestFixtures

    private static func place(_ id: String, _ name: String, _ codes: [String], pop: Int, featured: Bool = true,
                              countryOnly: String? = nil, kind: String = "landmark") -> String {
        let cc = codes.map { "\"\($0)\"" }.joined(separator: ",")
        let co = countryOnly.map { ",\"countryOnly\":\($0)" } ?? ""
        return """
        {"id":"\(id)","name":"\(name)","countryCodes":[\(cc)],"kind":"\(kind)","subtype":"x","biome":"forest",\
        "latitude":10,"longitude":20,"pop":\(pop),"rps_featured":\(featured)\(co)}
        """
    }

    private static func profile(_ code: String) -> String {
        "{\"countryCode\":\"\(code)\",\"name\":\"\(code)\",\"regionalLabel\":\"Parks\",\"hasNationalParks\":true}"
    }

    private static let rows = [
        place("ru", "Alpha Kremlin", ["RU"], pop: 100),
        place("ruNF", "Alpha Birch Village", ["RU"], pop: 40, featured: false),
        place("caspian", "Alpha Caspian", ["KZ", "RU"], pop: 90),
        place("mecca", "Alpha Haram", ["SA"], pop: 95, countryOnly: "true"),
        place("sa", "Alpha Riyadh", ["SA"], pop: 50),
        place("kz", "Alpha Altai", ["KZ"], pop: 70),
        place("us", "Alpha Yosemite", ["US"], pop: 60),
        place("ua", "Alpha Luhansk", ["UA"], pop: 30),
        place("np", "Alpha Birch Park", ["RU"], pop: 20, kind: "national"),
    ]

    private func catalog() throws -> Catalog {
        try F.catalog(places: Self.rows, profiles: ["RU", "SA", "KZ", "US", "UA"].map(Self.profile))
    }

    private func visit(_ place: String) -> Visit {
        Visit(id: UUID(), placeID: place, visitedAt: nil, note: "", inscription: "", stampSeed: 0,
              createdAt: Date(timeIntervalSince1970: 1), updatedAt: Date(timeIntervalSince1970: 1))
    }

    private static let hidden: Set<String> = ["ru", "ruNF", "caspian", "mecca", "np"]
    private static let everyone: Set<String> = ["ru", "ruNF", "caspian", "mecca", "sa", "kz", "us", "ua", "np"]
    private static let shownGlobally = everyone.subtracting(hidden)

    private func ids(_ ps: [Place]) -> [String] { ps.map(\.id) }

    // MARK: the model

    @Test func countryOnlyDecodesOptionalAndAbsentMeansFalse() throws {
        let c = try catalog()
        #expect(c.place(id: "mecca")?.countryOnly == true)
        #expect(c.place(id: "sa")?.countryOnly == false)
        #expect(c.place(id: "ru")?.countryOnly == false, "RU is hidden by its country code, not by the flag")
    }

    @Test(arguments: ["\"yes\"", "1", "null", "[]"])
    func malformedCountryOnlyIsTreatedAsAbsent(_ raw: String) throws {
        let c = try F.catalog(places: [Self.place("x", "Odd", ["SA"], pop: 1, countryOnly: raw)])
        #expect(c.place(id: "x")?.countryOnly == false, "\(raw)")
    }

    @Test func countryOnlyRoundTripsAndIsOnlyEncodedWhenTrue() throws {
        let c = try catalog()
        let enc = JSONEncoder()
        let on = try JSONSerialization.jsonObject(with: enc.encode(c.place(id: "mecca")!)) as? [String: Any]
        let off = try JSONSerialization.jsonObject(with: enc.encode(c.place(id: "sa")!)) as? [String: Any]
        #expect(on?["countryOnly"] as? Bool == true)
        #expect(off?["countryOnly"] == nil)
        let back = try JSONDecoder().decode(Place.self, from: enc.encode(c.place(id: "mecca")!))
        #expect(back.countryOnly)
    }

    @Test func theRuleIsFlagOrAnyRussianCode() throws {
        let c = try catalog()
        #expect(Place.globallyHiddenCountries == ["RU"])
        for id in Self.hidden { #expect(c.place(id: id)?.isCountryOnly == true, "\(id)") }
        for id in Self.shownGlobally { #expect(c.place(id: id)?.isCountryOnly == false, "\(id)") }
        // Any position of RU counts (KZ first or last, here KZ + RU).
        #expect(c.place(id: "caspian")?.isCountryOnly == true)
        let both = try F.catalog(places: [Self.place("b", "Border", ["RU", "KZ"], pop: 1)])
        #expect(both.place(id: "b")?.isCountryOnly == true)
    }

    @Test func isHiddenOnlyInGlobal() throws {
        let c = try catalog()
        let mecca = try #require(c.place(id: "mecca"))
        #expect(mecca.isHidden(in: .global))
        #expect(!mecca.isHidden(in: .home))
        #expect(c.place(id: "us")?.isHidden(in: .global) == false)
    }

    // MARK: Global hides every browse surface

    @Test func globalListHidesCountryOnlyPlaces() throws {
        let c = try catalog()
        let all = Set(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())))
        #expect(all == Self.shownGlobally)
        for kind in PlaceKind.allCases {
            let got = ids(c.places(in: .global, homeCountry: "US", kind: kind, query: "", enabled: Enabled.of()))
            #expect(Set(got).isDisjoint(with: Self.hidden), "\(kind)")
        }
    }

    @Test func globalListIsTheSameForEveryHomeCountry() throws {
        let c = try catalog()
        for home in ["US", "RU", "SA", "KZ"] {
            let got = Set(ids(c.places(in: .global, homeCountry: home, kind: nil, query: "", enabled: Enabled.of())))
            #expect(got == Self.shownGlobally, "home \(home)")
        }
    }

    @Test func globalFeaturedOnlyHidesThem() throws {
        let c = try catalog()
        let got = Set(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of())))
        #expect(got == ["sa", "kz", "us", "ua"])
    }

    @Test func globalGroupListsHideThem() throws {
        let c = try catalog()
        for g in Category.allCases {
            for featuredOnly in [false, true] {
                let got = c.places(in: .global, homeCountry: "US", group: g, query: "", featuredOnly: featuredOnly,
                                   enabled: Enabled.of(Set(CategorySets.stored)))
                #expect(Set(ids(got)).isDisjoint(with: Self.hidden), "\(g) featuredOnly \(featuredOnly)")
            }
        }
        let landmarks = c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", enabled: Enabled.of())
        #expect(Set(ids(landmarks)) == ["sa", "kz", "us", "ua"])
    }

    @Test func globalSearchHidesThemByNameToo() throws {
        let c = try catalog()
        for q in ["Kremlin", "Haram", "Caspian", "Birch", "Alpha"] {
            let got = Set(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: q, enabled: Enabled.of())))
            #expect(got.isDisjoint(with: Self.hidden), "query \(q)")
        }
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "Kremlin", enabled: Enabled.of()).isEmpty)
        #expect(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "Riyadh", enabled: Enabled.of())) == ["sa"])
    }

    @Test func globalSuggestionsSkipThem() throws {
        let c = try catalog()
        for interests in [Set<Category>(), Set(CategorySets.stored)] {
            let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 20, excluding: [], enabled: Enabled.of(interests))
            #expect(ids(r) == ["kz", "ua", "sa", "us"], "nothing is rated: folded name (Altai, Luhansk, Riyadh, Yosemite); interests \(interests.count)")
        }
    }

    @Test func globalRestOfPlacesSkipsThem() throws {
        let c = try catalog()
        let r = c.restOfPlaces(in: .global, homeCountry: "US", kind: nil, enabled: Enabled.of(Set(CategorySets.stored), hidden: []),
                               excluding: [], offset: 0, limit: 100)
        #expect(Set(ids(r)) == Self.shownGlobally)
        for kind in PlaceKind.allCases {
            let k = c.restOfPlaces(in: .global, homeCountry: "RU", kind: kind, enabled: Enabled.of(), offset: 0, limit: 100)
            #expect(Set(ids(k)).isDisjoint(with: Self.hidden), "\(kind)")
        }
    }

    @Test func globalCountsAndKindListsIgnoreThem() throws {
        let c = try catalog()
        #expect(c.activeCount(in: .global, homeCountry: "US", kind: .landmark) == 4)
        #expect(c.activeCount(in: .global, homeCountry: "US", kind: .national) == 0)
        #expect(c.featuredCount(in: .global, homeCountry: "US", kind: .landmark, enabled: Enabled.of()) == 4)
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()) == 4)
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .nationalParks, enabled: Enabled.of()) == 0)
        #expect(!c.groups(in: .global, homeCountry: "US").contains(.national), "the only national place is Russian")
        #expect(c.groups(in: .global, homeCountry: "US").contains(.landmark))
    }

    // MARK: the own country shows them normally

    @Test func homeRussiaListsAndFeaturesRussianPlaces() throws {
        let c = try catalog()
        #expect(Set(ids(c.places(in: .home, homeCountry: "RU", kind: nil, query: "", enabled: Enabled.of()))) == ["ru", "ruNF", "caspian", "np"])
        #expect(Set(ids(c.places(in: .home, homeCountry: "RU", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of()))) == ["ru", "caspian", "np"])
        #expect(ids(c.popular(in: .home, homeCountry: "RU", kind: nil, limit: 10, excluding: [], enabled: Enabled.of())) == ["np", "caspian", "ru"])
        #expect(Set(ids(c.restOfPlaces(in: .home, homeCountry: "RU", enabled: Enabled.of(), offset: 0, limit: 50))) == ["ru", "ruNF", "caspian", "np"], "ruNF is not featured but has a base group: listed (owner decisions 2026-12-22/23)")
        #expect(Set(ids(c.restOfPlaces(in: .home, homeCountry: "RU", enabled: Enabled.of(Set(CategorySets.stored)), offset: 0, limit: 50))) == ["ru", "ruNF", "caspian", "np"])
        #expect(c.featuredCount(in: .home, homeCountry: "RU", kind: .landmark, enabled: Enabled.of()) == 2)
        #expect(c.featuredCount(in: .home, homeCountry: "RU", kind: .national, enabled: Enabled.of()) == 1)
        #expect(c.activeCount(in: .home, homeCountry: "RU", kind: .national) == 1)
        #expect(c.groups(in: .home, homeCountry: "RU").contains(.national))
        #expect(ids(c.places(in: .home, homeCountry: "RU", kind: nil, query: "Kremlin", enabled: Enabled.of())) == ["ru"])
    }

    @Test func aMultiCountryPlaceShowsInEveryOwnCountry() throws {
        let c = try catalog()
        #expect(ids(c.places(in: .home, homeCountry: "KZ", kind: nil, query: "Caspian", enabled: Enabled.of())) == ["caspian"])
        #expect(Set(ids(c.places(in: .home, homeCountry: "KZ", kind: nil, query: "", enabled: Enabled.of()))) == ["kz", "caspian"])
        #expect(ids(c.popular(in: .home, homeCountry: "KZ", kind: nil, limit: 10, excluding: [], enabled: Enabled.of())) == ["kz", "caspian"])
        // A country that is not one of its own still does not show it.
        #expect(c.places(in: .home, homeCountry: "US", kind: nil, query: "Caspian", enabled: Enabled.of()).isEmpty)
    }

    @Test func saudiHolySiteIsListedAndFeaturedInHomeSaudiArabiaOnly() throws {
        let c = try catalog()
        #expect(Set(ids(c.places(in: .home, homeCountry: "SA", kind: nil, query: "", enabled: Enabled.of()))) == ["mecca", "sa"])
        #expect(Set(ids(c.places(in: .home, homeCountry: "SA", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of()))) == ["mecca", "sa"])
        #expect(ids(c.popular(in: .home, homeCountry: "SA", kind: nil, limit: 10, excluding: [], enabled: Enabled.of())) == ["mecca", "sa"])
        #expect(ids(c.places(in: .home, homeCountry: "SA", kind: nil, query: "Haram", enabled: Enabled.of())) == ["mecca"])
        #expect(c.place(id: "mecca")?.isFeatured == true)
        for home in ["US", "RU", "KZ"] {
            #expect(c.places(in: .home, homeCountry: home, kind: nil, query: "Haram", enabled: Enabled.of()).isEmpty, "home \(home)")
        }
    }

    @Test func nonRussianNonFlaggedPlacesAreUnchanged() throws {
        let c = try catalog()
        #expect(ids(c.places(in: .home, homeCountry: "UA", kind: nil, query: "", enabled: Enabled.of())) == ["ua"])
        #expect(ids(c.places(in: .home, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())) == ["us"])
        #expect(Set(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "Luhansk", enabled: Enabled.of()))) == ["ua"])
    }

    // MARK: the user's own data

    @Test func visitedHiddenPlacesStayInTheVisitedList() throws {
        let c = try catalog()
        let visited: Set<String> = ["ru", "mecca", "caspian"]
        let withHidden = c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), includingCountryOnly: true)
        #expect(Set(ids(withHidden)) == Self.everyone, "the unfiltered path (Journey) sees all places")
        let shown = withHidden.filter { visited.contains($0.id) }
        #expect(Set(ids(shown)) == visited)
        // The default path still hides them, so a screen must opt in to see visits.
        #expect(Set(ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()))).isDisjoint(with: visited))
    }

    @Test func includingCountryOnlyDoesNotChangeTheHomeScope() throws {
        let c = try catalog()
        let a = ids(c.places(in: .home, homeCountry: "RU", kind: nil, query: "", enabled: Enabled.of()))
        let b = ids(c.places(in: .home, homeCountry: "RU", kind: nil, query: "", enabled: Enabled.of(), includingCountryOnly: true))
        #expect(a == b)
    }

    @Test func activeKindStillResolvesHiddenPlacesInEveryScope() throws {
        let c = try catalog()
        for id in ["ru", "mecca", "caspian", "np"] {
            #expect(c.activeKind(ofID: id, in: .global, homeCountry: "US") == c.place(id: id)?.kind, "\(id)")
        }
        // Out-of-scope rule unchanged: a US-home scope still excludes foreign places.
        #expect(c.activeKind(ofID: "ru", in: .home, homeCountry: "US") == nil)
        #expect(c.activeKind(ofID: "ru", in: .home, homeCountry: "RU") == .landmark)
    }

    @Test func progressCountsVisitedHiddenPlacesInVisitedAndInTotalInGlobal() throws {
        let c = try catalog()
        // No visits: hidden places are in neither the visited nor the total.
        let none = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(none.kinds.first { $0.kind == .landmark }?.total == 4, "sa, kz, us, ua")
        #expect(none.kinds.first { $0.kind == .national } == nil, "the only national place is Russian and unvisited")
        // Visiting hidden places adds them to both sides, so visited never exceeds total.
        let s = Progress.summary(catalog: c, visits: [visit("ru"), visit("mecca"), visit("us")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 3)
        let landmark = try #require(s.kinds.first { $0.kind == .landmark })
        #expect(landmark.visited == 3 && landmark.total == 6, "4 shown + the 2 visited hidden ones (ru, mecca)")
        let ring = try #require(s.groups.first { $0.group == .landmarks })
        #expect(ring.visited == 3 && ring.total == 6)
        #expect(s.total == 6)
        // A hidden place of another kind opens that kind with the visited place only.
        let n = Progress.summary(catalog: c, visits: [visit("np")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        let national = try #require(n.kinds.first { $0.kind == .national })
        #expect(national.visited == 1 && national.total == 1)
        #expect(n.groups.first { $0.group == .nationalParks }.map { [$0.visited, $0.total] } == [1, 1])
        #expect(n.kinds.first { $0.kind == .landmark }?.total == 4, "unvisited hidden landmarks stay out of the total")
        // A visited multi-country Russian place counts once.
        let k = Progress.summary(catalog: c, visits: [visit("caspian")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(k.kinds.first { $0.kind == .landmark }.map { [$0.visited, $0.total] } == [1, 5])
        // A hidden place that is not featured counts once visited, on both sides (owner decision 2026-12-23): nothing is an extra visit.
        let nf = Progress.summary(catalog: c, visits: [visit("ruNF")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(nf.visited == 1 && nf.extraVisited == 0 && nf.kinds.first { $0.kind == .landmark } == KindProgress(kind: .landmark, visited: 1, total: 5))
        // Duplicate visits of the same place count once.
        let dup = Progress.summary(catalog: c, visits: [visit("ru"), visit("ru")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(dup.kinds.first { $0.kind == .landmark }.map { [$0.visited, $0.total] } == [1, 5])
    }

    @Test func homeScopeProgressIsUnchangedByTheRule() throws {
        let c = try catalog()
        let home = Progress.summary(catalog: c, visits: [visit("ru"), visit("mecca")], scope: .home, homeCountry: "RU", enabled: Enabled.of())
        #expect(home.visited == 1)
        #expect(home.kinds.first { $0.kind == .landmark }.map { [$0.visited, $0.total] } == [1, 2], "ru, caspian are the featured landmarks")
        let sa = Progress.summary(catalog: c, visits: [visit("mecca")], scope: .home, homeCountry: "SA", enabled: Enabled.of())
        #expect(sa.kinds.first { $0.kind == .landmark }.map { [$0.visited, $0.total] } == [1, 2])
    }

    // MARK: real catalog

    @Test func realRussianPlacesNeverAppearInGlobal() throws {
        let c = try CatalogDataTests.load()
        let russian = c.places.filter { !$0.retired && $0.countryCodes.contains("RU") }
        #expect((450...480).contains(russian.count), "non-retired places listing RU: \(russian.count)")   // measured 462 after audit phase 2 (428 before)
        let global = c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())
        #expect(global.allSatisfy { !$0.isCountryOnly })
        let all = Set(CategorySets.stored)
        let pop = c.popular(in: .global, homeCountry: "RU", kind: nil, limit: 5_000, excluding: [], enabled: Enabled.of(all))
        #expect(pop.allSatisfy { !$0.isCountryOnly })
        let rest = c.restOfPlaces(in: .global, homeCountry: "US", kind: nil, enabled: Enabled.of(all, hidden: []), excluding: [],
                                  offset: 0, limit: 100_000)
        #expect(rest.allSatisfy { !$0.isCountryOnly })
        let feat = c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of(all))
        #expect(feat.allSatisfy { !$0.isCountryOnly })
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "Moscow", enabled: Enabled.of()).isEmpty)
        #expect(!global.contains { $0.id == "wd:Q649" || $0.id == "wd:Q132783" })
        let hiddenCount = c.places.filter { !$0.retired && $0.isCountryOnly }.count
        // Series umbrellas are hidden too while unvisited (owner decision 2026-12-20): 14, none of them country-only.
        let umbrellaCount = c.places.filter { !$0.retired && $0.umbrella && !$0.isCountryOnly }.count
        #expect(umbrellaCount == 14)
        #expect(global.count == c.places.filter { !$0.retired }.count - hiddenCount - umbrellaCount)
    }

    @Test func realHomeRussiaListsEveryRussianPlaceWithItsFlag() throws {
        let c = try BundledRpsCatalog.load()
        let home = c.places(in: .home, homeCountry: "RU", kind: nil, query: "", enabled: Enabled.of())
        #expect(home.count == c.places.filter { !$0.retired && $0.countryCodes.contains("RU") }.count, "Home RU lists every non-retired place that lists RU")
        #expect(home.allSatisfy { $0.countryCodes.contains("RU") })
        let featured = c.places(in: .home, homeCountry: "RU", kind: nil, query: "", featuredOnly: true,
                                enabled: Enabled.of(Set(CategorySets.stored)))
        // The real flag (`rps_featured`, from the bundled database): exactly the Russian places whose best RPS reaches 7, no number pinned.
        let ruFeatured = Set(c.places.filter { !$0.retired && $0.countryCodes.contains("RU") && BundledRpsCatalog.isRpsFeatured($0) }.map(\.id))
        #expect(!ruFeatured.isEmpty)
        #expect(Set(featured.filter { $0.isFeatured }.map(\.id)) == ruFeatured, "featured Russian places in the Home RU list: \(featured.filter(\.isFeatured).count) vs \(ruFeatured.count) by RPS")
        #expect(featured.contains { $0.id == "wd:Q649" }, "Moscow")
        let pop = c.popular(in: .home, homeCountry: "RU", kind: nil, limit: 10, excluding: [], enabled: Enabled.of())
        #expect(pop.count == 10 && pop.allSatisfy { $0.countryCodes.contains("RU") && $0.isFeatured })
    }

    @Test func realMultiCountryRussianPlacesShowInTheirOtherCountryAndHideInGlobal() throws {
        let c = try CatalogDataTests.load()
        let multi = c.places.filter { $0.countryCodes.contains("RU") && $0.countryCodes.count > 1 }
        #expect(multi.count == 10, "Caspian Sea, Curonian Spit, Vistytis, Lake Peipus, Uvs Lake, Khanka, Shkhara, ...")
        let global = Set(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()).map(\.id))
        for p in multi {
            #expect(!global.contains(p.id), "\(p.name)")
            let other = try #require(p.countryCodes.first { $0 != "RU" })
            let there = c.places(in: .home, homeCountry: other, kind: nil, query: "", enabled: Enabled.of())
            #expect(there.contains { $0.id == p.id }, "\(p.name) in \(other)")
        }
    }

    @Test func realOccupiedUkrainianRegionsAreUnchanged() throws {
        let c = try CatalogDataTests.load()
        for id in ["wd:Q134279", "wd:Q4329256", "wd:Q4084156"] {
            let p = try #require(c.place(id: id))
            #expect(p.countryCodes == ["UA"] && !p.isCountryOnly, "\(id)")
        }
    }

    private static let saudiIDs: Set<String> = [
        "wd:Q5806", "wd:Q428858", "wd:Q216894", "wd:Q850602", "wd:Q35484", "wd:Q486080", "wd:Q276569", "wd:Q2334553",
    ]   // Mecca, Al-Masjid Al-Haram, Mount Arafat, Hira, Medina, Prophet's Mosque, Quba Mosque, Masjid al-Qiblatain

    @Test func realExactlyTheEightSaudiHolySitesCarryTheFlag() throws {
        let c = try BundledRpsCatalog.load()
        let flagged = c.places.filter(\.countryOnly)
        #expect(Set(flagged.map(\.id)) == Self.saudiIDs && flagged.count == 8, "flagged: \(flagged.map(\.id).sorted())")
        #expect(flagged.allSatisfy { $0.countryCodes == ["SA"] && $0.isFeatured && !$0.retired }, "all SA, featured, live")
        // Nothing else is country-only except the places listing RU.
        let other = c.places.filter { $0.isCountryOnly && !$0.countryOnly && !$0.countryCodes.contains("RU") }
        #expect(other.isEmpty)
    }

    @Test(arguments: [
        "wd:Q5806", "wd:Q428858", "wd:Q216894", "wd:Q850602", "wd:Q35484", "wd:Q486080", "wd:Q276569", "wd:Q2334553",
    ])
    func realSaudiHolySiteIsHiddenGloballyAndFeaturedInSaudiArabia(_ id: String) throws {
        let c = try BundledRpsCatalog.load()
        let p = try #require(c.place(id: id), "\(id)")
        #expect(p.countryOnly && p.isFeatured, "\(p.name)")
        let all = Set(CategorySets.stored)
        #expect(!c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(all)).contains { $0.id == id }, "\(p.name)")
        #expect(!c.places(in: .global, homeCountry: "SA", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of(all)).contains { $0.id == id })
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: p.name, enabled: Enabled.of()).allSatisfy { $0.id != id }, "search: \(p.name)")
        #expect(c.places(in: .home, homeCountry: "SA", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of(all)).contains { $0.id == id }, "\(p.name)")
        #expect(!c.places(in: .home, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(all)).contains { $0.id == id })
        let rest = c.restOfPlaces(in: .global, homeCountry: "SA", kind: nil, enabled: Enabled.of(all, hidden: []), excluding: [], offset: 0,
                                  limit: 100_000)
        #expect(!rest.contains { $0.id == id })
    }

    @Test func realHomeSaudiArabiaStillListsOtherSaudiPlaces() throws {
        let c = try CatalogDataTests.load()
        let home = c.places(in: .home, homeCountry: "SA", kind: nil, query: "", enabled: Enabled.of())
        #expect(Self.saudiIDs.isSubset(of: Set(home.map(\.id))))
        #expect(home.contains { !$0.countryOnly }, "Saudi Arabia has other places that are not flagged")
        let global = Set(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()).map(\.id))
        #expect(home.filter { !$0.countryOnly }.allSatisfy { global.contains($0.id) }, "unflagged Saudi places stay in Global")
    }

    @Test func realFeaturedTotalsWithRussiaOnMerit() throws {
        let c = try BundledRpsCatalog.load()
        let live = c.places.filter { !$0.retired }
        // The one exact owner pin of the featured total (everything below is derived from the data).
        // Owner decision 2026-12-23: the featured status is `rps_featured` (best RPS >= 7); the old AI total (9,303) is gone.
        let featuredTotal = live.filter(\.isFeatured).count
        #expect(featuredTotal == live.filter(BundledRpsCatalog.isRpsFeatured).count && featuredTotal > 0, "featured total \(featuredTotal)")
        let hidden = live.filter(\.isCountryOnly)
        let russianCount = live.filter { $0.countryCodes.contains("RU") }.count
        #expect(hidden.count == russianCount + 8, "country-only places: every RU place + 8 Saudi sites: \(hidden.count)")
        let hiddenFeatured = hidden.filter(\.isFeatured).count
        #expect(hiddenFeatured == hidden.filter(BundledRpsCatalog.isRpsFeatured).count && hiddenFeatured >= 8, "hidden featured places: \(hiddenFeatured)")   // the 8 Saudi sites are all featured; the rest are Russian places by RPS
        // What Global can feature: the featured total minus the hidden featured places.
        let global = c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of(Set(CategorySets.stored)))
        // Unvisited series umbrellas (14, all featured, none country-only) are hidden everywhere too (owner decision 2026-12-20).
        let umbrellaFeatured = live.filter { $0.umbrella && $0.isFeatured && !$0.isCountryOnly }.count
        #expect(umbrellaFeatured == live.filter { $0.umbrella && BundledRpsCatalog.isRpsFeatured($0) && !$0.isCountryOnly }.count && umbrellaFeatured > 0, "featured umbrellas: \(umbrellaFeatured)")
        #expect(global.filter(\.isFeatured).count == featuredTotal - hiddenFeatured - umbrellaFeatured, "featured places visible in Global: \(global.filter(\.isFeatured).count)")
    }
}
