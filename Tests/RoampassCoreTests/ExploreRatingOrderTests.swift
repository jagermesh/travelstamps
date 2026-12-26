import Testing
import Foundation
@testable import RoampassCore

// Explore lists ordered by the contextual rating (owner decisions 2026-12-22/23). In-memory fixtures built with the `Place`
// initializer (`rps:`) and `Catalog(places:countries:)`; the real-data twin is ExploreRatingOrderRealDataTests.
//
// WHAT CHANGES: the "More places" list, the list behind a group chip and the search results list ALL places of the scope that
// are visible today under the other rules, ordered by the place's rating in the ACTIVE context, instead of "featured first, then
// popularity". Featured stops deciding what these lists show and in which order. It stays only for the map, the progress / award
// denominators (`featuredOnly: true`, `featuredCount`) and the suggestions (`popular`, by the worldwide RPS since 2026-12-23, never by `ai_rating`).
//
// ACTIVE CONTEXT (`RatingContext`, derived INSIDE Core from arguments the callers already pass; no new parameter, no new entry point):
//   scope .global, no group  -> RatingContext()                                 (worldwide `rps.global`)
//   scope .global, group G   -> RatingContext(group: G)                         (`rps.interest[G]`)
//   scope .home,   no group  -> RatingContext(country: homeCountry)             (`rps.country[CC]`)
//   scope .home,   group G   -> RatingContext(country: homeCountry, group: G)   (`rps.countryInterest[CC][G]`)
// A place of several countries uses the rating of the active country. No fallback to another axis. A group is the chip group
// (base group or interest group), also for a base group. "No group" = restOfPlaces, kind lists, a search with no chip.
// Order: score descending; a stored 0 is a score; no score in that context -> after every scored place; ties and unscored places
// by folded name (`Catalog.fold`), then id.
//
// API ASSUMED: NO new symbols. The existing entry points change behavior:
//   Catalog.restOfPlaces(in:homeCountry:kind:interests:hiddenBase:excluding:offset:limit:visitedIDs:, enabled: Enabled.of())   all listed places, rating order
//   Catalog.categoryPlaces(in:homeCountry:group:..., enabled: Enabled.of()) / categoryPlaces(in:homeCountry:groups:...)         one chip: rating order of G
//   Catalog.places(in:homeCountry:kind:query:...) / places(in:homeCountry:group:query:...)               with a NON-EMPTY query and
//        featuredOnly == false: tier first (unchanged), inside a tier the rating order. An EMPTY query (name order) and every
//        `featuredOnly: true` call keep today's behavior (the map and the counts use them).
// LISTED (restOfPlaces): non-retired, not a series umbrella (unless in visitedIDs), scope / country-only rules as today, and
//   (the place carries an ENABLED interest) || (it has a base group that is not in hiddenBase); the featured flag is NOT consulted.
// Groups in a union of two or more chips: the task text does not say which context applies; NOT tested (open question).
struct ExploreRatingOrderTests {
    // MARK: Fixtures

    private func rest(_ c: Catalog, _ scope: Scope = .global, home: String = "US", kind: PlaceKind? = nil, interests: Set<Category> = [],
                      hidden: Set<Category> = [], excluding: Set<String> = [], offset: Int = 0, limit: Int = 10_000,
                      visited: Set<String> = []) -> [String] {
        c.restOfPlaces(in: scope, homeCountry: home, kind: kind, enabled: Enabled.of(interests, hidden: hidden), excluding: excluding,
                       offset: offset, limit: limit, visitedIDs: visited).map(\.id)
    }

    private func chip(_ c: Catalog, _ group: Category, _ scope: Scope = .global, home: String = "US", interests: Set<Category> = [],
                      hidden: Set<Category> = [], offset: Int = 0, limit: Int = Int.max) -> [String] {
        c.categoryPlaces(in: scope, homeCountry: home, group: group, enabled: Enabled.of(interests, hidden: hidden),
                         offset: offset, limit: limit).map(\.id)
    }

