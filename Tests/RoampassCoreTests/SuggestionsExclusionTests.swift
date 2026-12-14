import Testing
import Foundation
@testable import RoampassCore

/// Owner decision: the "Suggested places" list (`Catalog.popular`, whose only caller is SearchView) never contains a
/// place whose country codes include RU. Everything else (search, progress, counts, visits) is unchanged.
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

    private static let nonRussian = ["wd:kz", "wd:us1", "wd:us2", "wd:fr"]

    @Test func globalSuggestionsSkipEveryPlaceWithRU() throws {
        let c = try catalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [])
        #expect(R.ids(r) == Self.nonRussian)
    }

    @Test func aNonRussianPlaceTakesTheFreedSlot() throws {
        let c = try catalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 3, excluding: [])
        #expect(R.ids(r) == ["wd:kz", "wd:us1", "wd:us2"])
    }

    @Test func sharedPlacesAreExcludedWhateverTheCodeOrder() throws {
        let c = try catalog()
        let ids = R.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: []))
        #expect(!ids.contains("wd:shared"))
        #expect(!ids.contains("wd:shared2"))
    }

    @Test(arguments: ["RU", "KZ", "US"])
    func homeScopeNeverReturnsRussianPlaces(home: String) throws {
        let c = try catalog()
        let r = c.popular(in: .home, homeCountry: home, kind: nil, limit: 10, excluding: [])
        #expect(r.allSatisfy { !$0.countryCodes.contains("RU") })
        if home == "RU" { #expect(r.isEmpty) }
        if home == "KZ" { #expect(R.ids(r) == ["wd:kz"]) }
    }

    @Test(arguments: [PlaceKind.national, .landmark, .regional, .protected])
    func everyKindFilterExcludesRussianPlaces(kind: PlaceKind) throws {
        let c = try catalog()
        for scope in [Scope.global, .home] {
            for home in ["RU", "KZ", "US"] {
                let r = c.popular(in: scope, homeCountry: home, kind: kind, limit: 10, excluding: [])
                #expect(r.allSatisfy { !$0.countryCodes.contains("RU") })
            }
        }
        #expect(R.ids(c.popular(in: .global, homeCountry: "US", kind: .landmark, limit: 10, excluding: [])) == ["wd:fr"])
    }

    @Test func groupsOnOrOffDoNotBringRussianPlacesBack() throws {
        let c = try catalog()
        let all = Set(Interest.allCases)
        for interests in [Set<Interest>(), all] {
            for hidden in [Set<PlaceGroup>(), Set([PlaceGroup.nationalParks]), Set([PlaceGroup.landmarks])] {
                let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], interests: interests, hiddenBase: hidden)
                #expect(r.allSatisfy { !$0.countryCodes.contains("RU") })
            }
        }
    }

    @Test func russianInterestPlacesAreExcludedToo() throws {
        let c = try InterestFixture.catalog([
            InterestFixture.place("ru-lh", ["RU"], "landmark", "lighthouse", interest: "lighthouses"),
            InterestFixture.place("us-lh", ["US"], "landmark", "lighthouse", interest: "lighthouses"),
        ])
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], interests: Set(Interest.allCases))
        #expect(!R.ids(r).contains("ru-lh"))
        #expect(R.ids(r).contains("us-lh"))
    }

    @Test func excludingSetStillWorksAlongsideTheRule() throws {
        let c = try catalog()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 2, excluding: ["wd:kz"])
        #expect(R.ids(r) == ["wd:us1", "wd:us2"])
    }

    // MARK: nothing else changes

    @Test func russianPlacesStayFindableByName() throws {
        let c = try catalog()
        let ids = R.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "Kremlin"))
        #expect(ids == ["wd:ru1"])
        #expect(R.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "Steppe")) == ["wd:shared"])
    }

    @Test func russianPlacesStillCountForProgressAndCanBeVisited() throws {
        let c = try catalog()
        let none = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US")
        #expect(none.total == 7)
        let visits = [visit("wd:ru1")]
        let s = Progress.summary(catalog: c, visits: visits, scope: .global, homeCountry: "US")
        #expect(s.total == 7)
        #expect(s.visited == 1)
        #expect(c.place(id: "wd:ru1") != nil)
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "").count == 7)
        #expect(c.places(in: .home, homeCountry: "RU", kind: nil, query: "").count == 3)
    }

    // MARK: real catalog

    @Test func moscowIsNeverSuggestedWorldwideWithDefaultGroups() throws {
        let c = try CatalogDataTests.load()
        #expect(c.place(id: "wd:Q649") != nil)
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 6, excluding: [])
        #expect(r.count == 6)
        #expect(!R.ids(r).contains("wd:Q649"))
        #expect(r.allSatisfy { !$0.countryCodes.contains("RU") })
    }

    @Test func moscowIsNeverSuggestedWithAllGroupsOn() throws {
        let c = try CatalogDataTests.load()
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 6, excluding: [], interests: Set(Interest.allCases))
        #expect(r.count == 6)
        #expect(!R.ids(r).contains("wd:Q649"))
        #expect(r.allSatisfy { !$0.countryCodes.contains("RU") })
    }

    @Test func realRussianHomeAndDeepListsHaveNoRussianPlaces() throws {
        let c = try CatalogDataTests.load()
        let all = Set(Interest.allCases)
        let deep = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 3_000, excluding: [], interests: all)
        #expect(deep.count == 3_000)
        #expect(deep.allSatisfy { !$0.countryCodes.contains("RU") })
        let home = c.popular(in: .home, homeCountry: "RU", kind: nil, limit: 6, excluding: [], interests: all)
        #expect(home.isEmpty)
        for kind in PlaceKind.allCases {
            let r = c.popular(in: .global, homeCountry: "US", kind: kind, limit: 6, excluding: [])
            #expect(r.count == 6)
            #expect(r.allSatisfy { !$0.countryCodes.contains("RU") })
        }
    }

    @Test func moscowStaysSearchableAndCounted() throws {
        let c = try CatalogDataTests.load()
        let found = c.places(in: .global, homeCountry: "US", kind: nil, query: "Moscow")
        #expect(found.contains { $0.id == "wd:Q649" })
        let s = Progress.summary(catalog: c, visits: [visit("wd:Q649")],
                                 scope: .global, homeCountry: "US")
        #expect(s.visited >= 1)
    }
}
