import Testing
import Foundation
@testable import RoampassCore

// One attribute: `Category` (design support/categories-design.md sections 2 and 5, owner-approved 2026-12-23, D1-D14).
// Written BEFORE the implementation. Assumed new symbols (the developer implements exactly these):
//   enum Category: String, CaseIterable, Codable, Sendable   (the 24 raw values and the declaration order of today's PlaceGroup)
//   typealias PlaceGroup = Category ; typealias Interest = Category   (during the migration)
//   Category.kindDerived: [Category] or Set<Category>        (the five: nationalParks, stateAndRegionalParks, natureReserves, historicSites, landmarks)
//   Category.awarded: [Category] or Set<Category>            (23: every category but regionalCities)
//   Category.firstsOrder: [Category]                         (the six fixed `firsts.*` ids, in this order)
//   static func Category.ordered(_ enabled: Set<Category>) -> [Category]   (enabled ones in `allCases` order)
//   Place.categories: [Category]
//   Place.categories(in enabled: Set<Category>) -> [Category]
//   Place.isShown(in enabled: Set<Category>) -> Bool
//   Place.primaryCategory(enabled: Set<Category>) -> Category?
struct CategoryModelTests {
    private func place(kind: PlaceKind, subtype: String, interests: [Category] = [], featured: Bool = true) -> Place {
        Place(id: "x:1", name: "Test", countryCodes: ["US"], kind: kind, subtype: subtype, biome: .forest, latitude: 1, longitude: 2,
              isFeatured: featured, interests: interests)
    }

    // MARK: The enum