    private func search(_ c: Catalog, _ q: String, _ scope: Scope = .global, home: String = "US", kind: PlaceKind? = nil,
                        group: Category? = nil, interests: Set<Category> = [], featuredOnly: Bool = false) -> [String] {
        if let group {
            return c.places(in: scope, homeCountry: home, group: group, query: q, featuredOnly: featuredOnly, enabled: Enabled.of(interests)).map(\.id)
        }
        return c.places(in: scope, homeCountry: home, kind: kind, query: q, featuredOnly: featuredOnly, enabled: Enabled.of(interests)).map(\.id)
    }

    // MARK: More places: Global, no chip

    /// Popularity and the featured flag are set to disagree with the scores everywhere.
    private static func globalCatalog() -> Catalog {
        catalog([
            place("alpha", "Alpha Tower", featured: true, pop: 1, rps: g(5)),
            place("bravo", "Bravo Tower", featured: false, pop: 0, rps: g(9)),
            place("charlie", "Charlie Tower", featured: true, pop: 999, rps: g(2)),
            place("delta", "Delta Tower", featured: true, pop: 500, rps: nil),
            place("echo", "Echo Tower", featured: false, pop: 400, rps: g(0)),
            place("foxtrot", "Foxtrot Tower", featured: false, pop: 300, rps: PlaceRatings(country: ["US": 10])),
            place("z9", "Hotel Tower", rps: g(5)), place("a1", "Hotel Tower", rps: g(5)),
            place("eclair", "\u{00C9}clair Tower", featured: false, pop: 200, rps: PlaceRatings(interest: [.landmarks: 10])),
        ])
    }

    @Test func globalListIsOrderedByTheWorldwideScoreNotByFeaturedOrPopularity() {
        let c = Self.globalCatalog()
        // 9 (non-featured, pop 0) before 5 (featured pop 1) and the ties at 5 by name then id; 2 (featured, pop 999); the stored 0;
        // then the places with no WORLDWIDE score (Delta, Eclair folded as "eclair", Foxtrot with only other axes) by folded name.
        #expect(rest(c) == ["bravo", "alpha", "a1", "z9", "charlie", "echo", "delta", "eclair", "foxtrot"])
    }

    @Test func aStoredZeroScoreStillRanksAheadOfEveryUnscoredPlace() {
        let c = catalog([place("zero", "Zeta Tower", rps: g(0)), place("none", "Aardvark Tower", rps: nil)])
        #expect(rest(c) == ["zero", "none"])
    }

    @Test func aPlaceWithOnlyOtherAxesIsUnscoredAndNeverFallsBackToThem() {
        let c = catalog([
            place("only-country", "Aaa Tower", rps: PlaceRatings(country: ["US": 10], interest: [.landmarks: 10])),
            place("low", "Zzz Tower", rps: g(0.1)),
        ])
        #expect(rest(c) == ["low", "only-country"])
    }

    @Test func allUnscoredPlacesFollowFoldedNameThenId() {
        // Popularity runs against the name order, so a popularity order would give 0, 1, 2, 3.
        let c = catalog([place("2", "\u{00C9}clair Tower", pop: 20), place("1", "eclair tower", pop: 30), place("3", "Apple Tower", pop: 10),
                         place("0", "Zebra Tower", pop: 40)])
        #expect(rest(c) == ["3", "1", "2", "0"])
    }

