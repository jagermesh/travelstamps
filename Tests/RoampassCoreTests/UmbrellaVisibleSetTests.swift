import Testing
import Foundation
@testable import RoampassCore

/// Series umbrellas, the NEW Core API assumed by these tests (nothing exists yet):
///  - `Place.umbrella: Bool`: decoded from the optional catalog key `umbrella` (absent or malformed = false); like `countryOnly`,
///    encoded only when true.
///  - The existing scope entry points take a new trailing parameter `visitedIDs: Set<String> = []` (the raw `placeID`s of the
///    user's visits, aliases allowed; the catalog canonicalises them). An umbrella is part of a scope's result / counts only when
///    one of `visitedIDs` canonicalises to its id. Added to: `Catalog.places(in:homeCountry:kind:query:...)` (incl. the
///    `includingCountryOnly` path), `places(in:homeCountry:group:...)`, `popular`, `restOfPlaces`, `groups`, `activeCount`,
///    `featuredCount(kind:)`, `chipCount(group:)`, `categoryPlaces(group:)`.
///    Without the argument an umbrella is always hidden.
struct UmbrellaVisibleSetTests {
    typealias U = UmbrellaFixture
    private static let all = Set(CategorySets.stored)

    private func cat(aliases: String? = nil) throws -> Catalog { try U.catalog(U.rows(), aliases: aliases) }

    // MARK: model

    @Test func umbrellaDecodesTrueFalseAndAbsent() throws {
        let c = try cat()
        #expect(c.place(id: "wd:um")?.umbrella == true)
        #expect(c.place(id: "wd:part1")?.umbrella == false, "absent key means false")
        let off = try U.catalog(U.rows(umbrellaValue: "false"))
        #expect(off.place(id: "wd:um")?.umbrella == false)
    }

    @Test(arguments: ["\"yes\"", "1", "null", "[]"])
    func malformedUmbrellaIsTreatedAsAbsent(_ raw: String) throws {
        let c = try U.catalog(U.rows(umbrellaValue: raw))
        #expect(c.place(id: "wd:um")?.umbrella == false, "\(raw)")
    }

    @Test func umbrellaRoundTripsAndIsOnlyEncodedWhenTrue() throws {
        let c = try cat()
        let enc = JSONEncoder()
        let on = try JSONSerialization.jsonObject(with: enc.encode(c.place(id: "wd:um")!)) as? [String: Any]
        let off = try JSONSerialization.jsonObject(with: enc.encode(c.place(id: "wd:part1")!)) as? [String: Any]
        #expect(on?["umbrella"] as? Bool == true)
        #expect(off?["umbrella"] == nil)
        let back = try JSONDecoder().decode(Place.self, from: enc.encode(c.place(id: "wd:um")!))
        #expect(back.umbrella)
    }

    // MARK: a visit reveals the umbrella in every list

