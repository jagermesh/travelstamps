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

    @Test(arguments: [("RU", [String]()), ("KZ", ["wd:kz"]), ("US", ["wd:us1", "wd:us2"]), ("FR", ["wd:fr"])])
    func homeScopeListsExactlyTheNonRussianPlacesOfTheHomeCountry(_ c: (String, [String])) throws {
        let cat = try catalog()
        let r = cat.popular(in: .home, homeCountry: c.0, kind: nil, limit: 10, excluding: [])
        #expect(R.ids(r) == c.1, "home \(c.0)")
    }

    @Test(arguments: [
        (PlaceKind.national, ["wd:kz", "wd:us1", "wd:us2"]), (.landmark, ["wd:fr"]), (.regional, []), (.protected, []),
    ])
    func everyKindFilterListsExactlyTheNonRussianPlacesOfThatKind(_ c: (PlaceKind, [String])) throws {
        let cat = try catalog()
        #expect(R.ids(cat.popular(in: .global, homeCountry: "US", kind: c.0, limit: 10, excluding: [])) == c.1)
        // Home scope: RU home is always empty, US home keeps the US places of that kind.
        #expect(cat.popular(in: .home, homeCountry: "RU", kind: c.0, limit: 10, excluding: []).isEmpty)
        let us = c.1.filter { $0.hasPrefix("wd:us") }
        #expect(R.ids(cat.popular(in: .home, homeCountry: "US", kind: c.0, limit: 10, excluding: [])) == us)
        let kz = c.1.filter { $0 == "wd:kz" }
        #expect(R.ids(cat.popular(in: .home, homeCountry: "KZ", kind: c.0, limit: 10, excluding: [])) == kz)
    }

    @Test func groupsOnOrOffDoNotBringRussianPlacesBack() throws {
        let c = try catalog()
        let all = Set(Interest.allCases)
        for interests in [Set<Interest>(), all] {
            let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], interests: interests)
            #expect(R.ids(r) == Self.nonRussian, "interests \(interests.count)")
        }
        // Hiding a base group removes its places but never lets a Russian one in.
        let noNational = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [],
                                   interests: all, hiddenBase: [.nationalParks])
        #expect(R.ids(noNational) == ["wd:fr"])
        let noLandmarks = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [],
                                    interests: all, hiddenBase: [.landmarks])
        #expect(R.ids(noLandmarks) == ["wd:kz", "wd:us1", "wd:us2"])
    }

    @Test func russianInterestPlacesAreExcludedToo() throws {
        let c = try InterestFixture.catalog([
            InterestFixture.place("ru-lh", ["RU"], "landmark", "lighthouse", interest: "lighthouses"),
            InterestFixture.place("us-lh", ["US"], "landmark", "lighthouse", interest: "lighthouses"),
        ])
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], interests: Set(Interest.allCases))
        #expect(R.ids(r) == ["us-lh"])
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