    @Test func theListIsLargerThanTheFeaturedPlaces() {
        let c = Self.globalCatalog()
        let featured = c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of()).count
        #expect(featured == 5 && rest(c).count == 9)
    }

    // MARK: More places: Home

    private static func homeCatalog() -> Catalog {
        catalog([
            place("multi", "Multi Tower", codes: ["GB", "FR"], rps: PlaceRatings(global: 10, country: ["GB": 3, "FR": 9])),
            place("xray", "Xray Tower", codes: ["GB"], featured: false, rps: PlaceRatings(global: 1, country: ["GB": 6])),
            place("yankee", "Yankee Tower", codes: ["GB"], rps: PlaceRatings(global: 10)),
            place("zulu", "Abel Tower", codes: ["FR"], rps: PlaceRatings(country: ["FR": 4])),   // sorts before "Multi" by name: the score must decide
            place("us", "Us Tower", codes: ["US"], rps: PlaceRatings(country: ["US": 10])),
        ])
    }

    @Test func homeListUsesTheHomeCountryScoreAndNoFallbackToTheWorldwideScore() {
        let c = Self.homeCatalog()
        // GB: xray 6, multi 3 (its GB score, not global 10, not FR 9); yankee has only a global score = unscored, last.
        #expect(rest(c, .home, home: "GB") == ["xray", "multi", "yankee"])
    }

    @Test func aMultiCountryPlaceRanksByTheActiveCountryOnly() {
        let c = Self.homeCatalog()
        #expect(rest(c, .home, home: "FR") == ["multi", "zulu"], "FR: multi 9, zulu 4")
        #expect(rest(c, .home, home: "US") == ["us"])
    }

    @Test func theSameCatalogInGlobalUsesTheWorldwideAxis() {
        let c = Self.homeCatalog()
        // The same catalog in Global uses the worldwide axis: multi 10, yankee 10 (tie by name), then xray 1, then the unscored by name.
        #expect(rest(c, .global) == ["multi", "yankee", "xray", "zulu", "us"])
    }

    // MARK: More places: what is listed

    private static func listingCatalog() -> Catalog {
        catalog([
            // Scores descend in the order written, so the expected order is the order of this list.
            place("base-nonfeat", "Base A", featured: false, rps: g(9.9)),
            place("base-feat", "Base B", featured: true, rps: g(9.8)),
            place("np-nonfeat", "Park C", kind: .national, subtype: "national_park", featured: false, rps: g(9.7)),
            place("np-feat", "Park D", kind: .national, subtype: "national_park", featured: true, rps: g(9.6)),
            place("city-feat", "City E", subtype: "city", featured: true, interests: [.cities], rps: g(9.5)),
            place("city-nonfeat", "City F", subtype: "city", featured: false, interests: [.cities], rps: g(9.4)),
            place("airport", "Airport G", subtype: "airport", featured: true, interests: [.airports], rps: g(9.3)),
            place("castle-nonfeat", "Castle H", featured: false, interests: [.castles], rps: g(9.2)),
            place("np-castle", "Castle Park I", kind: .national, subtype: "national_park", featured: false, interests: [.castles], rps: g(9.1)),
            place("untagged-city", "Town J", subtype: "city", featured: true, rps: g(9.0)),
            place("retired", "Gone K", retired: true, rps: g(8.9)),
            place("umbrella", "Series L", umbrella: true, rps: g(8.8)),
            place("ru", "Russia M", codes: ["RU"], rps: g(8.7)),
            place("only", "Only N", codes: ["US"], countryOnly: true, rps: g(8.6)),
        ])
    }

    @Test func nonFeaturedPlacesWithABaseGroupAreListedRegardlessOfTheFeaturedFlag() {
        let c = Self.listingCatalog()
        #expect(rest(c) == ["base-nonfeat", "base-feat", "np-nonfeat", "np-feat", "castle-nonfeat", "np-castle"],
                "no enabled interests: places with a base group only; city, airport, untagged city need an enabled interest")
    }

    @Test func aHiddenBaseGroupRemovesItsPlacesFeaturedOrNotUnlessAnEnabledInterestKeepsThem() {
        let c = Self.listingCatalog()
        #expect(rest(c, hidden: [.nationalParks]) == ["base-nonfeat", "base-feat", "castle-nonfeat"])
        #expect(rest(c, interests: [.castles], hidden: [.nationalParks]) == ["base-nonfeat", "base-feat", "castle-nonfeat", "np-castle"],
                "np-castle is back through the enabled castles interest, np-nonfeat and np-feat stay out")
    }

    @Test func aNonFeaturedPlaceWithoutABaseGroupIsListedThroughAnEnabledInterest() {
        let c = Self.listingCatalog()
        #expect(rest(c, interests: [.cities]) == ["base-nonfeat", "base-feat", "np-nonfeat", "np-feat", "city-feat", "city-nonfeat",
                                                  "castle-nonfeat", "np-castle"])
        #expect(!rest(c, interests: Set(CategorySets.stored)).contains("untagged-city"), "a city with no interest tag is nowhere")
        #expect(rest(c, interests: [.airports]).contains("airport") && !rest(c).contains("airport"))
    }

    @Test func retiredUmbrellaAndCountryOnlyPlacesStayOutOfGlobalButRussiaIsShownAtHome() {
        let c = Self.listingCatalog()
        let all = rest(c, interests: Set(CategorySets.stored))
        for hidden in ["retired", "umbrella", "ru", "only"] { #expect(!all.contains(hidden), "\(hidden) in Global") }
        // Home Russia lists the Russian place (it has no RU score: it is the only place there).
        #expect(rest(c, .home, home: "RU") == ["ru"])
    }

    @Test func aVisitedUmbrellaIsListedAndAnUnvisitedOneIsNot() {
        let c = Self.listingCatalog()
        #expect(rest(c, visited: ["umbrella"]).contains("umbrella"))
        #expect(!rest(c).contains("umbrella"))
        #expect(rest(c, visited: ["umbrella"]) == ["base-nonfeat", "base-feat", "np-nonfeat", "np-feat", "castle-nonfeat", "np-castle", "umbrella"],
                "the umbrella (8.8) is ranked among the others by its score")
    }

    @Test func excludingAndPagingKeepTheRatingOrder() {
        let c = Self.globalCatalog()
        let full = rest(c)
        #expect(rest(c, excluding: ["bravo", "echo"]) == full.filter { $0 != "bravo" && $0 != "echo" })
        #expect(full == ["bravo", "alpha", "a1", "z9", "charlie", "echo", "delta", "eclair", "foxtrot"])
        var pages: [String] = []
        var offset = 0
        while true {
            let page = rest(c, excluding: ["alpha"], offset: offset, limit: 3)
            if page.isEmpty { break }
            pages += page; offset += page.count
        }
        #expect(pages == full.filter { $0 != "alpha" })
        #expect(rest(c, offset: 100, limit: 3).isEmpty && rest(c, limit: 0).isEmpty)
    }

    @Test func aKindFilterKeepsTheRatingOrder() {
        let c = catalog([
            place("l1", "L One", rps: g(1)), place("l2", "L Two", featured: false, rps: g(8)),
            place("n1", "N One", kind: .national, subtype: "national_park", featured: false, rps: g(3)),
            place("n2", "N Two", kind: .national, subtype: "national_park", rps: g(2)),
        ])
        #expect(rest(c, kind: .national) == ["n1", "n2"])
        #expect(rest(c, kind: .landmark) == ["l2", "l1"])
    }

    // MARK: Group chip lists

    private static func chipCatalog() -> Catalog {
        catalog([
            place("l-nonfeat", "Lima Tower", codes: ["US", "GB"], featured: false, pop: 0, rps: PlaceRatings(global: 1, interest: [.landmarks: 9],
                                                                                         countryInterest: ["GB": [.landmarks: 2]])),
            place("l-feat", "Kilo Tower", codes: ["US", "GB"], featured: true, pop: 900, rps: PlaceRatings(global: 10, interest: [.landmarks: 5],
                                                                                       countryInterest: ["GB": [.landmarks: 7]])),
            place("l-global-only", "Oscar Tower", codes: ["US", "GB"], featured: true, pop: 800, rps: PlaceRatings(global: 10, country: ["GB": 10])),
            place("l-none", "Bravo Tower", codes: ["US", "GB"], featured: false, pop: 700),
            place("l-zero", "Zulu Tower", codes: ["US", "GB"], featured: false, rps: PlaceRatings(interest: [.landmarks: 0])),
            place("l-fr", "Papa Tower", codes: ["FR"], rps: PlaceRatings(interest: [.landmarks: 8], countryInterest: ["FR": [.landmarks: 8]])),
            place("c1", "Castle One", codes: ["GB"], featured: false, interests: [.castles],
                  rps: PlaceRatings(interest: [.castles: 3, .landmarks: 10], countryInterest: ["GB": [.castles: 8]])),
            place("c2", "Castle Two", codes: ["GB"], featured: true, interests: [.castles],
                  rps: PlaceRatings(interest: [.castles: 6], countryInterest: ["GB": [.castles: 1]])),
            place("c3", "Castle Three", codes: ["GB"], featured: false, interests: [.castles]),
            place("np", "Some Park", kind: .national, subtype: "national_park", rps: g(10)),
        ])
    }

    @Test func aBaseGroupChipInGlobalFollowsTheGroupAxis() {
        let c = Self.chipCatalog()
        let ids = chip(c, .landmarks)
        // c1 10, l-nonfeat 9, l-fr 8, l-feat 5, l-zero 0 (a score), then unscored by folded name: Bravo, Castle Three, Castle Two, Oscar.
        #expect(ids == ["c1", "l-nonfeat", "l-fr", "l-feat", "l-zero", "l-none", "c3", "c2", "l-global-only"])
    }

    @Test func aHomeChipUsesTheCountryAndGroupAxis() {
        let c = Self.chipCatalog()
        // GB landmarks: l-feat 7, l-nonfeat 2; every other GB landmark has no GB+landmarks score (c1 has only GB+castles, Oscar only
        // GB, l-zero only the worldwide group axis) and follows by folded name. The French place is not in GB.
        #expect(chip(c, .landmarks, .home, home: "GB") == ["l-feat", "l-nonfeat", "l-none", "c1", "c3", "c2", "l-global-only", "l-zero"])
    }

    @Test func anInterestChipUsesItsOwnGroupAxisAndOnlyWhileTheInterestIsEnabled() {
        let c = Self.chipCatalog()
        #expect(chip(c, .castles, interests: [.castles]) == ["c2", "c1", "c3"], "interest[castles]: 6, 3, then unscored")
        #expect(chip(c, .castles, .home, home: "GB", interests: [.castles]) == ["c1", "c2", "c3"], "countryInterest[GB][castles]: 8, 1, unscored")
        #expect(chip(c, .castles).isEmpty, "the interest is off: no list, as today")
    }

    @Test func aHiddenBaseGroupChipIsEmptyAndANeighbourChipIsNotAffected() {
        let c = Self.chipCatalog()
        #expect(chip(c, .nationalParks, hidden: [.nationalParks]).isEmpty)
        #expect(chip(c, .nationalParks) == ["np"])
    }

    @Test func aSingleGroupUnionEqualsTheSingleGroupChip() {
        let c = Self.chipCatalog()
        for (scope, home) in [(Scope.global, "US"), (.home, "GB")] {
            let union = c.categoryPlaces(in: scope, homeCountry: home, groups: [.castles], enabled: Enabled.of([.castles])).map(\.id)
            #expect(union == chip(c, .castles, scope, home: home, interests: [.castles]))
            #expect(union == (scope == .global ? ["c2", "c1", "c3"] : ["c1", "c2", "c3"]), "interest[castles] 6, 3 / countryInterest[GB][castles] 8, 1, then unscored")
        }
    }

    @Test func chipPagingKeepsTheOrder() {
        let c = Self.chipCatalog()
        let full = chip(c, .landmarks)
        #expect(full == ["c1", "l-nonfeat", "l-fr", "l-feat", "l-zero", "l-none", "c3", "c2", "l-global-only"])
        #expect(chip(c, .landmarks, offset: 2, limit: 3) == Array(full[2..<5]))
        #expect(chip(c, .landmarks, offset: full.count).isEmpty)
    }

    // MARK: Search

    private static func searchCatalog() -> Catalog {
        catalog([
            place("berlin", "Berlin Wall", featured: true, pop: 10, rps: PlaceRatings(global: 1, country: ["US": 2], interest: [.landmarks: 8])),
            place("bernina", "Bernina Peak", featured: false, pop: 0, rps: PlaceRatings(global: 7, country: ["US": 1], interest: [.landmarks: 1])),
            place("berne", "Berne Tower", featured: true, pop: 999, rps: PlaceRatings(global: 3, country: ["US": 9],
                                                                                   countryInterest: ["US": [.landmarks: 4]])),
            place("bermuda", "Bermuda Tower", featured: true, pop: 5000),
            place("old", "Old Berlin", featured: false, pop: 1, rps: g(5)),
            place("zuberi", "Zuberi Hall", featured: false, pop: 0, rps: g(10)),
        ])
    }

    @Test func searchKeepsTheTierFirstThenOrdersInsideATierByTheWorldwideRating() {
        let c = Self.searchCatalog()
        // Tier 1 (prefix "ber"): 7, 3, 1, then unscored Bermuda (featured, pop 5000) last; tier 2 (later word): Old Berlin;
        // tier 3 (inside a word): Zuberi Hall in spite of its score 10.
        #expect(search(c, "ber") == ["bernina", "berne", "berlin", "bermuda", "old", "zuberi"])
    }

    @Test func searchInHomeScopeUsesTheHomeCountryRating() {
        let c = Self.searchCatalog()
        // US: berne 9, berlin 2, bernina 1, bermuda unscored; old and zuberi have no US score (tiers 2 and 3 as before).
        #expect(search(c, "ber", .home, home: "US") == ["berne", "berlin", "bernina", "bermuda", "old", "zuberi"])
    }

    @Test func searchWithAGroupChipUsesTheGroupAxisGlobalAndHome() {
        let c = Self.searchCatalog()
        #expect(search(c, "ber", group: .landmarks) == ["berlin", "bernina", "bermuda", "berne", "old", "zuberi"], "interest[landmarks]: 8, 1, then by name")
        #expect(search(c, "ber", .home, home: "US", group: .landmarks) == ["berne", "berlin", "bermuda", "bernina", "old", "zuberi"],
                "countryInterest[US][landmarks]: only berne (4); the rest unscored by name")
    }

    @Test func searchWithAKindFilterKeepsTheRatingOrder() {
        let c = Self.searchCatalog()
        #expect(search(c, "ber", kind: .landmark) == ["bernina", "berne", "berlin", "bermuda", "old", "zuberi"])
    }

    @Test func aSearchWithNoScoresAtAllFallsBackToTheFoldedNameThenIdInsideEachTier() {
        let c = catalog([place("2", "Berlin Gate", pop: 9), place("1", "berlin gate", pop: 5), place("3", "Berg Hut", pop: 0),
                              place("4", "Old Berg", pop: 9999)])
        #expect(search(c, "ber") == ["3", "1", "2", "4"])
    }

    // MARK: Search: a multi-country place, and the exclusions of the list

    private static func multiCountrySearchCatalog() -> Catalog {
        catalog([
            place("multi", "Bergen Tower", codes: ["FR", "US"], rps: PlaceRatings(global: 5, country: ["FR": 9, "US": 2])),
            place("usOnly", "Bernard Hall", codes: ["US"], rps: PlaceRatings(country: ["US": 5])),
            place("frOnly", "Bertrand Hall", codes: ["FR"], rps: PlaceRatings(country: ["FR": 9.5])),
            place("late", "Old Bergen", codes: ["FR", "US"], rps: PlaceRatings(global: 10, country: ["FR": 10, "US": 10])),
        ])
    }

    /// Fails if the context used the wrong country (first country code, or the global score) or if the tier did not stay first.
    /// Name order would put "Bergen Tower" first everywhere, so the scores must decide.
    @Test func aMultiCountryPlaceIsRankedInSearchByTheActiveCountryScoreTierFirst() {
        let c = Self.multiCountrySearchCatalog()
        #expect(search(c, "ber", .home, home: "US") == ["usOnly", "multi", "late"], "US: 5, then multi's US score 2; Old Bergen is tier 2 although it scores 10")
        #expect(search(c, "ber", .home, home: "FR") == ["frOnly", "multi", "late"], "FR: 9.5, then multi's FR score 9")
        #expect(search(c, "ber") == ["multi", "usOnly", "frOnly", "late"], "Global: multi's global 5; the others have no global score (by name)")
    }

    /// The same listing catalog as the "More places" exclusions, with ratings present: chips and search never list a retired place, an
    /// unvisited series umbrella, or a country-only place in Global. Each fails when the matching filter is removed: `!p.retired` in
    /// `CatalogLookup.init` (retired), the umbrella split in `Catalog.init` (umbrella), `inGlobal = !isCountryOnly` in `CatalogLookup.init`
    /// (ru, only).
    @Test func chipsAndSearchExcludeRetiredUnvisitedUmbrellaAndCountryOnlyPlaces() {
        let c = Self.listingCatalog()
        let hidden: Set<String> = ["retired", "umbrella", "ru", "only"]
        for g in [Category.landmarks, .nationalParks] {
            let ids = chip(c, g, interests: Set(CategorySets.stored))
            #expect(!ids.isEmpty && Set(ids).isDisjoint(with: hidden), "\(g): \(ids)")
        }
        #expect(chip(c, .landmarks, interests: Set(CategorySets.stored)).contains("base-nonfeat"), "premise: ordinary places are listed")
        for (q, id) in [("Gone K", "retired"), ("Series L", "umbrella"), ("Russia M", "ru"), ("Only N", "only")] {
            #expect(search(c, q).isEmpty, "\(id) found by search in Global")
            #expect(search(c, q, group: .landmarks, interests: Set(CategorySets.stored)).isEmpty, "\(id) found by search with a chip")
            #expect(search(c, q, .home, home: "EE").isEmpty)
        }
        // Retired places are out everywhere, also at home and with a visit.
        #expect(search(c, "Gone K", .home, home: "US").isEmpty)
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "Gone K", enabled: Enabled.of(), visitedIDs: ["retired"]).isEmpty)
        // Country-only and Russian places are shown at home, in search and in the chip.
        #expect(search(c, "Only N", .home, home: "US") == ["only"])
        #expect(search(c, "Russia M", .home, home: "RU") == ["ru"])
        #expect(chip(c, .landmarks, .home, home: "RU") == ["ru"])
        // A visited umbrella is listed like any place, in search and in the chip.
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "Series L", enabled: Enabled.of(), visitedIDs: ["umbrella"]).map(\.id) == ["umbrella"])
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(), visitedIDs: ["umbrella"]).map(\.id).contains("umbrella"))
    }

    // MARK: What does not change

    @Test func aFeaturedOnlySearchKeepsTheOldFeaturedPopularityOrder() {
        let c = Self.searchCatalog()
        // Featured places only, tier 1, by popularity: Bermuda 5000, Berne 999, Berlin Wall 10; the scores do not matter here.
        #expect(search(c, "ber", featuredOnly: true) == ["bermuda", "berne", "berlin"])
    }

    @Test func anEmptyQueryKeepsTheNameOrderWhateverTheScores() {
        let c = Self.searchCatalog()
        #expect(search(c, "") == ["berlin", "bermuda", "berne", "bernina", "old", "zuberi"])
        #expect(search(c, "   ") == search(c, ""))
    }

    @Test func featuredCountsAndTheFeaturedOnlyListAreUnchanged() {
        let c = Self.chipCatalog()
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()) == 9, "the chip counts every member it lists, featured or not")
        let featured = c.places(in: .global, homeCountry: "US", kind: nil, query: "", featuredOnly: true, enabled: Enabled.of()).map(\.id)
        #expect(featured == ["c2", "l-feat", "l-global-only", "l-fr", "np"], "name order of the featured places")
    }

    @Test func theSuggestionsFollowTheWorldwideRpsAndTheFeaturedFlagNotTheAiRating() {
        let c = catalog([
            place("a", "Alpha", featured: true, aiRating: 5, rps: g(10)), place("b", "Bravo", featured: true, aiRating: 9, rps: g(1)),
            place("c", "Charlie", featured: false, aiRating: 10, rps: g(10)),
        ])
        #expect(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of()).map(\.id) == ["a", "b"],
                "a: worldwide 10 (ai_rating 5) before b: worldwide 1 (ai_rating 9); c is not featured")
    }
}

// MARK: Fixture helpers

private func place(_ id: String, _ name: String, codes: [String] = ["US"], kind: PlaceKind = .landmark, subtype: String = "tower",
                          featured: Bool = true, pop: Int = 0, interests: [Category] = [], retired: Bool = false,
                          umbrella: Bool = false, countryOnly: Bool = false, aiRating: Double? = nil,
                          rps: PlaceRatings? = nil) -> Place {
    Place(id: id, name: name, countryCodes: codes, kind: kind, subtype: subtype, biome: .forest, latitude: 10, longitude: 20,
          retired: retired, popularity: pop, isFeatured: featured, interests: interests, aiRating: aiRating,
          countryOnly: countryOnly, umbrella: umbrella, rps: rps)
}

private let exploreProfiles = ["US", "GB", "FR", "RU"].map {
    CountryProfile(countryCode: $0, name: $0, regionalLabel: "Parks", hasNationalParks: true)
}

private func catalog(_ places: [Place]) -> Catalog { Catalog(places: places, countries: exploreProfiles) }
private func g(_ v: Double) -> PlaceRatings { PlaceRatings(global: v) }