    @Test func categoryHasTheTwentyFourRecordedRawValuesInDeclarationOrder() {
        // Raw values are keys of rps rows, `enabledGroups`, `firsts.*`, `interest.*`, art and theme: never rename or reorder.
        #expect(Category.allCases.map(\.rawValue) == [
            "nationalParks", "stateAndRegionalParks", "natureReserves", "historicSites", "landmarks",
            "lighthouses", "castles", "mountains", "diveSites", "caves", "capitals", "cities", "beaches", "skiResorts", "sacredPlaces",
            "airports", "entertainmentParks", "zoosAndGardens", "museums", "lakes", "waterfalls", "unesco", "filmLocations",
            "regionalCities",
        ])
    }

    @Test func kindDerivedAreTheFiveFormerBaseGroups() {
        #expect(Set(Category.kindDerived) == [.nationalParks, .stateAndRegionalParks, .natureReserves, .historicSites, .landmarks])
        #expect(Category.kindDerived.count == 5)
    }

    @Test func awardedIsEveryCategoryButRegionalCities() {
        #expect(Category.awarded.count == 23)
        #expect(Set(Category.awarded) == Set(Category.allCases).subtracting([.regionalCities]))
    }

    @Test func firstsOrderIsTheSixFixedMedalsInTheRecordedOrder() {
        // firsts.worldHeritage is the `unesco` category; the order is today's `Awards.firstsOrder`.
        #expect(Array(Category.firstsOrder) == [.nationalParks, .stateAndRegionalParks, .natureReserves, .unesco, .historicSites, .landmarks])
    }

    @Test func orderedKeepsTheEnabledOnesInCanonicalOrder() {
        #expect(Category.ordered([.unesco, .landmarks, .cities, .nationalParks, .regionalCities])
                == [.nationalParks, .landmarks, .cities, .unesco, .regionalCities])
        #expect(Category.ordered([]).isEmpty)
        #expect(Category.ordered(Set(Category.allCases)) == Category.allCases)
    }

    // MARK: Place.categories: the kind / subtype table

    @Test(arguments: [
        (PlaceKind.national, "national_park", Category.nationalParks),
        (.national, "", .nationalParks),
        (.national, "city", .nationalParks),       // the city / capital / airport exception is for landmarks only
        (.national, "airport", .nationalParks),
        (.regional, "state_park", .stateAndRegionalParks),
        (.regional, "capital", .stateAndRegionalParks),
        (.protected, "reserve", .natureReserves),
        (.protected, "city", .natureReserves),
    ])
    func nonLandmarkKindsGiveTheirKindCategory(_ kind: PlaceKind, _ subtype: String, _ expected: Category) {
        #expect(place(kind: kind, subtype: subtype).categories == [expected])
    }

    @Test(arguments: ["historic_town", "archaeological_site", "historical_park", "historical_monument", "castle", "temple", "mosque",
                      "cathedral", "basilica", "gate"])
    func theTenHistoricSubtypesAreHistoricSites(_ subtype: String) {
        #expect(place(kind: .landmark, subtype: subtype).categories == [.historicSites])
    }

    @Test(arguments: ["tower", "", "lighthouse", "beach", "world_heritage", "cultural_landscape", "industrial_heritage", "skyscraper",
                      "Castle", "Temple", "historic_town ", "City", "Capital", "Airport", "city "])
    func anyOtherLandmarkSubtypeIsLandmarksAndMatchingIsCaseSensitive(_ subtype: String) {
        #expect(place(kind: .landmark, subtype: subtype).categories == [.landmarks])
    }

    @Test(arguments: ["city", "capital", "airport"])
    func cityCapitalAndAirportHaveNoKindCategory(_ subtype: String) {
        #expect(place(kind: .landmark, subtype: subtype).categories.isEmpty)
        #expect(place(kind: .landmark, subtype: subtype).primaryCategory(enabled: Set(Category.allCases)) == nil)
    }

    // MARK: Place.categories: decoded interests

    @Test func kindCategoryComesFirstThenInterestsInCanonicalOrder() {
        // Interests given out of order (the initialiser canonicalises them); `unesco` after `castles`, both after the kind category.
        let p = place(kind: .landmark, subtype: "castle", interests: [.unesco, .castles])
        #expect(p.categories == [.historicSites, .castles, .unesco])
    }

    @Test func severalInterestsOnAPlaceWithoutKindCategoryStayCanonical() {
        let p = place(kind: .landmark, subtype: "capital", interests: [.cities, .capitals, .regionalCities])
        #expect(p.categories == [.capitals, .cities, .regionalCities])
    }

    @Test func categoriesFollowAllCasesOrderForEveryKindAndEveryInterest() {
        for kind in PlaceKind.allCases {
            let p = place(kind: kind, subtype: "tower", interests: Array(Set(Category.allCases).subtracting(Category.kindDerived)))
            #expect(p.categories == Category.allCases.filter(p.categories.contains), "\(kind)")
            #expect(p.categories.count == 1 + 19, "\(kind): one kind category and the 19 interests")
        }
    }

    @Test func jsonInterestsAreDecodedIntoCategoriesDroppingUnknownAndDuplicates() throws {
        let json = #"{"id":"x:2","name":"N","countryCodes":["US"],"kind":"protected","subtype":"reserve","biome":"forest","latitude":1,"longitude":2,"interests":["lakes","nonsense","mountains","lakes"]}"#
        let p = try JSONDecoder().decode(Place.self, from: Data(json.utf8))
        #expect(p.categories == [.natureReserves, .mountains, .lakes])
    }

    @Test func kindDerivedValuesInJsonInterestsAreDropped() throws {
        // The five kind-derived categories are derived, never stored: a stray one in `interests` must not duplicate or change the kind category.
        let json = #"{"id":"x:4","name":"N","countryCodes":["US"],"kind":"landmark","subtype":"tower","biome":"forest","latitude":1,"longitude":2,"interests":["nationalParks","stateAndRegionalParks","natureReserves","historicSites","landmarks","lakes"]}"#
        let p = try JSONDecoder().decode(Place.self, from: Data(json.utf8))
        #expect(p.categories == [.landmarks, .lakes])
        let legacy = #"{"id":"x:5","name":"N","countryCodes":["US"],"kind":"national","subtype":"national_park","biome":"forest","latitude":1,"longitude":2,"interest":"nationalParks"}"#
        #expect(try JSONDecoder().decode(Place.self, from: Data(legacy.utf8)).categories == [.nationalParks])
    }

    @Test func theLegacySingleInterestKeyStillFeedsCategories() throws {
        let json = #"{"id":"x:3","name":"N","countryCodes":["US"],"kind":"landmark","subtype":"tower","biome":"forest","latitude":1,"longitude":2,"interest":"waterfalls"}"#
        let p = try JSONDecoder().decode(Place.self, from: Data(json.utf8))
        #expect(p.categories == [.landmarks, .waterfalls])
    }

    @Test func everyBundledPlaceHasTheKindCategoryFollowedByItsStoredInterests() throws {
        // Real data (replaces the removed transitional equivalence test): the derivation holds for the whole bundled catalog.
        let c = try CatalogDataTests.load()
        for p in c.places {
            let expected = (p.kindCategory.map { [$0] } ?? []) + p.interests
            #expect(p.categories == expected, "\(p.id)")
            #expect(p.interests.allSatisfy { !$0.isKindDerived }, "\(p.id): a kind-derived value never sits in the stored interests")
            #expect(p.isShown(in: Set(Category.allCases)) == !p.categories.isEmpty, "\(p.id)")
        }
    }

    /// `Place.group` is the kind-derived category the UI uses for art and tint: unlike `kindCategory` it is never nil, so a city, capital
    /// or airport (no category of its own) still gets the Landmarks tint. It is never a label.
    @Test(arguments: ["city", "capital", "airport"])
    func theArtGroupOfACityLikePlaceIsLandmarksWhileItsKindCategoryIsNil(_ subtype: String) {
        let p = place(kind: .landmark, subtype: subtype)
        #expect(p.kindCategory == nil && p.group == .landmarks)
        #expect(p.categories.isEmpty && p.primaryCategory(enabled: Set(Category.allCases)) == nil)
    }

    @Test func theArtGroupEqualsTheKindCategoryForEveryOtherPlace() {
        for (kind, subtype, expected) in [(PlaceKind.national, "national_park", Category.nationalParks), (.regional, "state_park", .stateAndRegionalParks),
                                          (.protected, "reserve", .natureReserves), (.landmark, "castle", .historicSites), (.landmark, "tower", .landmarks)] {
            let p = place(kind: kind, subtype: subtype)
            #expect(p.kindCategory == expected && p.group == expected, "\(kind) \(subtype)")
        }
    }

    @Test func categoriesHoldNoFlagsNothingDependsOnTheFeaturedFlag() {
        let featured = place(kind: .national, subtype: "national_park", interests: [.unesco], featured: true)
        let unrated = place(kind: .national, subtype: "national_park", interests: [.unesco], featured: false)
        #expect(featured.categories == [.nationalParks, .unesco])
        #expect(unrated.categories == featured.categories)
    }

    // MARK: The one visibility rule

    @Test func isShownIsTheIntersectionOfCategoriesAndEnabledBeingNonEmpty() {
        let p = place(kind: .landmark, subtype: "castle", interests: [.castles, .unesco])   // [historicSites, castles, unesco]
        #expect(p.isShown(in: [.castles]))
        #expect(p.isShown(in: [.historicSites]))
        #expect(p.isShown(in: [.unesco, .lakes]))
        #expect(!p.isShown(in: [.landmarks, .lakes, .regionalCities]))
        #expect(!p.isShown(in: []))                                  // D13: all categories off shows nothing
        #expect(p.isShown(in: Set(Category.allCases)))
    }

    @Test func isShownIgnoresTheFeaturedFlag() {
        let unrated = place(kind: .national, subtype: "national_park", featured: false)
        #expect(unrated.isShown(in: [.nationalParks]), "D1: all members of an enabled category, featured or not")
        #expect(!unrated.isShown(in: [.landmarks]))
    }

    @Test func aPlaceWithoutCategoriesIsNeverShown() {
        // D8: an untagged city or airport is reachable only through search and the kind list.
        let city = place(kind: .landmark, subtype: "city")
        #expect(!city.isShown(in: Set(Category.allCases)))
        #expect(city.categories(in: Set(Category.allCases)).isEmpty)
    }

    @Test func categoriesInIsTheIntersectionInCanonicalOrder() {
        let p = place(kind: .landmark, subtype: "castle", interests: [.castles, .unesco])
        #expect(p.categories(in: [.unesco, .historicSites, .lakes]) == [.historicSites, .unesco])
        #expect(p.categories(in: Set(Category.allCases)) == [.historicSites, .castles, .unesco])
        #expect(p.categories(in: []).isEmpty)
    }

    // MARK: primaryCategory

    @Test func primaryCategoryIsTheFirstEnabledInterestElseTheKindCategory() {
        let p = place(kind: .landmark, subtype: "castle", interests: [.castles, .unesco])
        #expect(p.primaryCategory(enabled: [.castles, .unesco]) == .castles)        // specific beats generic, canonical order
        #expect(p.primaryCategory(enabled: [.unesco]) == .unesco)
        #expect(p.primaryCategory(enabled: [.historicSites, .lakes]) == .historicSites)
        #expect(p.primaryCategory(enabled: []) == .historicSites, "the kind category is the label even when nothing is enabled")
    }

    @Test func primaryCategoryOfATaggedCityIsItsEnabledInterestElseNil() {
        let p = place(kind: .landmark, subtype: "city", interests: [.cities])
        #expect(p.primaryCategory(enabled: [.cities]) == .cities)
        #expect(p.primaryCategory(enabled: []) == nil, "D9: no category label, no landmark fallback")
        #expect(p.primaryCategory(enabled: [.landmarks]) == nil)
    }
}
