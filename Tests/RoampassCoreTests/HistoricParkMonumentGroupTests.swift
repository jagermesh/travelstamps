import Testing
import Foundation
@testable import RoampassCore

// Owner task 2026-12-23: the landmark subtypes `historical_park` and `historical_monument` belong to the base group historicSites
// (five US places are reclassified onto them). Synthetic places only; the real catalog is covered by CatalogFinal20261223*Tests.
// Red until `Place.baseGroup` knows the two subtypes (they fall into landmarks today).
struct HistoricParkMonumentGroupTests {
    static let newSubtypes = ["historical_park", "historical_monument"]

    private func place(_ kind: String, _ subtype: String, feat: Bool = true, interests: [String] = []) throws -> Place {
        let c = try TestFixtures.catalog(places: [GroupFixture.place("wd:1", "X", ["US"], kind, subtype, feat: feat)])
        let p = try #require(c.places.first)
        guard !interests.isEmpty else { return p }
        // Same place with interests: through the JSON path, like the catalog.
        let list = interests.map { "\"\($0)\"" }.joined(separator: ",")
        let base = GroupFixture.place("wd:1", "X", ["US"], kind, subtype, feat: feat)
        let raw = String(base.dropLast()) + ",\"interests\":[\(list)]}"
        let withInterests = try TestFixtures.catalog(places: [raw])
        return try #require(withInterests.places.first)
    }

    @Test(arguments: newSubtypes)
    func landmarkWithTheNewSubtypeIsInHistoricSites(_ subtype: String) throws {
        let p = try place("landmark", subtype)
        #expect(p.kindCategory == .historicSites, "\(subtype): \(p.kindCategory)")
        #expect(p.primaryCategory(enabled: Enabled.of([])) == .historicSites)
        #expect(p.hasKindCategory)
        #expect(p.categories(in: Enabled.of([], hidden: [])) == [.historicSites])
        #expect(p.isShown(in: Enabled.of([])))
        #expect(p.isShown(in: Enabled.of([], hidden: [])))
    }

    @Test(arguments: newSubtypes)
    func theNewSubtypeIsNeverNatureReservesNorASecondBaseGroup(_ subtype: String) throws {
        let p = try place("landmark", subtype)
        #expect(p.kindCategory != .natureReserves && p.kindCategory != .landmarks)
        let all = Set(CategorySets.stored)
        let groups = p.categories(in: Enabled.of(all, hidden: []))
        #expect(groups == [.historicSites], "no accidental interest or second base group: \(groups)")
        #expect(Category.kindDerived.filter(groups.contains) == [.historicSites])
    }

    @Test(arguments: newSubtypes)
    func hidingHistoricSitesHidesThePlaceAndHidingAnotherBaseGroupDoesNot(_ subtype: String) throws {
        let p = try place("landmark", subtype)
        #expect(p.categories(in: Enabled.of([], hidden: [.historicSites])).isEmpty)
        #expect(!p.isShown(in: Enabled.of([], hidden: [.historicSites])))
        for other in [Category.landmarks, .natureReserves, .nationalParks, .stateAndRegionalParks] {
            #expect(p.categories(in: Enabled.of([], hidden: [other])) == [.historicSites], "hidden \(other)")
            #expect(p.isShown(in: Enabled.of([], hidden: [other])), "hidden \(other)")
        }
    }

    @Test(arguments: newSubtypes)
    func aNotFeaturedPlaceIsStillAMemberOfItsKindCategory(_ subtype: String) throws {
        let p = try place("landmark", subtype, feat: false)
        #expect(p.kindCategory == .historicSites)
        #expect(p.categories(in: Enabled.of([], hidden: [])) == [.historicSites])
        #expect(p.isShown(in: Enabled.of([])))
        #expect(!p.isShown(in: []))
    }

    @Test(arguments: newSubtypes)
    func anInterestOfThePlaceAddsItsGroupButNeverReplacesTheBaseGroup(_ subtype: String) throws {
        let p = try place("landmark", subtype, interests: ["museums"])
        #expect(p.kindCategory == .historicSites)
        #expect(p.categories(in: Enabled.of([.museums], hidden: [])) == [.historicSites, .museums])
        #expect(p.categories(in: Enabled.of([], hidden: [])) == [.historicSites])
        // Hiding the base group leaves the enabled interest.
        #expect(p.categories(in: Enabled.of([.museums], hidden: [.historicSites])) == [.museums])
    }

    @Test(arguments: newSubtypes)
    func theNewSubtypesOnlyApplyToLandmarks(_ subtype: String) throws {
        #expect(try place("protected", subtype).kindCategory == .natureReserves)
        #expect(try place("national", subtype).kindCategory == .nationalParks)
        #expect(try place("regional", subtype).kindCategory == .stateAndRegionalParks)
    }

    @Test(arguments: ["Historical_Park", "historical_Monument", "HISTORICAL_PARK", "historical", "historical_parks",
                      "historical-park", "historical park", " historical_park", "historical_monument ", "historic_monument",
                      "historical_site", "national_historical_park", "park", "monument_historical"])
    func nearMissSubtypesStayLandmarks(_ subtype: String) throws {
        #expect(try place("landmark", subtype).kindCategory == .landmarks, "subtype '\(subtype)'")
    }

    // Nearby cases that must not change.

    @Test func nationalMonumentSubtypeKeepsItsClassification() throws {
        // The real national_monument cards are all kind protected (nature reserves); only five ids are moved on the data side.
        #expect(try place("protected", "national_monument").kindCategory == .natureReserves)
        #expect(try place("landmark", "national_monument").kindCategory == .landmarks)
    }

    @Test func historicTownStaysHistoricSitesWithABaseGroup() throws {
        let p = try place("landmark", "historic_town")
        #expect(p.kindCategory == .historicSites && p.hasKindCategory)
        #expect(p.categories(in: Enabled.of([], hidden: [])) == [.historicSites])
        // Case-sensitive, as before.
        #expect(try place("landmark", "Historic_town").kindCategory == .landmarks)
    }

    @Test(arguments: ["city", "capital", "airport"])
    func citiesCapitalsAndAirportsStillHaveNoBaseGroup(_ subtype: String) throws {
        let p = try place("landmark", subtype)
        #expect(!p.hasKindCategory)
        #expect(p.categories(in: Enabled.of([], hidden: [])).isEmpty)
    }

    @Test func existingHistoricSubtypesAreUnchanged() throws {
        for s in ["archaeological_site", "castle", "temple", "mosque", "cathedral", "basilica", "gate", "historic_town"] {
            #expect(try place("landmark", s).kindCategory == .historicSites, "\(s)")
        }
        for s in ["monument", "tower", "museum", "mountain", "world_heritage", "dive_site", "island"] {
            #expect(try place("landmark", s).kindCategory == .landmarks, "\(s)")
        }
    }
}
