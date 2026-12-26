import Testing
import Foundation
@testable import RoampassCore

/// Owner decision (updated): the "Suggested places" list (`Catalog.popular`, whose only caller is SearchView) never contains a
/// country-only place (any RU code) in Global scope; in `.home` scope of one of the place's own countries they are listed
/// normally (home RU lists the Russian places). See RussiaScopeTests for the full rule.
struct SuggestionsExclusionTests {
    typealias R = CatalogRegionTests
    typealias F = TestFixtures

    /// Russian places are the most popular ones, so the exclusion is visible; non-Russian follow.
    private func catalog() throws -> Catalog {
        try F.catalog(places: [
            R.place("wd:ru1", "Alpha Kremlin", ["RU"], "landmark", pop: 100),
            R.place("wd:shared", "Alpha Steppe", ["RU", "KZ"], "national", pop: 90),
            R.place("wd:shared2", "Alpha Border", ["KZ", "RU"], "national", pop: 80),
            R.place("wd:kz", "Alpha Altai", ["KZ"], "national", pop: 70),
            R.place("wd:us1", "Alpha Yosemite", ["US"], "national", pop: 60),
            R.place("wd:us2", "Alpha Zion", ["US"], "national", pop: 50),
            R.place("wd:fr", "Alpha Louvre", ["FR"], "landmark", pop: 40),
        ])
    }

    private func visit(_ place: String) -> Visit {
        Visit(id: UUID(), placeID: place, visitedAt: nil, note: "", inscription: "", stampSeed: 0,
              createdAt: Date(timeIntervalSince1970: 1), updatedAt: Date(timeIntervalSince1970: 1))
    }

    /// Nothing in this fixture is rated, so `popular` lists by folded name (Altai, Border, Kremlin, Louvre, Steppe, Yosemite, Zion).
    private static let nonRussian = ["wd:kz", "wd:fr", "wd:us1", "wd:us2"]