    @Test func visitedUmbrellaIsListedInEveryScopedList() throws {
        let c = try cat()
        let seen: Set<String> = ["wd:um"]
        for (scope, home) in [(Scope.global, "US"), (.home, "DE"), (.home, "FR"), (.home, "IT")] {
            #expect(U.ids(c.places(in: scope, homeCountry: home, kind: nil, query: "", enabled: Enabled.of(), visitedIDs: seen)).contains("wd:um"), "\(scope) \(home)")
            #expect(U.ids(c.places(in: scope, homeCountry: home, kind: .landmark, query: "", enabled: Enabled.of(), visitedIDs: seen)).contains("wd:um"))
            #expect(U.ids(c.places(in: scope, homeCountry: home, group: .landmarks, query: "", featuredOnly: true,
                                   enabled: Enabled.of(Self.all), visitedIDs: seen)).contains("wd:um"))
            #expect(U.ids(c.places(in: scope, homeCountry: home, kind: nil, query: "Series Umbrella", enabled: Enabled.of(), visitedIDs: seen)) == ["wd:um"])
        }
        #expect(U.ids(c.places(in: .home, homeCountry: "IT", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: seen)) == ["wd:um"])
        // Outside its own countries it stays out, like any place.
        #expect(c.places(in: .home, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: seen).isEmpty)
    }

    @Test func visitedUmbrellaIsReachableThroughTheJourneyPathAndCategoryLists() throws {
        let c = try cat()
        let journey = c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), includingCountryOnly: true, visitedIDs: ["wd:um"])
        #expect(U.ids(journey).contains("wd:um"))
        let cats = c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(Self.all), visitedIDs: ["wd:um"])
        #expect(U.ids(cats).contains("wd:um"))
    }

    @Test func visitedUmbrellaIsCountedAndSuggestedLikeAnyPlace() throws {
        let c = try cat()
        let seen: Set<String> = ["wd:um"]
        #expect(c.activeCount(in: .global, homeCountry: "US", kind: .landmark, visitedIDs: seen) == 3)
        #expect(c.activeCount(in: .home, homeCountry: "IT", kind: .landmark, visitedIDs: seen) == 1)
        #expect(c.featuredCount(in: .global, homeCountry: "US", kind: .landmark, enabled: Enabled.of(), visitedIDs: seen) == 3)
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(), visitedIDs: seen) == 3)
        #expect(c.groups(in: .home, homeCountry: "IT", visitedIDs: seen) == [.landmark])
        let pop = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of(), visitedIDs: seen)
        #expect(U.ids(pop) == ["wd:norm", "wd:part2", "wd:part1", "wd:um"], "nothing is rated: folded name (Normal, Part French, Part German, Series)")
        let rest = c.restOfPlaces(in: .global, homeCountry: "US", kind: nil, enabled: Enabled.of(Self.all, hidden: []), excluding: [],
                                  offset: 0, limit: 10, visitedIDs: seen)
        #expect(Set(U.ids(rest)) == ["wd:um", "wd:part1", "wd:part2", "wd:norm"])
    }

    @Test func aVisitOnAnAliasIdRevealsTheUmbrella() throws {
        let c = try cat(aliases: "{\"wd:umold\":\"wd:um\"}")
        let seen: Set<String> = ["wd:umold"]
        #expect(U.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: seen)).contains("wd:um"))
        #expect(c.activeCount(in: .global, homeCountry: "US", kind: .landmark, visitedIDs: seen) == 3)
        #expect(c.activeCount(in: .home, homeCountry: "IT", kind: .landmark, visitedIDs: seen) == 1)
    }

    // MARK: only a visit on the umbrella itself reveals it

    @Test func visitsOnOtherPlacesOrUnknownIdsDoNotRevealIt() throws {
        let c = try cat()
        let seen: Set<String> = ["wd:part1", "wd:part2", "wd:norm", "wd:unknown", ""]
        #expect(!U.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: seen)).contains("wd:um"))
        #expect(c.activeCount(in: .global, homeCountry: "US", kind: .landmark, visitedIDs: seen) == 2)
        #expect(c.groups(in: .home, homeCountry: "IT", visitedIDs: seen).isEmpty)
    }

    @Test func visitedIDsDoNotChangeCatalogsWithoutUmbrellas() throws {
        let c = try U.catalog(U.rows(umbrellaValue: nil))
        let seen: Set<String> = ["wd:part1", "wd:um"]
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(), visitedIDs: seen).map(\.id)
                == c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of()).map(\.id))
        #expect(c.activeCount(in: .global, homeCountry: "US", kind: .landmark, visitedIDs: seen)
                == c.activeCount(in: .global, homeCountry: "US", kind: .landmark))
    }

    @Test func visitedIDsDoNotLeakBetweenCalls() throws {
        let c = try cat()
        _ = c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(Self.all), visitedIDs: ["wd:um"])
        _ = c.activeCount(in: .global, homeCountry: "US", kind: .landmark, visitedIDs: ["wd:um"])
        #expect(!U.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(Self.all))).contains("wd:um"), "cached buckets must not remember a visit")
        #expect(c.activeCount(in: .global, homeCountry: "US", kind: .landmark) == 2)
    }
}
