import Testing
import Foundation
@testable import RoampassCore

// The stored form of the enabled categories (key "enabledGroups", unchanged; owner decisions 2026-12-23). The pure part of
// `AppSettings` moves into Core. Assumed symbols:
//   enum CategorySelection {
//       static let defaultSet: Set<Category>
//       static func parse(_ raw: String) -> Set<Category>
//       static func serialize(_ set: Set<Category>) -> String
//   }
// A wrong string would silently reset the user's settings, so the strings below are recorded literals.
struct CategorySelectionTests {
    @Test func defaultSetIsTodaysDefault() {
        // AppSettings.defaultGroups today: nationalParks, landmarks, cities.
        #expect(CategorySelection.defaultSet == [.nationalParks, .landmarks, .cities])
        #expect(CategorySelection.serialize(CategorySelection.defaultSet) == "nationalParks,landmarks,cities")
    }

    @Test func parsesARecordedString() {
        #expect(CategorySelection.parse("nationalParks,castles,unesco") == [.nationalParks, .castles, .unesco])
        #expect(CategorySelection.parse("regionalCities") == [.regionalCities])
    }

    @Test func emptyStringIsAllOff() {
        #expect(CategorySelection.parse("") == [])
        #expect(CategorySelection.serialize([]) == "")
    }

    @Test func legacyWorldHeritageReadsAsUnesco() {
        #expect(CategorySelection.parse("landmarks,worldHeritage") == [.landmarks, .unesco])
        #expect(CategorySelection.parse("worldHeritage,unesco") == [.unesco])
    }

    @Test func unknownAndEmptyItemsAreDropped() {
        #expect(CategorySelection.parse("lakes,nonsense,,Lakes,") == [.lakes], "matching is case-sensitive")
        #expect(CategorySelection.parse("nonsense") == [])
        #expect(CategorySelection.parse(",,,") == [])
    }

    @Test func whitespaceAroundItemsIsTolerated() {
        #expect(CategorySelection.parse(" lakes , caves\n,museums ") == [.lakes, .caves, .museums])
    }

    @Test func duplicatesCollapse() {
        #expect(CategorySelection.parse("lakes,lakes,lakes") == [.lakes])
    }

    @Test func serializesInAllCasesOrderWhateverTheSetOrder() {
        #expect(CategorySelection.serialize([.unesco, .regionalCities, .nationalParks, .cities, .historicSites])
                == "nationalParks,historicSites,cities,unesco,regionalCities")
    }

    @Test func allOnSerializesToTheFullRecordedString() {
        #expect(CategorySelection.serialize(Set(Category.allCases)) == Category.allCases.map(\.rawValue).joined(separator: ","))
        #expect(CategorySelection.serialize(Set(Category.allCases)) == "nationalParks,stateAndRegionalParks,natureReserves,historicSites,landmarks,lighthouses,castles,mountains,diveSites,caves,capitals,cities,beaches,skiResorts,sacredPlaces,airports,entertainmentParks,zoosAndGardens,museums,lakes,waterfalls,unesco,filmLocations,regionalCities")
    }

    @Test func roundTripIsExactForEverySingleCategoryAndForSamples() {
        for c in Category.allCases { #expect(CategorySelection.parse(CategorySelection.serialize([c])) == [c], "\(c)") }
        for set in [Set<Category>(), CategorySelection.defaultSet, Set(Category.allCases), [.caves, .regionalCities, .unesco]] {
            #expect(CategorySelection.parse(CategorySelection.serialize(set)) == set)
        }
    }

    @Test func serializedStringIsStableAfterAParseRoundTrip() {
        let raw = "nationalParks,landmarks,cities"
        #expect(CategorySelection.serialize(CategorySelection.parse(raw)) == raw)
    }

    @Test func legacyWorldHeritageMixedWithGarbageAndOddCasing() {
        #expect(CategorySelection.parse("worldHeritage, Lakes ,UNESCO,,nonsense,landmarks,WorldHeritage") == [.unesco, .landmarks],
                "only the exact legacy name is mapped; other casings and unknown names are dropped")
        #expect(CategorySelection.parse("WorldHeritage,WORLDHERITAGE,worldheritage") == [])
        #expect(CategorySelection.parse(" worldHeritage ,\tcaves") == [.unesco, .caves])
        #expect(CategorySelection.serialize(CategorySelection.parse("worldHeritage,unesco,worldHeritage")) == "unesco")
    }

    @Test func orderedIgnoresUnknownAndLegacyRawValues() {
        #expect(Category(rawValue: "worldHeritage") == nil && Category(rawValue: "PlaceGroup") == nil && Category(rawValue: "") == nil)
        let parsed = Set(["worldHeritage", "landmarks", "bogus", "lakes"].compactMap(Category.init(rawValue:)))
        #expect(Category.ordered(parsed) == [.landmarks, .lakes])
        #expect(Category.ordered([]) == [])
    }
}