    @Test func globalSuggestionsSkipEveryPlaceWithRU() throws {
        let c = try catalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of())
        #expect(R.ids(r) == Self.nonRussian)
    }

    @Test func aNonRussianPlaceTakesTheFreedSlot() throws {
        let c = try catalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 3, excluding: [], enabled: Enabled.of())
        #expect(R.ids(r) == ["wd:kz", "wd:fr", "wd:us1"])
    }

    @Test func sharedPlacesAreExcludedWhateverTheCodeOrder() throws {
        let c = try catalog()
        let ids = R.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of()))
        #expect(!ids.contains("wd:shared"))
        #expect(!ids.contains("wd:shared2"))
    }

    @Test(arguments: [("RU", ["wd:shared2", "wd:ru1", "wd:shared"]), ("KZ", ["wd:kz", "wd:shared2", "wd:shared"]),
                      ("US", ["wd:us1", "wd:us2"]), ("FR", ["wd:fr"])])
    func homeScopeListsExactlyThePlacesOfTheHomeCountryRussianOnesIncluded(_ c: (String, [String])) throws {
        let cat = try catalog()
        let r = cat.popular(in: .home, homeCountry: c.0, kind: nil, limit: 10, excluding: [], enabled: Enabled.of())
        #expect(R.ids(r) == c.1, "home \(c.0)")
    }

    @Test(arguments: [
        (PlaceKind.national, ["wd:kz", "wd:us1", "wd:us2"]), (.landmark, ["wd:fr"]), (.regional, []), (.protected, []),
    ])
    func everyKindFilterListsExactlyThePlacesOfThatKindGloballyWithoutRussianOnes(_ c: (PlaceKind, [String])) throws {
        let cat = try catalog()
        #expect(R.ids(cat.popular(in: .global, homeCountry: "US", kind: c.0, limit: 10, excluding: [], enabled: Enabled.of())) == c.1)
        // Home RU lists the Russian places of that kind (folded name order); US home keeps the US places of that kind.
        let ru: [PlaceKind: [String]] = [.national: ["wd:shared2", "wd:shared"], .landmark: ["wd:ru1"]]
        #expect(R.ids(cat.popular(in: .home, homeCountry: "RU", kind: c.0, limit: 10, excluding: [], enabled: Enabled.of())) == ru[c.0, default: []])
        let us = c.1.filter { $0.hasPrefix("wd:us") }
        #expect(R.ids(cat.popular(in: .home, homeCountry: "US", kind: c.0, limit: 10, excluding: [], enabled: Enabled.of())) == us)
        let kzAll: [PlaceKind: [String]] = [.national: ["wd:kz", "wd:shared2", "wd:shared"]]
        #expect(R.ids(cat.popular(in: .home, homeCountry: "KZ", kind: c.0, limit: 10, excluding: [], enabled: Enabled.of())) == kzAll[c.0, default: []])
    }

    @Test func groupsOnOrOffDoNotBringRussianPlacesBack() throws {
        let c = try catalog()
        let all = Set(CategorySets.stored)
        for interests in [Set<Category>(), all] {
            let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of(interests))
            #expect(R.ids(r) == Self.nonRussian, "interests \(interests.count)")
        }
        // Hiding a base group removes its places but never lets a Russian one in.
        let noNational = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [],
                                   enabled: Enabled.of(all, hidden: [.nationalParks]))
        #expect(R.ids(noNational) == ["wd:fr"])
        let noLandmarks = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [],
                                    enabled: Enabled.of(all, hidden: [.landmarks]))
        #expect(R.ids(noLandmarks) == ["wd:kz", "wd:us1", "wd:us2"])
    }

    @Test func russianInterestPlacesAreExcludedToo() throws {
        let c = try InterestFixture.catalog([
            InterestFixture.place("ru-lh", ["RU"], "landmark", "lighthouse", interest: "lighthouses"),
            InterestFixture.place("us-lh", ["US"], "landmark", "lighthouse", interest: "lighthouses"),
        ])
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of(Set(CategorySets.stored)))
        #expect(R.ids(r) == ["us-lh"])
    }

    @Test func excludingSetStillWorksAlongsideTheRule() throws {
        let c = try catalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 2, excluding: ["wd:kz"], enabled: Enabled.of())
        #expect(R.ids(r) == ["wd:fr", "wd:us1"])
    }

    // MARK: nothing else changes

    @Test func russianPlacesAreFindableByNameInTheirOwnCountryOnly() throws {
        let c = try catalog()
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "Kremlin", enabled: Enabled.of()).isEmpty, "hidden in Global")
        #expect(R.ids(c.places(in: .home, homeCountry: "RU", kind: nil, query: "Kremlin", enabled: Enabled.of())) == ["wd:ru1"])
        #expect(R.ids(c.places(in: .home, homeCountry: "RU", kind: nil, query: "Steppe", enabled: Enabled.of())) == ["wd:shared"])
        #expect(R.ids(c.places(in: .home, homeCountry: "KZ", kind: nil, query: "Steppe", enabled: Enabled.of())) == ["wd:shared"])
    }

    @Test func russianPlacesStillCountForProgressAndCanBeVisited() throws {
        let c = try catalog()
        let none = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(none.total == 4, "Global total: the four non-Russian places (all featured)")
        let visits = [visit("wd:ru1")]
        let s = Progress.summary(catalog: c, visits: visits, scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.total == 5 && s.visited == 1, "a visited Russian place counts in visited and in total")
        #expect(c.place(id: "wd:ru1") != nil)
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()).count == 4)
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), includingCountryOnly: true).count == 7)
        #expect(c.places(in: .home, homeCountry: "RU", kind: nil, query: "", enabled: Enabled.of()).count == 3)
    }

    // MARK: real catalog

    @Test func moscowIsNeverSuggestedWorldwideWithDefaultGroups() throws {
        let c = try CatalogDataTests.load()
        #expect(c.place(id: "wd:Q649") != nil)
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 6, excluding: [], enabled: Enabled.of())
        #expect(r.count == 6)
        #expect(!R.ids(r).contains("wd:Q649"))
        #expect(r.allSatisfy { !$0.countryCodes.contains("RU") })
    }

    @Test func moscowIsNeverSuggestedWithAllGroupsOn() throws {
        let c = try CatalogDataTests.load()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 6, excluding: [], enabled: Enabled.of(Set(CategorySets.stored)))
        #expect(r.count == 6)
        #expect(!R.ids(r).contains("wd:Q649"))
        #expect(r.allSatisfy { !$0.countryCodes.contains("RU") })
    }

    @Test func realGlobalDeepListsHaveNoRussianPlacesAndHomeRussiaHasThem() throws {
        let c = try CatalogDataTests.load()
        let all = Set(CategorySets.stored)
        let deep = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 3_000, excluding: [], enabled: Enabled.of(all))
        #expect(deep.count == 3_000)
        #expect(deep.allSatisfy { !$0.countryCodes.contains("RU") })
        let home = c.popular(in: .home, homeCountry: "RU", kind: nil, limit: 6, excluding: [], enabled: Enabled.of(all))
        #expect(home.count == 6 && home.allSatisfy { $0.countryCodes.contains("RU") })
        for kind in PlaceKind.allCases {
            let r = c.popular(in: .global, homeCountry: "US", kind: kind, limit: 6, excluding: [], enabled: Enabled.of())
            #expect(r.count == 6)
            #expect(r.allSatisfy { !$0.countryCodes.contains("RU") })
        }
    }

    @Test func moscowIsSearchableInRussiaOnlyAndStillCounted() throws {
        let c = try CatalogDataTests.load()
        #expect(!c.places(in: .global, homeCountry: "US", kind: nil, query: "Moscow", enabled: Enabled.of()).contains { $0.id == "wd:Q649" })
        let found = c.places(in: .home, homeCountry: "RU", kind: nil, query: "Moscow", enabled: Enabled.of())
        #expect(found.contains { $0.id == "wd:Q649" })
        let s = Progress.summary(catalog: c, visits: [visit("wd:Q649")],
                                 scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited >= 1)
    }
}
